-- Wyrmwork: saved settings and startup.
-- Shared parts live in Core, Art and Options. Class features get their own
-- files later, starting with warrior.

local ADDON_NAME, WA = ...

WA.DEFAULTS = {
    gryphons = true,
    wyverns = false,
    gryphonSize = 100,
    gryphonGap = 0,
    gryphonHeight = 0,
    stone = true,
    metal = true,
    bronze = false,
    plateWidth = 430,
    plateHeight = 220,
    portrait = true,
    winged = false,
}

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" and name == ADDON_NAME then
        WyrmworkDB = WyrmworkDB or {}
        for key, value in pairs(WA.DEFAULTS) do
            if WyrmworkDB[key] == nil then WyrmworkDB[key] = value end
        end
        WA.db = WyrmworkDB
    elseif event == "PLAYER_LOGIN" then
        WA:Create()
        WA:Apply()
        WA:BuildOptions()
        WA:Report()
    end
end)
