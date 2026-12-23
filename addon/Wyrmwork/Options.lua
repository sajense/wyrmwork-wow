-- Wyrmwork: Options > AddOns > Wyrmwork.
-- Blizzard's own settings controls, so the D-pad works as usual.

local _, WA = ...

local function register(category, key, kind, label)
    return Settings.RegisterProxySetting(category, "WYRMWORK_" .. key, kind, label, WA.DEFAULTS[key],
        function() return WA.db[key] end,
        function(value)
            WA.db[key] = value
            WA:Apply()
            WA.Cooldowns:Apply()
        end)
end

-- One checkbox for each spell whose cooldown this class has used. Called
-- again, out of combat, when a new one has been learned.
function WA:ListCooldownSpells()
    local C = self.Cooldowns
    C.unlisted = false
    self.listedSpells = self.listedSpells or {}
    local names = {}
    for name in pairs(C.realSpells or C.spells) do
        if not self.listedSpells[name] then table.insert(names, name) end
    end
    table.sort(names)
    for _, name in ipairs(names) do
        self.listedSpells[name] = true
        local spell = (C.realSpells or C.spells)[name]
        local setting = Settings.RegisterProxySetting(self.category, "WYRMWORK_SPELL_" .. name,
            Settings.VarType.Boolean, name, true,
            function() return spell.show end,
            function(value)
                spell.show = value
                C:Scan()
            end)
        Settings.CreateCheckbox(self.category, setting, "Show this cooldown in the list.")
    end
end

function WA:BuildOptions()
    local category = Settings.RegisterVerticalLayoutCategory("Wyrmwork")

    local function checkbox(key, label, tooltip)
        Settings.CreateCheckbox(category, register(category, key, Settings.VarType.Boolean, label), tooltip)
    end
    local function slider(key, label, min, max, step, tooltip)
        local options = Settings.CreateSliderOptions(min, max, step)
        options:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right)
        Settings.CreateSlider(category, register(category, key, Settings.VarType.Number, label), options, tooltip)
    end

    -- A slider, because Blizzard's dropdown menus can break the crossbar when
    -- an add-on opens them.
    local themes = Settings.CreateSliderOptions(1, #WA.THEMES, 1)
    themes:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        local theme = WA.THEMES[math.floor(value + 0.5)]
        return theme and theme.name or ""
    end)
    Settings.CreateSlider(category, register(category, "theme", Settings.VarType.Number, "Theme"), themes,
        "Four Wyrmwork themes use the new art. The Blizzard theme restores the classic borders and dragons.")
    local layout = SettingsPanel:GetLayout(category)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Crossbar"))
    checkbox("gryphons", "Show dragons beside the crossbar", "One on each side of the crossbar.")
    checkbox("ledge", "Show the steel ledge", "The bar under the buttons. The Blizzard theme has none.")
    checkbox("wyverns", "Blizzard theme: use wyverns", "Swaps Blizzard's gryphons for wyverns.")
    slider("gryphonSize", "Dragon size", 60, 200, 10, "Size in percent.")
    slider("gryphonGap", "Dragon distance", -60, 100, 5, "Moves both dragons in or out.")
    slider("gryphonHeight", "Dragon height", -50, 150, 5, "Moves both dragons up or down.")
    slider("fade", "Dark fade behind the crossbar", 0, 100, 5, "How dark the soft shade is. 0 turns it off.")
    checkbox("stone", "Blizzard theme: stone backing", "The rock from the character window.")
    checkbox("metal", "Blizzard theme: metal border", "The border from the mouse and keyboard action bar.")
    checkbox("bronze", "Blizzard theme: heavy bronze border", "Replaces the metal border when available.")
    slider("plateWidth", "Crossbar art width", 300, 700, 10, "How wide the fade, stone and border are.")
    slider("plateHeight", "Crossbar art height", 60, 300, 10, "How tall the fade, stone and border are.")
    slider("plateOffset", "Crossbar art position", -100, 100, 2, "Moves the fade, ledge, stone, border and dragons.")
    checkbox("portrait", "Blizzard theme: portrait dragon", "The gold elite dragon, turned to face the right way.")
    checkbox("winged", "Blizzard theme: winged portrait dragon", "The boss version of the portrait dragon.")

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Unit frames"))
    checkbox("playerTrim", "Steel player frame", "Decorates your frame without replacing the portrait or bars.")
    checkbox("targetTrim", "Steel target frame", "Decorates the target frame without replacing its boss or rare art.")
    slider("unitTrimOpacity", "Unit frame art opacity", 0, 100, 5, "0 hides both decorative trims.")
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Minimap"))
    checkbox("minimapTrim", "Steel minimap rim", "Only the fixed map; the rotating map keeps its native art.")
    slider("minimapTrimOpacity", "Minimap art opacity", 0, 100, 5, "0 hides the decorative rim.")

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Artwork checks"))
    layout:AddInitializer(CreateSettingsButtonInitializer("", "Check the art",
        function() WA:Report() end, "Lists in chat which art the game has.", true))

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Cooldown list"))
    checkbox("cooldowns", "Show the cooldown list", "Lists your running cooldowns with name and time left.")
    checkbox("cooldownTrim", "Use themed cooldown art", "Matches the selected Wyrmwork theme; keeps the native icons.")
    checkbox("cooldownRight", "Put it on the right side", "The left side is the default.")
    slider("cooldownRows", "Most cooldowns shown", 3, 12, 1, "How many rows the list can have.")
    slider("cooldownScale", "List size", 70, 160, 10, "Size in percent.")
    slider("cooldownX", "Distance from the edge", 0, 500, 10, "Moves the list towards the middle.")
    slider("cooldownY", "List height on screen", -300, 350, 10, "Moves the list up or down.")
    layout:AddInitializer(CreateSettingsButtonInitializer("", "Show a sample",
        function() WA.Cooldowns:ShowSample() end, "Runs three sample cooldowns. Close this menu to see them.", true))
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Cooldowns to show",
        "A spell appears here after you use it for the first time."))
    self.category = category
    Settings.RegisterAddOnCategory(category)
end
