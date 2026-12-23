-- Wyrmwork: saved settings and startup.
-- Shared parts live in Core, Art and Options. Class features get their own
-- files later, starting with warrior.

local ADDON_NAME, WA = ...

WA.DEFAULTS = {
    theme = 1, -- a position in WA.THEMES
    ledge = true,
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
    [3] = { "stone", "metal", "bronze" },
}

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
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
        WA:Create()
        WA:Apply()
        WA:BuildOptions()
        WA:Report()
        -- Last, so a problem here can't stop the art or the settings.
        WA.Cooldowns:Create()
        WA.Cooldowns:Apply()
        WA:ListCooldownSpells()
    end
end)
