-- Wyrmwork: a list of running cooldowns at the side of the screen.
-- Shared by every class. It learns a spell the first time its cooldown runs.
--
-- Cooldown times can be secret in combat, so this never reads them. It hands
-- Blizzard's duration objects to a bar, a text binding and an icon swipe.
-- Only isActive and isOnGCD are read, which are never secret.

local _, WA = ...

local C = { spells = {}, running = {}, rows = {} }
WA.Cooldowns = C

local ROW_WIDTH, ROW_HEIGHT, ROW_GAP = 236, 30, 4
local GLOBAL_COOLDOWN = 1.5
local SAMPLE_SECONDS = { 8, 45, 95 }

local function buildTimeFormat()
    local down, up = Enum.NumericRuleFormatRounding.Down, Enum.NumericRuleFormatRounding.Up
    local formatter = C_StringUtil.CreateNumericRuleFormatter()
    formatter:SetBreakpoints({
        { threshold = 0, step = 1, rounding = up, format = "%.0f" },
        { threshold = 60, step = 1, rounding = up, format = "%.0f:%02.0f", components = {
            { div = 60, step = 1, rounding = down },
            { mod = 60, step = 1, rounding = down },
        } },
    })
    return formatter
end

-- Light rows use a single translucent backing behind the native duration fill.
local function applyRowArt(row)
    local theme = WA:GetTheme()
    local themed = WA.db.cooldownTrim and theme.steel ~= nil and row.trim.loaded
    local original = WA.db.cooldownTrim and theme == WA.THEMES[1]
        and WA.plate and WA.plate.ironFoundation.loaded
    row.background:SetShown(not original)
    row.dark:SetShown(original)
    row.progress:SetShown(original)
    WA:ShowOriginal(row.casing, original)
    WA:ShowOriginal(row.spark, original)
    if original then
        row.bar:SetStatusBarColor(0.22, 0.14, 0.06, 0.42)
        row.label:SetTextColor(1, 0.86, 0.57)
    else
        row.label:SetTextColor(1, 1, 1)
    end
    WA:ShowTintedPiece(row.trim, themed and not original, 1)
    row.border:SetShown(not themed and not original)
    if original then return end
    if themed and theme.accent then
        local c = theme.accent
        -- A muted time remaining fill, never a health/resource indicator.
        row.bar:SetStatusBarColor(0.26 + c[1] / 1250, 0.26 + c[2] / 1250, 0.26 + c[3] / 1250)
    else
        row.bar:SetStatusBarColor(0.55, 0.55, 0.6)
    end
end

local function createRow(list, index)
    local row = CreateFrame("Frame", nil, list)
    row:SetSize(ROW_WIDTH, ROW_HEIGHT)
    row:SetPoint("TOP", list, "TOP", 0, -(index - 1) * (ROW_HEIGHT + ROW_GAP))

    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(24, 24)
    row.icon:SetPoint("LEFT", 3, 0)
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    -- The icon stays above the casing. Keep the native swipe and item art untouched.
    row.casing = WA:NewOriginal(row, "forged-suite-aura", "BORDER", 0, 1, 1, 1)
    WA:PlaceOriginal(row.casing, 30, 30, "CENTER", row.icon, "CENTER")
    row.swipe = CreateFrame("Cooldown", nil, row, "CooldownFrameTemplate")
    row.swipe:SetAllPoints(row.icon)
    row.swipe:SetHideCountdownNumbers(true)
    row.swipe:SetDrawEdge(false)
    -- Light, because the bar already shows the time and the icon must stay clear.
    row.swipe:SetSwipeColor(0, 0, 0, 0.35)
    row.swipe:SetScript("OnCooldownDone", function() C:Finish(row.name) end)

    local holder = CreateFrame("Frame", nil, row)
    holder:SetPoint("TOPLEFT", row, "TOPLEFT", 27, 0)
    holder:SetPoint("BOTTOMRIGHT")
    local background = holder:CreateTexture(nil, "BACKGROUND")
    row.background = background
    background:SetAtlas("ui-swingtimerbar-background")
    background:SetAllPoints()
    local border = holder:CreateTexture(nil, "BORDER")
    border:SetAtlas("ui-swingtimerbar-frame")
    border:SetAllPoints()
    row.border = border
    row.trim = WA:NewTintedPiece(holder, "cooldown-trim", "OVERLAY", 0, 384 / 512, 52 / 64, 3)
    WA:PlaceTintedPiece(row.trim, ROW_WIDTH - ROW_HEIGHT - 2, ROW_HEIGHT, "CENTER", holder, "CENTER")

    row.dark = holder:CreateTexture(nil, "BACKGROUND", nil, 1)
    row.dark:SetPoint("TOPLEFT", 4, -4)
    row.dark:SetPoint("BOTTOMRIGHT", -4, 4)
    row.dark:SetColorTexture(0.028, 0.035, 0.055, 0.86)

    row.bar = CreateFrame("StatusBar", nil, holder)
    row.bar:SetPoint("TOPLEFT", 5, -4)
    row.bar:SetPoint("BOTTOMRIGHT", -5, 4)
    row.bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    -- Darker than the swing timers, so the white text stands out.
    row.bar:SetStatusBarColor(0.55, 0.55, 0.6)

    -- Reuse the opaque native duration. No arithmetic on remaining seconds.
    row.progress = CreateFrame("StatusBar", nil, holder)
    row.progress:SetPoint("TOPLEFT", holder, "BOTTOMLEFT", 4, 4)
    row.progress:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", -4, 2)
    row.progress:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    row.progress:SetStatusBarColor(0.90, 0.60, 0.22, 0.86)

    row.spark = WA:NewOriginal(holder, "forged-spark", "OVERLAY", 0, 1, 1, 1)
    WA:PlaceOriginal(row.spark, 12, 12, "CENTER", holder, "RIGHT", -3, 0)
    row.time = row.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightOutline")
    row.time:SetPoint("RIGHT", -7, 0)
    row.label = row.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightOutline")
    row.label:SetPoint("LEFT", 5, 0)
    row.label:SetPoint("RIGHT", -52, 0)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)

    row.binding = C_DurationUtil.CreateDurationTextBinding()
    row.binding:SetFormatter(C.timeFormat)
    row.binding:SetFontString(row.time)
    row.binding:SetExpiredText("")
    row.binding:SetZeroDurationText("")
    applyRowArt(row)
    return row
end

local function showRow(row, name, spell, duration)
    row.name = name
    row.icon:SetTexture(spell.itemIcon or C_Spell.GetSpellTexture(spell.id))
    row.label:SetText(name)
    row.bar:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate,
        Enum.StatusBarTimerDirection.RemainingTime)
    row.progress:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate,
        Enum.StatusBarTimerDirection.RemainingTime)
    row.binding:SetDuration(duration)
    row.binding:SetEnabled(true)
    row.swipe:SetCooldownFromDurationObject(duration)
    row:Show()
end

local function hideRow(row)
    row.name = nil
    row.binding:SetEnabled(false)
    row:Hide()
end

function C:Draw()
    local shown = 0
    for _, name in ipairs(self.running) do
        if shown >= math.min(WA.db.cooldownRows, self.spaceRows or WA.db.cooldownRows) then break end
        local spell = self.spells[name]
        local duration = self.sample and self.sample[name] or C_Spell.GetSpellCooldownDuration(spell.id, true)
        if duration then
            shown = shown + 1
            self.rows[shown] = self.rows[shown] or createRow(self.list, shown)
            showRow(self.rows[shown], name, spell, duration)
        end
    end
    for i = shown + 1, #self.rows do hideRow(self.rows[i]) end
end

-- Position only our list. Freeze layout during combat; native frame positions remain untouched.
function C:RefreshPosition()
    if not self.list or InCombatLockdown() then return end
    local db, list = WA.db, self.list
    local scale = db.cooldownScale / 100
    local top, space
    if not db.cooldownRight and WA:GetTheme() == WA.THEMES[1] then
        top, space = WA:GroupCooldownSpace(db.cooldownX, ROW_WIDTH * scale)
    end
    local rows = space and math.floor((space + ROW_GAP * scale) / ((ROW_HEIGHT + ROW_GAP) * scale))
    local key = table.concat({tostring(db.cooldownRight), db.cooldownX, db.cooldownY, scale, top or -1}, ":")
    if key == self.positionKey and rows == self.spaceRows then return end
    self.positionKey, self.spaceRows = key, rows
    list:SetScale(scale)
    list:ClearAllPoints()
    if db.cooldownRight then
        list:SetPoint("TOPRIGHT", UIParent, "RIGHT", -db.cooldownX, db.cooldownY)
    elseif top then
        list:SetPoint("TOPLEFT", UIParent, "TOPLEFT", db.cooldownX, -top)
    else
        list:SetPoint("TOPLEFT", UIParent, "LEFT", db.cooldownX, db.cooldownY)
    end
    self:Draw()
end

function C:Apply()
    if not self.list then return end
    local db, list = WA.db, self.list
    self:RefreshPosition()
    list:SetShown(db.cooldowns)
    for _, row in ipairs(self.rows) do applyRowArt(row) end
    self:Scan()
end

-- True while the spell's own cooldown runs. The global cooldown doesn't count.
local function isRunning(spellID)
    local info = C_Spell.GetSpellCooldown(spellID)
    if not info or issecretvalue(info.isActive) or issecretvalue(info.isOnGCD) then return false end
    if not info.isActive or info.isOnGCD then return false end
    local seconds = info.duration
    return issecretvalue(seconds) or seconds > GLOBAL_COOLDOWN
end

local function indexOf(list, name)
    for i, value in ipairs(list) do
        if value == name then return i end
    end
end

-- Newest cooldowns go to the bottom. Sorting by time left would need secret values.
function C:Scan()
    if self.sample or not WA.db.cooldowns then return end
    local cast = self.lastCast
    if cast and not self.spells[cast.name] and isRunning(cast.id) then
        self.spells[cast.name] = { id = cast.id, show = true, itemIcon = cast.itemIcon }
        self.unlisted = true
    end
    for name, spell in pairs(self.spells) do
        local index = indexOf(self.running, name)
        local running = spell.show and isRunning(spell.id)
        if running and not index then
            table.insert(self.running, name)
        elseif index and not running then
            table.remove(self.running, index)
        end
    end
    self:Draw()
end

function C:Finish(name)
    -- Wait until the icon swipe has finished its own update.
    C_Timer.After(0, function()
        local index = indexOf(self.running, name)
        if not index then return end
        table.remove(self.running, index)
        if self.sample and #self.running == 0 then self:EndSample() else self:Draw() end
    end)
end

-- Stances and forms all share a one-second cooldown, which is only noise here.
local function isForm(spellID)
    for i = 1, GetNumShapeshiftForms() do
        local _, _, _, formSpell = GetShapeshiftFormInfo(i)
        if not issecretvalue(formSpell) and formSpell == spellID then return true end
    end
    return false
end

-- Forever ItemDocumentation/ContainerDocumentation: item use effects can have
-- a generic spell texture. Resolve exact spell IDs to item file IDs outside
-- combat. Retain the last unambiguous mapping when the final item is consumed.
local function numeric(value)
    return not issecretvalue(value) and type(value) == "number"
end

function C:RefreshItemIcons()
    if InCombatLockdown() or not C_Item or not C_Container then return end
    local found = {}
    self.itemIcons = self.itemIcons or {}
    for bag = 0, 4 do
        local slots = C_Container.GetContainerNumSlots(bag)
        if numeric(slots) then
            for slot = 1, slots do
                local id = C_Container.GetContainerItemID(bag, slot)
                if numeric(id) then
                    local _, spellID = C_Item.GetItemSpell(id)
                    local icon = C_Item.GetItemIconByID(id)
                    if numeric(spellID) and numeric(icon) then
                        if found[spellID] == nil then found[spellID] = icon
                        elseif found[spellID] ~= icon then found[spellID] = false end
                    end
                end
            end
        end
    end
    for id, icon in pairs(found) do self.itemIcons[id] = icon end
    for _, spell in pairs(self.spells) do
        local icon = self.itemIcons[spell.id]
        if icon ~= nil then spell.itemIcon = icon or nil end
    end
end

function C:Remember(spellID)
    if issecretvalue(spellID) or not spellID or isForm(spellID) then return end
    local name = C_Spell.GetSpellName(spellID)
    if issecretvalue(name) or not name then return end
    local icon = self.itemIcons and self.itemIcons[spellID]
    self.lastCast = { name = name, id = spellID, itemIcon = icon or nil }
    -- Keeps the rank you use.
    local spell = self.spells[name]
    if spell then
        if spell.id ~= spellID or icon ~= nil then spell.itemIcon = icon or nil end
        spell.id = spellID
    end
end

function C:ShowSample()
    if InCombatLockdown() or not WA.db.cooldowns then return end
    self:EndSample()
    self.sample, self.running = {}, {}
    self.realSpells, self.spells = self.spells, {}
    for i, seconds in ipairs(SAMPLE_SECONDS) do
        local name = "Sample cooldown " .. i
        local duration = C_DurationUtil.CreateDuration()
        duration:SetTimeFromStart(GetTime(), seconds)
        self.sample[name], self.spells[name] = duration, { id = 6603 }
        table.insert(self.running, name)
    end
    self:Draw()
end

function C:EndSample()
    if not self.sample then return end
    self.spells, self.realSpells, self.sample, self.running = self.realSpells, nil, nil, {}
    self:Scan()
end

function C:Create()
    local _, class = UnitClass("player")
    WA.db.cooldownSpells = WA.db.cooldownSpells or {}
    WA.db.cooldownSpells[class] = WA.db.cooldownSpells[class] or {}
    self.spells = WA.db.cooldownSpells[class]
    self.timeFormat = buildTimeFormat()
    self:RefreshItemIcons()

    local list = CreateFrame("Frame", nil, UIParent)
    list:SetSize(ROW_WIDTH, ROW_HEIGHT)
    list:SetFrameStrata("LOW")
    self.list = list

    list:RegisterEvent("GROUP_ROSTER_UPDATE")
    list:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    list:RegisterEvent("BAG_UPDATE_DELAYED")
    list:RegisterEvent("PLAYER_REGEN_DISABLED")
    list:RegisterEvent("PLAYER_REGEN_ENABLED")
    list:RegisterEvent("PLAYER_ENTERING_WORLD")
    list:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    list:SetScript("OnEvent", function(_, event, ...)
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            local _, _, spellID = ...
            C:Remember(spellID)
        elseif event == "PLAYER_REGEN_DISABLED" then
            C:EndSample()
        else
            if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_REGEN_ENABLED"
                or event == "PLAYER_ENTERING_WORLD" then C:RefreshItemIcons() end
            C:RefreshPosition()
            C:Scan()
            if C.unlisted and not InCombatLockdown() then WA:ListCooldownSpells() end
        end
    end)
end
