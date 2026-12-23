std = "lua51"
max_line_length = 120
self = false

files["addon/Wyrmwork"] = {
    globals = {
        "WyrmworkDB",
    },
    read_globals = {
        "C_Texture",
        "CreateFrame",
        "CreateSettingsButtonInitializer",
        "MinimalSliderWithSteppersMixin",
        "Settings",
        "SettingsPanel",
    },
}

files["addon/tests"] = {
    allow_defined_top = true,
    globals = { "print", "WyrmworkDB" },
}
