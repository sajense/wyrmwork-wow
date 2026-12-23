-- Headless tests: loads the add-on against a small mock of the WoW API.
-- Run from the repo root: lua addon/tests/run.lua

local realPrint = print
local ADDON = "Wyrmwork"
local BUTTON_KINDS = { boolean = true, number = true }

local function load(missing, withBar, saved)
    local log, handler, settings, checkButton = {}, nil, {}, nil
    local function widget()
        local methods = {
            GetFrameLevel = function() return 1 end,
            IsShown = function(w) return w.shown end,
            SetShown = function(w, v) assert(type(v) == "boolean") w.shown = v end,
            Show = function(w) w.shown = true end,
            Hide = function(w) w.shown = false end,
            SetAtlas = function(w, a) assert(not missing[a], a) w.atlas = a end,
            SetTexture = function(_, file) return not missing[file] end,
            SetSize = function(w, width, height) w.width, w.height = width, height end,
            GetEffectiveScale = function() return 1 end,
            SetTexCoord = function(w, l, r) w.mirrored = l > r end,
            SetScript = function(_, _, fn) handler = fn end,
        }
        methods.CreateTexture = function() return widget() end
        return setmetatable({ shown = true }, { __index = function(_, key)
            return methods[key] or (key:match("^[SCR]%a+$") and function() end) or nil
        end })
    end
    _G["WyrmworkDB"] = saved
    _G.print = function(line) table.insert(log, line) end
    _G.CreateFrame = widget
    _G.GamepadMainActionBarFrame = withBar and widget() or nil
    local container = widget()
    container.PlayerPortrait = widget()
    _G.PlayerFrame = { PlayerFrameContainer = container }
    _G.UIParent = widget()
    _G.GetBuildInfo = function() return "1.60.1", "71619" end
    _G.GetPhysicalScreenSize = function() return 1280, 800 end
    _G.C_Texture = { GetAtlasInfo = function(atlas)
        if missing[atlas] then return nil end
        return { leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 }
    end }
    _G.MinimalSliderWithSteppersMixin = { Label = { Right = 1 } }
    _G.CreateSettingsButtonInitializer = function(_, _, click) checkButton = click return {} end
    _G.SettingsPanel = { GetLayout = function() return { AddInitializer = function() end } end }
    _G.Settings = {
        VarType = { Boolean = "boolean", Number = "number" },
        RegisterVerticalLayoutCategory = function() return {} end,
        RegisterProxySetting = function(_, var, kind, _, default, get, set)
            assert(BUTTON_KINDS[kind] and type(default) == kind and type(get()) == kind, var)
            settings[var:gsub("^WYRMWORK_", "")] = set
            return {}
        end,
        CreateCheckbox = function() end,
        CreateSliderOptions = function() return { SetLabelFormatter = function() end } end,
        CreateSlider = function() end,
        RegisterAddOnCategory = function() end,
    }
    local ns = {}
    for _, file in ipairs({ "Core", "Art", "Options" }) do
        assert(loadfile("addon/Wyrmwork/" .. file .. ".lua"))(ADDON, ns)
    end
    handler(nil, "ADDON_LOADED", ADDON)
    handler(nil, "PLAYER_LOGIN")
    _G.print = realPrint
    return ns, settings, log, checkButton
end

local tests = {}

function tests.shows_art_by_default()
    local ns, _, log = load({}, true)
    assert(ns.plate.left.shown and ns.plate.right.shown and ns.plate.stone.shown and ns.plate.metal.shown)
    assert(not ns.plate.bronze.shown)
    assert(ns.ring.shown and ns.ring.mirrored)
    assert(log[2]:find("missing: none"))
end

function tests.settings_change_the_art()
    local ns, set = load({}, true)
    set.wyverns(true)
    assert(ns.plate.left.atlas == "ui-hud-actionbar-wyvern-left")
    set.bronze(true)
    assert(ns.plate.bronze.shown and not ns.plate.metal.shown)
    set.gryphons(false)
    set.portrait(false)
    assert(not ns.plate.left.shown and not ns.ring.shown)
end

function tests.missing_art_is_reported_and_skipped()
    local ns, set, log = load({ ["heavybronze-frame-basic"] = true, ["ui-hud-actionbar-wyvern-left"] = true }, true)
    assert(log[2]:find("wyverns") and log[2]:find("bronze"))
    set.bronze(true)
    assert(ns.plate.metal.shown and not ns.plate.bronze.shown)
end

function tests.missing_stone_is_reported()
    local ns, _, log = load({ ["Interface\\FrameGeneral\\UI-Background-Rock"] = true }, true)
    assert(not ns.plate.hasStone and log[2]:find("stone"))
end

function tests.old_sizes_reset_once()
    local saved = { plateWidth = 430, plateHeight = 220, gryphonSize = 100, winged = true }
    local ns = load({}, true, saved)
    assert(ns.plate.width == 350 and ns.plate.height == 160 and saved.gryphonSize == 90)
    assert(saved.winged)
    saved.plateWidth = 400
    ns = load({}, true, saved)
    assert(ns.plate.width == 400)
end

function tests.works_without_the_crossbar()
    local ns, set, log = load({}, false)
    set.gryphonSize(120)
    assert(not ns.plate and log[4]:find("crossbar not found"))
end

local failed = 0
for name, test in pairs(tests) do
    local ok, err = pcall(test)
    _G.print = realPrint
    print((ok and "ok   " or "FAIL ") .. name .. (ok and "" or ": " .. tostring(err)))
    if not ok then failed = failed + 1 end
end
if failed > 0 then os.exit(1) end
