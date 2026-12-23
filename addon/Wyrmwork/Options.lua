-- Wyrmwork: Options > AddOns > Wyrmwork.
-- Blizzard's own settings controls, so the D-pad works as usual.

local _, WA = ...

local function register(category, key, kind, label)
    return Settings.RegisterProxySetting(category, "WYRMWORK_" .. key, kind, label, WA.DEFAULTS[key],
        function() return WA.db[key] end,
        function(value)
            WA.db[key] = value
            WA:Apply()
        end)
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

    checkbox("gryphons", "Show dragons beside the crossbar", "The end caps from the mouse and keyboard action bar.")
    checkbox("wyverns", "Use wyverns instead of gryphons", "Swaps the art, if Forever has it.")
    slider("gryphonSize", "Dragon size", 60, 200, 10, "Size in percent.")
    slider("gryphonGap", "Dragon distance", -60, 100, 5, "Moves both dragons in or out.")
    slider("gryphonHeight", "Dragon height", -50, 150, 5, "Moves both dragons up or down.")
    checkbox("stone", "Show stone behind the crossbar", "The rock from the character window.")
    checkbox("metal", "Show metal border", "The border from the mouse and keyboard action bar.")
    checkbox("bronze", "Use heavy bronze border", "Replaces the metal border, if this art loads in the world.")
    slider("plateWidth", "Stone and border width", 300, 700, 10, "How wide the stone and border are.")
    slider("plateHeight", "Stone and border height", 60, 300, 10, "How tall the stone and border are.")
    slider("plateOffset", "Stone and border position", -100, 100, 2, "Moves the stone, border and dragons up or down.")
    checkbox("portrait", "Show dragon on your portrait", "The gold elite dragon, turned to face the right way.")
    checkbox("winged", "Use the winged portrait dragon", "The boss version of the portrait dragon.")

    SettingsPanel:GetLayout(category):AddInitializer(CreateSettingsButtonInitializer("", "Check the art",
        function() WA:Report() end, "Lists in chat which art the game has.", true))
    Settings.RegisterAddOnCategory(category)
end
