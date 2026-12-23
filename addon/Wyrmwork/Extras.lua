-- Original borders for native Forever compact units, chat, raid manager and swing timers.
-- Native positions, visibility, fields and bindings remain untouched.
local _, WA = ...

local function visible(frame)
    if not frame then return false end
    local shown = frame:IsVisible()
    return not issecretvalue(shown) and shown
end

local function number(value)
    return not issecretvalue(value) and type(value) == "number"
end

-- All coordinates converted to UIParent logical units. Only called out of combat.
local function bounds(frame)
    if not visible(frame) then return end
    local x, y, w, h = frame:GetRect()
    local scale, parentScale = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    if not (number(x) and number(y) and number(w) and number(h) and number(scale)
        and number(parentScale) and parentScale > 0) then return end
    local ratio = scale / parentScale
    return x * ratio, y * ratio, w * ratio, h * ratio
end

-- Source: CompactRaidGroupTemplate, CompactPartyFrameTemplate, raid container ApplyToFrames.
-- The compact party contains the player as well; native pets and all selection stay intact.
local function forEachUnit(callback)
    local party = _G.CompactPartyFrame
    if party then
        for _, frame in ipairs(party.memberUnitFrames or {}) do callback(frame) end
    end
    local raid = _G.CompactRaidFrameContainer
    local types = _G.CompactRaidGroupTypeEnum
    if raid and types and raid.ApplyToFrames then
        raid:ApplyToFrames("normal", function(frame)
            if frame and not issecretvalue(frame.groupType) and frame.groupType == types.Raid then
                callback(frame)
            end
        end)
    end
end

-- Use a thin original edge with a completely transparent interior.
local function makeUnit(frame)
    local trim = WA:NewOriginal(frame, "forged-group", "BORDER", 0, 144 / 256, 72 / 128, 1)
    trim.texture:SetPoint("TOPLEFT", frame, "TOPLEFT", -2, 2)
    trim.texture:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 2, -2)
    return trim
end

-- Nine-slice atlas: corners stay square; only the straight middle of each edge stretches.
-- The native background, input glyph, controls, text and focus remain above this art.
local function makeBorder(frame, layer, corner, padding, file, fraction)
    padding = padding or 0
    local pieces, complete = {}, true
    local c = fraction or 30 / 256
    local function piece(l, r, t, b)
        local asset = WA:NewOriginal(frame, file or "forged-border", layer, l, r, b, 1)
        asset.texture:SetTexCoord(l, r, t, b)
        table.insert(pieces, asset)
        complete = complete and not not asset.loaded
        return asset.texture
    end
    local tl, tr = piece(0, c, 0, c), piece(1-c, 1, 0, c)
    local bl, br = piece(0, c, 1-c, 1), piece(1-c, 1, 1-c, 1)
    for _, tex in ipairs({tl, tr, bl, br}) do tex:SetSize(corner, corner) end
    tl:SetPoint("TOPLEFT", frame, "TOPLEFT", -padding, padding)
    tr:SetPoint("TOPRIGHT", frame, "TOPRIGHT", padding, padding)
    bl:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", -padding, -padding)
    br:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", padding, -padding)
    local top, bottom = piece(c, 1-c, 0, c), piece(c, 1-c, 1-c, 1)
    top:SetPoint("TOPLEFT", tl, "TOPRIGHT")
    top:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
    bottom:SetPoint("TOPLEFT", bl, "TOPRIGHT")
    bottom:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
    local left, right = piece(0, c, c, 1-c), piece(1-c, 1, c, 1-c)
    left:SetPoint("TOPLEFT", tl, "BOTTOMLEFT")
    left:SetPoint("BOTTOMRIGHT", bl, "TOPRIGHT")
    right:SetPoint("TOPLEFT", tr, "BOTTOMLEFT")
    right:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
    return { pieces = pieces, complete = complete }
end

local function showBorder(border, enabled)
    for _, piece in ipairs(border.pieces) do WA:ShowOriginal(piece, enabled and border.complete) end
    if border.background then
        local active = enabled and border.complete and WA:GetTheme() == WA.THEMES[1]
        border.background:SetShown(not not active)
    end
end

-- A BACKGROUND-strata child, not a texture on the higher-level PageUnit,
-- keeps the shell behind both the unmodified and modifier action bars.
-- Missing art leaves native icons alone rather than falling back to an overlay.
local function makeShell(page, anchor)
    local pair = {}
    local backing = CreateFrame("Frame", nil, page)
    backing:SetFrameStrata("BACKGROUND")
    backing:SetFrameLevel(0)
    backing:SetAllPoints(anchor)
    for i = 1, 2 do
        local asset = WA:NewOriginal(backing, "forged-iron-diamond", "BACKGROUND", 0, 1, 192 / 256, 1)
        WA:PlaceOriginal(asset, 146, 108, "CENTER", anchor, "CENTER", i == 1 and -69 or 69, -1)
        pair[i] = asset
    end
    return pair, backing
end

function WA:RefreshNests()
    if InCombatLockdown() or not self.extras then return end
    local root = _G.GamepadMainActionBarFrame
    local page = root and root.PageUnit
    if not page or not page.ShouldUseCompactLayout then return end
    local compact = page:ShouldUseCompactLayout()
    local enabled = not issecretvalue(compact) and compact == true
    local shell = self.extras.shell
    if enabled and page.BottomCenteredAnchor and not shell then
        shell, self.extras.shellFrame = makeShell(page, page.BottomCenteredAnchor)
        self.extras.shell = shell
    end
    local hasShell = shell and shell[1].loaded and shell[2].loaded
    if shell then
        for _, asset in ipairs(shell) do self:ShowOriginal(asset, enabled and hasShell) end
    end
end

function WA:CreateExtras()
    self.extras = { units = {}, borders = {}, swings = {}, details = {}, grading = {}, nests = {} }
    -- Native groups are pooled and may only be created on joining a group. Poll
    -- our own frame, out of combat, to discover newly created native buttons.
    local watcher = CreateFrame("Frame")
    local elapsed = 0
    watcher:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < 0.5 then return end
        elapsed = 0
        if InCombatLockdown() then return end
        WA:RefreshExtras()
        if WA.Cooldowns.list then WA.Cooldowns:RefreshPosition() end
    end)
    self.extras.watcher = watcher
end

local function addBorder(extras, frame, layer, size, alpha, padding, file, fraction)
    if frame and not extras.borders[frame] then
        local border = makeBorder(frame, layer, size, padding, file, fraction)
        extras.borders[frame] = border
        if alpha then
            border.background = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
            local inset = padding or 0
            border.background:SetPoint("TOPLEFT", frame, "TOPLEFT", -inset, inset)
            border.background:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", inset, -inset)
            border.background:SetColorTexture(0.035, 0.030, 0.027, alpha)
        end
        showBorder(border, true)
    end
end

-- Do not touch forbidden nameplates or secure target aura children. Decorative
-- regions are attached only outside combat to public, non-forbidden frames.
local function accessible(frame)
    if issecretvalue(frame) or not frame then return false end
    local forbidden = frame:IsForbidden()
    return not issecretvalue(forbidden) and not forbidden
end

local function detail(extras, frame, anchor, file, x, y, layer)
    if not accessible(frame) or issecretvalue(anchor) or not anchor or extras.details[frame] then return end
    local trim = WA:NewOriginal(frame, file, layer or "BACKGROUND", 0, 1, 1, 1)
    trim.texture:SetPoint("TOPLEFT", anchor, "TOPLEFT", -x, y)
    trim.texture:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", x, -y)
    extras.details[frame] = trim
    WA:ShowOriginal(trim, true)
end

-- Only two static decorative native regions are colour graded, never the
-- actual progress, status, text, cooldown or selection. Restore the original
-- RGB when switching themes, and refuse forbidden/protected parents.
local function gradeNative(extras, frame, region, art)
    if not accessible(frame) or not accessible(region) or not art or not art.loaded then return end
    local protected = frame:IsProtected()
    if issecretvalue(protected) or protected then return end
    local entry = extras.grading[region]
    if not entry then
        local r, g, b, a = region:GetVertexColor()
        if not (number(r) and number(g) and number(b) and number(a)) then return end
        entry = { r, g, b, a }
        extras.grading[region] = entry
    end
    local active = WA:GetTheme() == WA.THEMES[1]
    if active ~= entry.active then
        if active then
            region:SetVertexColor(entry[1] * 0.42, entry[2] * 0.37, entry[3] * 0.30, entry[4])
        else
            region:SetVertexColor(entry[1], entry[2], entry[3], entry[4])
        end
        entry.active = active
    end
end

local function aura(extras, frame)
    if accessible(frame) then detail(extras, frame, frame.Icon, "forged-suite-aura", 3, 3) end
end

local function refreshCombatArt(extras)
    for _, key in ipairs({"BuffFrame", "DebuffFrame"}) do
        local frame = _G[key]
        if accessible(frame) and not issecretvalue(frame.auraFrames) then
            for _, button in ipairs(frame.auraFrames or {}) do
                if accessible(button) and not issecretvalue(button.isAuraAnchor) and not button.isAuraAnchor then
                    aura(extras, button)
                end
            end
        end
    end
    if not C_NamePlate then return end
    local plates = C_NamePlate.GetNamePlates()
    if issecretvalue(plates) or not plates then return end
    for _, plate in ipairs(plates) do
        if accessible(plate) and accessible(plate.UnitFrame) then
            local unit = plate.UnitFrame
            local bars = unit.HealthBarsContainer
            if accessible(bars) then
                local health = bars.healthBar
                detail(extras, health, health, "forged-suite-nameplate", 7, 3)
            end
            local auras = unit.AurasFrame
            if accessible(auras) then
                for _, key in ipairs({"DebuffListFrame", "BuffListFrame", "CrowdControlListFrame"}) do
                    local list = auras[key]
                    if accessible(list) then
                        for _, button in ipairs({list:GetChildren()}) do aura(extras, button) end
                    end
                end
            end
        end
    end
end

function WA:RefreshExtras()
    if InCombatLockdown() or not self.extras then return end
    local extras = self.extras
    self:RefreshNests()
    forEachUnit(function(frame)
        if frame and frame.healthBar and frame.selectionHighlight and not extras.units[frame] then
            local trim = makeUnit(frame)
            extras.units[frame] = trim
            self:ShowOriginal(trim, true)
        end
    end)
    -- Native chat windows retain tabs, input, scroll and visibility.
    for i = 1, 10 do
        local chat = _G["ChatFrame" .. i]
        if chat then
            -- Give native text breathing room; the native tabs and input preserve focus.
            addBorder(extras, chat, "BACKGROUND", 16, 0.92, 12, "forged-suite-chat", 46 / 256)
            addBorder(extras, _G["ChatFrame" .. i .. "Tab"], "BACKGROUND", 8, 0.8, 2)
            addBorder(extras, chat.editBox, "BACKGROUND", 8, 0.92, 2)
        end
    end
    -- Mainline StatusTrackingBar.xml declares these two native containers.
    -- Preserve bar fill, segments, fade, text and tooltips; add only thin exterior edging.
    local tracking = _G.StatusTrackingBarManager
    if tracking then
        local main, secondary = tracking.MainStatusTrackingBarContainer, tracking.SecondaryStatusTrackingBarContainer
        detail(extras, main, main, "forged-suite-xp", 8, 5, "BORDER")
        detail(extras, secondary, secondary, "forged-suite-xp", 8, 5, "BORDER")
        if accessible(main) then gradeNative(extras, main, main.BarFrameTexture, extras.details[main]) end
        if accessible(secondary) then
            gradeNative(extras, secondary, secondary.BarFrameTexture, extras.details[secondary])
        end
    end
    local manager = _G.CompactRaidFrameManager
    if manager then
        addBorder(extras, manager.displayFrame, "BORDER", 12, 0.84, 3)
        addBorder(extras, manager.GamepadInputIcon, "BACKGROUND", 5)
    end
    for _, key in ipairs({"SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame"}) do
        local frame = _G[key]
        if frame and not extras.swings[frame] then
            local trim = self:NewOriginal(frame, "forged-suite-swing", "BACKGROUND", 0, 1, 1, 1)
            trim.texture:SetPoint("TOPLEFT", frame, "TOPLEFT", -3, 2)
            trim.texture:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 3, -2)
            extras.swings[frame] = trim
            self:ShowOriginal(trim, true)
        end
        if accessible(frame) then gradeNative(extras, frame, frame.Border, extras.swings[frame]) end
    end
    refreshCombatArt(extras)
end

function WA:ApplyExtras()
    if InCombatLockdown() or not self.extras then return end
    self:RefreshExtras()
    for _, trim in pairs(self.extras.units) do self:ShowOriginal(trim, true) end
    for _, trim in pairs(self.extras.swings) do self:ShowOriginal(trim, true) end
    for _, trim in pairs(self.extras.details) do self:ShowOriginal(trim, true) end
    for _, border in pairs(self.extras.borders) do showBorder(border, true) end
end

-- Keep cooldowns below actual visible top-left group frames, not the manager drawer.
-- Respect the native Edit Mode placement and reserve the lower half for player/chat.
function WA:GroupCooldownSpace(left, width)
    if InCombatLockdown() then return end
    local height = UIParent:GetHeight()
    if not number(height) or height <= 0 then return end
    local top, bottom = 26, height * 0.50
    local function reserve(frame)
        local x, y, w, h = bounds(frame)
        if x and x < left + width and x + w > left then
            local fromTop = height - (y + h)
            if fromTop < bottom then top = math.max(top, height - y + 10) end
        end
    end
    forEachUnit(reserve)
    local manager = _G.CompactRaidFrameManager
    if manager then reserve(manager.displayFrame) end
    return top, math.max(0, bottom - top)
end

-- Only explicit testing diagnostics, no automatic chat spam or secret time reads.
function WA:ReportExtras()
    local extras = self.extras
    if not extras then return end
    local count = 0
    for bar, pair in pairs(extras.nests) do
        if visible(bar) and pair[1].texture:IsShown() then count = count + 1 end
    end
    local shell = extras.shell
    local shellVisible = shell and shell[1].texture:IsShown() and shell[2].texture:IsShown()
    print(("|cffc79c6eWyrmwork|r compact shell: %s (%d fallback bars)"):format(
        shellVisible and "on" or "off", count))
    local function viewerState(frame)
        if not frame then return "not found" end
        return visible(frame) and "visible" or "hidden"
    end
    print(("|cffc79c6eWyrmwork|r native cooldown viewers: essential %s, utility %s"):format(
        viewerState(_G.EssentialCooldownViewer), viewerState(_G.UtilityCooldownViewer)))
    local cooldowns = self.Cooldowns
    print(("|cffc79c6eWyrmwork|r cooldown list: %s, %d active, %d available rows"):format(
        self.db.cooldowns and "enabled" or "hidden", #cooldowns.running,
        cooldowns.spaceRows or self.db.cooldownRows))
end
