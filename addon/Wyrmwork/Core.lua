-- Wyrmwork: saved settings and startup.
-- Shared parts live in Core, Art and Options. Class features get their own
-- files later, starting with warrior.

local ADDON_NAME, WA = ...

WA.DEFAULTS = {
    theme = 1, -- a position in WA.THEMES
    ledge = true,
    housing = true,
    gryphons = true,
    wyverns = false,
    gryphonSize = 90,
    gryphonGap = 0,
    gryphonHeight = 0,
    fade = 50,
    stone = false,
    metal = false,
    bronze = false,
    -- Fits the compact crossbar: from the icon row down to the swing timers.
    plateWidth = 350,
    plateHeight = 160,
    plateOffset = -28,
    portrait = true,
    winged = false,
    playerTrim = true,
    targetTrim = true,
    unitTrimOpacity = 100,
    minimapTrim = true,
    minimapTrimOpacity = 100,
    cooldownTrim = true,
    cooldowns = true,
    cooldownRight = false,
    cooldownRows = 6,
    cooldownScale = 100,
    cooldownX = 16,
    cooldownY = 150,
}

-- Every default is saved, so a changed one has to be cleared once.
local LAYOUT = 3
local CHANGED = {
    [2] = { "gryphonSize", "plateWidth", "plateHeight" },
    -- Layout 3 hides the legacy art in custom themes without clearing its preferences.
    [3] = {},
}

-- Recovery for testing: restore artwork layout without touching the player's
-- chosen theme, Blizzard preferences, saved spells or cooldown placement.
function WA:ResetArtwork()
    local keys = {
        "housing", "ledge", "gryphons", "gryphonSize", "gryphonGap", "gryphonHeight",
        "fade", "plateWidth", "plateHeight", "plateOffset", "playerTrim",
        "targetTrim", "unitTrimOpacity", "minimapTrim", "minimapTrimOpacity", "cooldownTrim",
    }
    for _, key in ipairs(keys) do self.db[key] = self.DEFAULTS[key] end
    self:Apply()
    self.Cooldowns:Apply()
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == ADDON_NAME then
        WyrmworkDB = WyrmworkDB or {}
        for layout = (WyrmworkDB.layout or 1) + 1, LAYOUT do
            for _, key in ipairs(CHANGED[layout]) do WyrmworkDB[key] = nil end
        end
        WyrmworkDB.layout = LAYOUT
        for key, value in pairs(WA.DEFAULTS) do
            if WyrmworkDB[key] == nil then WyrmworkDB[key] = value end
        end
        WA.db = WyrmworkDB
    elseif event == "PLAYER_LOGIN" then
        if InCombatLockdown() then
            WA.pendingCreate = true
        else
            WA:Create()
            WA:Apply()
            WA:Report()
        end
        WA:BuildOptions()
        -- Last, so a problem here can't stop the art or the settings.
        WA.Cooldowns:Create()
        WA.Cooldowns:Apply()
        WA:ListCooldownSpells()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if WA.pendingCreate then
            WA.pendingCreate = nil
            WA:Create()
            WA:Apply()
            WA:Report()
        elseif WA.pendingArt then
            WA:Apply()
        end
    end
end)
