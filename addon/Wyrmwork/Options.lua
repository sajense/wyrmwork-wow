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
    -- A slider, because Blizzard's dropdown menus can break the crossbar when
    -- an add-on opens them.
    local themes = Settings.CreateSliderOptions(1, #WA.THEMES, 1)
    themes:SetLabelFormatter(MinimalSliderWithSteppersMixin.Label.Right, function(value)
        local theme = WA.THEMES[math.floor(value + 0.5)]
        return theme and theme.name or ""
    end)
    Settings.CreateSlider(category, register(category, "theme", Settings.VarType.Number, "Theme"), themes,
        "Iron Wyrm pairs small dragons with native frames. Other themes use their existing artwork.")
    local layout = SettingsPanel:GetLayout(category)
    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Cooldown tracking"))
    checkbox("cooldowns", "Show cooldown list", "Shows active cooldowns with their names and time remaining.")
    checkbox("cooldownRight", "Place list on the right", "The left side is the default.")

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Deck layout"))
    layout:AddInitializer(CreateSettingsButtonInitializer("", "Create Wyrmwork Deck Fit layout",
        function() WA:InstallDeckLayout() end,
        "Creates a separate character Edit Mode layout. Your current layout stays available.", true))

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Testing"))
    layout:AddInitializer(CreateSettingsButtonInitializer("", "Check the art",
        function() WA:Report() end, "Lists artwork and frame dimensions in chat.", true))
    layout:AddInitializer(CreateSettingsButtonInitializer("", "Show sample cooldowns",
        function() WA.Cooldowns:ShowSample() end, "Shows three sample cooldowns outside combat.", true))
    layout:AddInitializer(CreateSettingsButtonInitializer("", "Restore artwork layout",
        function() WA:ResetArtwork() end, "Restores the designed artwork layout without changing your theme.", true))

    layout:AddInitializer(CreateSettingsListSectionHeaderInitializer("Cooldowns to track",
        "Choose which cooldowns appear after using each spell for the first time."))
    self.category = category
    Settings.RegisterAddOnCategory(category)
end
