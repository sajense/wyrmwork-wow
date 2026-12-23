-- Original borders for native Forever compact units, chat, raid manager and swing timers.
-- Only our own textures change; never mutate a native frame, its fields or bindings.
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
local function makeBorder(frame, layer, corner, padding)
    padding = padding or 0
    local pieces, complete = {}, true
    local c = 30 / 256
    local function piece(l, r, t, b)
        local asset = WA:NewOriginal(frame, "forged-border", layer, l, r, b, 1)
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

-- The Forever action bar style resizes the standard bar from 208x68 to 266x86
-- during modifier expansion. Anchor to its edges, not individual buttons that
-- can move into flyouts. No geometry reads or combat callbacks are required.
-- Source: ActionBarTemplates.xml, ActionBarStyles.lua, PageUnit.lua, ActionBar.lua.
local function makeNests(bar)
    local pair = {}
    for i = 1, 2 do
        local left = i == 1
        local asset = WA:NewOriginal(bar, "forged-nest", "BACKGROUND", 0, 1, 192 / 256, 1)
        local tex = asset.texture
        tex:SetPoint("TOPLEFT", bar, left and "TOPLEFT" or "TOP", left and -10 or 1, 9)
        tex:SetPoint("BOTTOMRIGHT", bar, left and "BOTTOM" or "BOTTOMRIGHT", left and -1 or 10, -9)
        pair[i] = asset
    end
    return pair
end

-- All native compact page anchors converge on BottomCenteredAnchor. Attach a
-- single fixed shell to the PageUnit, not a bar that disappears on modifier
-- change. Both native states fit inside it; the bar children render above it.
-- No hooks or combat-time texture mutations are needed.
local function makeShell(page, anchor)
    local pair = {}
    for i = 1, 2 do
        local asset = WA:NewOriginal(page, "forged-iron-diamond", "BACKGROUND", 0, 1, 192 / 256, 1)
        WA:PlaceOriginal(asset, 146, 108, "CENTER", anchor, "CENTER", i == 1 and -69 or 69, -1)
        pair[i] = asset
    end
    return pair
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
        shell = makeShell(page, page.BottomCenteredAnchor)
        self.extras.shell = shell
    end
    local hasShell = shell and shell[1].loaded and shell[2].loaded
    if shell then
        for _, asset in ipairs(shell) do self:ShowOriginal(asset, enabled and hasShell) end
    end
    -- Only if the new sheet failed to load, use the previous native bar-specific
    -- nests on standard pageable bars. Do not remove any native backgrounds.
    local fallback = enabled and not hasShell
    for _, key in ipairs({"TopCenteredAnchor", "LeftCenteredAnchor", "RightCenteredAnchor",
        "BottomCenteredAnchor"}) do
        local anchor = page[key]
        local bar = anchor and anchor.Bar
        if bar and bar.Left and bar.Right then
            local pair = self.extras.nests[bar]
            if fallback and not pair then
                pair = makeNests(bar)
                self.extras.nests[bar] = pair
            end
            if pair then
                local complete = fallback and pair[1].loaded and pair[2].loaded
                for _, asset in ipairs(pair) do self:ShowOriginal(asset, complete) end
            end
        end
    end
end

function WA:CreateExtras()
    self.extras = { units = {}, borders = {}, swings = {}, nests = {} }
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

local function addBorder(extras, frame, layer, size, alpha, padding)
    if frame and not extras.borders[frame] then
        local border = makeBorder(frame, layer, size, padding)
        extras.borders[frame] = border
        if alpha then
            border.background = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
            local inset = padding or 0
            border.background:SetPoint("TOPLEFT", frame, "TOPLEFT", -inset, inset)
            border.background:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", inset, -inset)
            border.background:SetColorTexture(0.035, 0.030, 0.027, alpha)
        end
        showBorder(border, true)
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
            addBorder(extras, chat, "BORDER", 10, 0.78, 7)
            addBorder(extras, _G["ChatFrame" .. i .. "Tab"], "BACKGROUND", 6)
            addBorder(extras, chat.editBox, "BACKGROUND", 6, 0.72)
        end
    end
    -- Mainline StatusTrackingBar.xml declares these two native containers.
    -- Preserve bar fill, segments, fade, text and tooltips; add only thin exterior edging.
    local tracking = _G.StatusTrackingBarManager
    if tracking then
        addBorder(extras, tracking.MainStatusTrackingBarContainer, "BORDER", 4)
        addBorder(extras, tracking.SecondaryStatusTrackingBarContainer, "BORDER", 4)
    end
    local manager = _G.CompactRaidFrameManager
    if manager then
        addBorder(extras, manager.displayFrame, "BORDER", 12, 0.84, 3)
        addBorder(extras, manager.GamepadInputIcon, "BACKGROUND", 5)
    end
    for _, key in ipairs({"SwingTimerMainHandFrame", "SwingTimerOffHandFrame", "SwingTimerRangedFrame"}) do
        local frame = _G[key]
        if frame and not extras.swings[frame] then
            local trim = self:NewOriginal(frame, "forged-row", "BORDER", 0, 384 / 512, 52 / 64, 1)
            trim.texture:SetAllPoints(frame)
            extras.swings[frame] = trim
            self:ShowOriginal(trim, true)
        end
    end
end

function WA:ApplyExtras()
    if InCombatLockdown() or not self.extras then return end
    self:RefreshExtras()
    for _, trim in pairs(self.extras.units) do self:ShowOriginal(trim, true) end
    for _, trim in pairs(self.extras.swings) do self:ShowOriginal(trim, true) end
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
