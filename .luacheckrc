std = "lua51"
max_line_length = 120
self = false

files["addon/Wyrmwork"] = {
    globals = {
        "WyrmworkDB",
    },
    read_globals = {
        "C_DurationUtil",
        "C_Container",
        "C_Item",
        "C_NamePlate",
        "C_EditMode",
        "C_Spell",
        "C_StringUtil",
        "C_Texture",
        "C_Timer",
        "CreateFrame",
        "CreateSettingsButtonInitializer",
        "CreateSettingsListSectionHeaderInitializer",
        "Enum",
        "GetBuildInfo",
        "GetNumShapeshiftForms",
        "GetPhysicalScreenSize",
        "GetShapeshiftFormInfo",
        "GetTime",
        "InCombatLockdown",
        "MinimalSliderWithSteppersMixin",
        "Settings",
        "SettingsPanel",
        "UIParent",
        "UnitClass",
        "issecretvalue",
    },
}

files["addon/tests"] = {
    allow_defined_top = true,
    globals = { "print", "WyrmworkDB" },
}
