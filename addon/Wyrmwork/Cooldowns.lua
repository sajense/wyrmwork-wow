-- Wyrmwork: a list of running cooldowns at the side of the screen.
-- Shared by every class. It learns a spell the first time its cooldown runs.
--
-- Cooldown times can be secret in combat, so this never reads them. It hands
-- Blizzard's duration objects to a bar, a text binding and an icon swipe.
-- Only isActive and isOnGCD are read, which are never secret.

local _, WA = ...

local C = { spells = {}, running = {}, rows = {} }
WA.Cooldowns = C

local ROW_WIDTH, ROW_HEIGHT, ROW_GAP = 220, 26, 4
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

-- Our framed rows retain the native swing bar fill and the normal icon.
local function applyRowArt(row)
    local theme = WA:GetTheme()
    local themed = WA.db.cooldownTrim and theme.steel ~= nil and row.trim.loaded
    local original = WA:ShowOriginal(row.original, WA.db.cooldownTrim, 1)
    WA:ShowTintedPiece(row.trim, themed and not original, 1)
    row.border:SetShown(not themed and not original)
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
    row.icon:SetSize(ROW_HEIGHT, ROW_HEIGHT)
    row.icon:SetPoint("LEFT")
    row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.swipe = CreateFrame("Cooldown", nil, row, "CooldownFrameTemplate")
    row.swipe:SetAllPoints(row.icon)
    row.swipe:SetHideCountdownNumbers(true)
    row.swipe:SetDrawEdge(false)
    -- Light, because the bar already shows the time and the icon must stay clear.
    row.swipe:SetSwipeColor(0, 0, 0, 0.35)
    row.swipe:SetScript("OnCooldownDone", function() C:Finish(row.name) end)

    local holder = CreateFrame("Frame", nil, row)
    holder:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 2, 0)
    holder:SetPoint("BOTTOMRIGHT")
    local background = holder:CreateTexture(nil, "BACKGROUND")
    background:SetAtlas("ui-swingtimerbar-background")
    background:SetAllPoints()
    local border = holder:CreateTexture(nil, "BORDER")
    border:SetAtlas("ui-swingtimerbar-frame")
    border:SetAllPoints()
    row.border = border
    row.trim = WA:NewTintedPiece(holder, "cooldown-trim", "OVERLAY", 0, 384 / 512, 52 / 64, 3)
    WA:PlaceTintedPiece(row.trim, ROW_WIDTH - ROW_HEIGHT - 2, ROW_HEIGHT, "CENTER", holder, "CENTER")

    row.original = WA:NewOriginal(holder, "forged-row", "OVERLAY", 0, 384 / 512, 52 / 64, 3)
    WA:PlaceOriginal(row.original, ROW_WIDTH - ROW_HEIGHT - 2, ROW_HEIGHT, "CENTER", holder, "CENTER")

    row.bar = CreateFrame("StatusBar", nil, holder)
    row.bar:SetPoint("TOPLEFT", 5, -4)
    row.bar:SetPoint("BOTTOMRIGHT", -5, 4)
    row.bar:SetStatusBarTexture("ui-swingtimerbar-filling-mainhand")
    -- Darker than the swing timers, so the white text stands out.
    row.bar:SetStatusBarColor(0.55, 0.55, 0.6)

    row.time = row.bar:CreateFontString(nil, "OVERLAY", "GameFontHighlightOutline")
    row.time:SetPoint("RIGHT", -5, 0)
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

local function showRow(row, name, spellID, duration)
    row.name = name
    row.icon:SetTexture(C_Spell.GetSpellTexture(spellID))
    row.label:SetText(name)
    row.bar:SetTimerDuration(duration, Enum.StatusBarInterpolation.Immediate,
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
            showRow(self.rows[shown], name, spell.id, duration)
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
        self.spells[cast.name] = { id = cast.id, show = true }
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

function C:Remember(spellID)
    if issecretvalue(spellID) or not spellID or isForm(spellID) then return end
    local name = C_Spell.GetSpellName(spellID)
    if issecretvalue(name) or not name then return end
    self.lastCast = { name = name, id = spellID }
    -- Keeps the rank you use.
    if self.spells[name] then self.spells[name].id = spellID end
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

    local list = CreateFrame("Frame", nil, UIParent)
    list:SetSize(ROW_WIDTH, ROW_HEIGHT)
    list:SetFrameStrata("LOW")
    self.list = list

    list:RegisterEvent("GROUP_ROSTER_UPDATE")
    list:RegisterEvent("SPELL_UPDATE_COOLDOWN")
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
            C:RefreshPosition()
            C:Scan()
            if C.unlisted and not InCombatLockdown() then WA:ListCooldownSpells() end
        end
    end)
end
