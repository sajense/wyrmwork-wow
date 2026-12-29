-- Headless tests: loads the add-on against a small mock of the WoW API.
-- Run from the repo root: lua addon/tests/run.lua

local realPrint = print
local ADDON = "Wyrmwork"
local BUTTON_KINDS = { boolean = true, number = true }

local FORM_SPELL = 2457

-- Durations are opaque here, like in the game: reading one is an error.
local function newDuration()
    return setmetatable({}, { __index = function(_, key)
        if key == "SetTimeFromStart" then return function() end end
        error("read " .. tostring(key) .. " from a duration")
    end })
end

local function load(missing, withBar, saved, startInCombat, noHUD, withOriginal)
    local log, handler, settings, checkButton = {}, nil, {}, nil
    local testingButtons = {}
    local game = { cooldowns = {}, combat = startInCombat or false, timers = {}, rotate = false }
    local function widget()
        local methods = {
            GetFrameLevel = function() return 1 end,
            SetFrameLevel = function(w, value) w.level = value end,
            SetFrameStrata = function(w, value) w.strata = value end,
            IsForbidden = function(w) return w.forbidden or false end,
            IsProtected = function(w) return w.protected or false end,
            GetVertexColor = function(w)
                local c = w.colour or {1, 1, 1, 1}
                return c[1], c[2], c[3], c[4] or 1
            end,
            GetChildren = function(w)
                local children = w.children or {}
                return children[1], children[2], children[3]
            end,
            IsShown = function(w) return w.shown end,
            IsVisible = function(w) return w.shown end,
            GetRect = function(w) return w.x, w.y, w.width, w.height end,
            SetShown = function(w, v) assert(type(v) == "boolean") w.shown = v end,
            Show = function(w) w.shown = true end,
            Hide = function(w) w.shown = false end,
            SetAtlas = function(w, a) assert(not missing[a], a) w.atlas = a end,
            SetTexture = function(w, file)
                w.file = file
                -- Our own files must be in the add-on folder.
                local own = tostring(file):match("^Interface\\AddOns\\(.+)$")
                if own then assert(io.open("addon/" .. own:gsub("\\", "/"), "rb"), file):close() end
                return not missing[file] and (withOriginal or not tostring(file):find("forged%-"))
            end,
            SetVertexColor = function(w, r, g, b, a)
                assert(r <= 1 and g <= 1 and b <= 1)
                w.colour = { r, g, b, a }
            end,
            SetSize = function(w, width, height) w.width, w.height = width, height end,
            GetWidth = function(w) return w.width end,
            GetHeight = function(w) return w.height end,
            SetAlpha = function(w, alpha) w.alpha = alpha end,
            SetStatusBarColor = function(w, r, g, b) w.barColour = { r, g, b } end,
            GetEffectiveScale = function() return 1 end,
            SetTexCoord = function(w, l, r) w.mirrored = l > r w.uv = {l, r} end,
            SetScript = function(w, script, fn)
                if script == "OnEvent" then
                    handler, game.fire = handler or fn, fn
                    game.core = handler
                end
                w[script] = fn
            end,
            SetText = function(w, text) w.text = text end,
            SetTimerDuration = function(w, d) assert(d) w.duration = d end,
            SetPoint = function(w, ...) w.point = { ... } end,
        }
        methods.CreateTexture = function() return widget() end
        methods.CreateFontString = methods.CreateTexture
        return setmetatable({ shown = true }, { __index = function(_, key)
            return methods[key] or (key:match("^[SCR]%a+$") and function() end) or nil
        end })
    end
    _G["WyrmworkDB"] = saved
    _G.print = function(line) table.insert(log, line) end
    _G.CreateFrame = widget
    _G.GamepadMainActionBarFrame = withBar and widget() or nil
    if withBar then
        local page = widget()
        game.compact = true
        page.ShouldUseCompactLayout = function() return game.compact end
        for _, name in ipairs({"TopCenteredAnchor", "LeftCenteredAnchor", "RightCenteredAnchor",
            "BottomCenteredAnchor"}) do
            local bar = widget()
            bar.Left, bar.Right = widget(), widget()
            page[name] = { Bar = bar }
        end
        _G.GamepadMainActionBarFrame.PageUnit = page
        game.page = page
    end
    local container = widget()
    container.PlayerPortrait = widget()
    container.PlayerPortrait:SetSize(60, 60)
    container:SetSize(232, 100)
    _G.PlayerFrame = not noHUD and { PlayerFrameContainer = container } or nil
    local target = widget()
    target.Portrait = widget()
    target.Portrait:SetSize(58, 58)
    target:SetSize(232, 100)
    _G.TargetFrame = not noHUD and { TargetFrameContainer = target } or nil
    _G.Minimap = not noHUD and widget() or nil
    if _G.Minimap then _G.Minimap:SetSize(198, 198) end
    _G.MinimapBackdrop = not noHUD and widget() or nil
    _G.CVarCallbackRegistry = {
        RegisterCallback = function(_, cvar, callback)
            assert(cvar == "rotateMinimap")
            game.rotateCallback = callback
        end,
        GetCVarValueBool = function(_, cvar)
            assert(cvar == "rotateMinimap")
            return game.rotate
        end,
    }
    _G.UIParent = widget()
    _G.UIParent:SetSize(1280, 800)
    _G.CompactPartyFrame = nil
    _G.CompactRaidFrameContainer = nil
    _G.CompactRaidGroupTypeEnum = { Raid = 1 }
    for i = 1, 10 do
        _G["ChatFrame" .. i] = nil
        _G["ChatFrame" .. i .. "Tab"] = nil
    end
    _G.CompactRaidFrameManager = nil
    _G.StatusTrackingBarManager = nil
    _G.BuffFrame, _G.DebuffFrame, _G.C_NamePlate = nil, nil, nil
    _G.C_Item, _G.C_Container = nil, nil
    _G.SwingTimerMainHandFrame = nil
    _G.SwingTimerOffHandFrame = nil
    _G.SwingTimerRangedFrame = nil
    game.widget = widget
    _G.GetBuildInfo = function() return "1.60.1", "71619" end
    _G.GetPhysicalScreenSize = function() return 1280, 800 end
    _G.C_Texture = { GetAtlasInfo = function(atlas)
        if missing[atlas] then return nil end
        return { width = 10, height = 5, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 }
    end }
    -- In combat the numbers are secret: a table can't be compared to a number.
    local secret = {}
    game.secret = secret
    _G.issecretvalue = function(value) return value == secret end
    _G.C_Spell = {
        GetSpellCooldown = function(id)
            local cd = game.cooldowns[id]
            local seconds = game.combat and secret or (cd and 30 or 0)
            return { isActive = cd ~= nil, isOnGCD = cd == "gcd", duration = seconds }
        end,
        GetSpellCooldownDuration = function(_, ignoreGCD) assert(ignoreGCD) return newDuration() end,
        GetSpellName = function(id) return "Spell " .. id end,
        GetSpellTexture = function() return 1 end,
    }
    _G.C_StringUtil = { CreateNumericRuleFormatter = widget }
    _G.C_DurationUtil = { CreateDuration = newDuration, CreateDurationTextBinding = widget }
    _G.C_Timer = { After = function(_, fn) table.insert(game.timers, fn) end }
    _G.Enum = {
        NumericRuleFormatRounding = { Up = 1, Down = 2 },
        StatusBarInterpolation = { Immediate = 0 },
        StatusBarTimerDirection = { RemainingTime = 1 },
    }
    _G.GetNumShapeshiftForms = function() return 1 end
    _G.GetShapeshiftFormInfo = function() return 1, true, true, FORM_SPELL end
    _G.GetTime = function() return 100 end
    _G.InCombatLockdown = function() return game.combat end
    _G.UnitClass = function() return "Warrior", "WARRIOR" end
    _G.CreateSettingsListSectionHeaderInitializer = function() return {} end
    _G.MinimalSliderWithSteppersMixin = { Label = { Right = 1 } }
    _G.CreateSettingsButtonInitializer = function(_, label, click)
        testingButtons[label] = click
        if label == "Check the art" then checkButton = click end
        return {}
    end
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
    for _, file in ipairs({ "Core", "Art", "HUD", "Extras", "Layout", "Cooldowns", "Options" }) do
        assert(loadfile("addon/Wyrmwork/" .. file .. ".lua"))(ADDON, ns)
    end
    handler(nil, "ADDON_LOADED", ADDON)
    handler(nil, "PLAYER_LOGIN")
    -- Login no longer dumps diagnostics into the chat; request the testing report.
    assert(#log == 0)
    if not startInCombat then checkButton() end
    _G.print = realPrint
    game.settings, game.testingButtons = settings, testingButtons
    -- Hidden design values remain supported in saved variables; test them separately
    -- from the compact in-game settings panel.
    local set = setmetatable({}, { __index = function(_, key)
        return settings[key] or (ns.DEFAULTS[key] ~= nil and function(value)
            ns.db[key] = value
            ns:Apply()
            ns.Cooldowns:Apply()
        end or nil)
    end })
    return ns, set, log, checkButton, game
end

local tests = {}

function tests.finished_layout_has_few_visible_settings()
    local ns, _, _, _, game = load({}, true)
    local count = 0
    for _ in pairs(game.settings) do count = count + 1 end
    assert(count == 3 and game.settings.theme and game.settings.cooldowns and game.settings.cooldownRight)
    assert(game.testingButtons["Check the art"] and game.testingButtons["Show sample cooldowns"])
    assert(not game.settings.plateWidth and not game.settings.gryphonSize)
    ns.db.plateWidth, ns.db.housing, ns.db.theme, ns.db.cooldownRight = 410, false, 2, true
    game.testingButtons["Restore artwork layout"]()
    assert(ns.db.plateWidth == 350 and ns.db.housing and ns.db.theme == 2 and ns.db.cooldownRight)
    assert(ns.plate.housingLeft.steel.shown and ns.plate.housingLeft.steel.width == 175)
end

function tests.housing_pair_is_atomic_and_combat_safe()
    local file = "Interface\\AddOns\\Wyrmwork\\Textures\\crossbar-housing-accent.tga"
    local ns, _, log = load({[file] = true}, true)
    assert(not ns.plate.housingLeft.steel.shown and not ns.plate.housingRight.steel.shown)
    assert(ns.plate.fade.shown and ns.plate.dragonLeft.steel.shown and log[2]:find("forge housing"))
    local set, check, game
    ns, set, log, check, game = load({}, true)
    assert(check and log)
    game.combat = true
    set.housing(false)
    assert(ns.plate.housingLeft.steel.shown and ns.pendingArt)
    game.combat = false
    game.core(nil, "PLAYER_REGEN_ENABLED")
    assert(not ns.plate.housingLeft.steel.shown and not ns.plate.housingRight.steel.shown)
end

function tests.shows_art_by_default()
    local ns, _, log = load({}, true)
    local plate = ns.plate
    assert(plate.dragonLeft.steel.shown and plate.dragonRight.accent.shown and plate.fade.shown)
    assert(plate.housingLeft.steel.shown and plate.housingRight.accent.shown)
    assert(plate.housingLeft.steel.width == 175 and plate.housingRight.steel.mirrored)
    assert(plate.ledgeLeft.steel.shown and plate.ledgeMiddle.accent.shown and plate.ledgeRight.steel.shown)
    assert(not plate.left.shown and not plate.right.shown)
    assert(not ns.plate.stone.shown and not ns.plate.metal.shown)
    assert(not ns.plate.bronze.shown)
    assert(not ns.ring.shown)
    assert(ns.hud.playerPiece.steel.shown and ns.hud.targetPiece.steel.shown and ns.hud.mapPiece.steel.shown)
    assert(log[2]:find("missing: none"))
end

function tests.settings_change_the_art()
    local ns, set = load({}, true)
    set.theme(5)
    assert(ns.ring.shown and ns.ring.mirrored)
    assert(ns.plate.left.shown and not ns.plate.dragonLeft.steel.shown and not ns.plate.ledgeLeft.steel.shown)
    assert(not ns.plate.housingLeft.steel.shown and not ns.plate.housingRight.steel.shown)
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
    set.theme(5)
    set.metal(true)
    set.bronze(true)
    assert(ns.plate.metal.shown and not ns.plate.bronze.shown)
end

function tests.themes_only_change_colours()
    local ns, set = load({}, true)
    local dragon, ledge = ns.plate.dragonLeft, ns.plate.ledgeMiddle
    local width, length, red = dragon.steel.width, ledge.steel.width, dragon.accent.colour[1]
    set.theme(2)
    assert(dragon.accent.shown and dragon.accent.colour[1] ~= red)
    set.theme(4)
    assert(dragon.steel.shown and not dragon.accent.shown and not ledge.accent.shown)
    assert(dragon.steel.width == width and ledge.steel.width == length)
end

function tests.ledge_reaches_under_the_dragons()
    local ns, set = load({}, true)
    local ledge = ns.plate.ledgeMiddle.steel
    assert(ledge.width + 48 > 350 + 2 * 100)
    set.gryphons(false)
    assert(ledge.shown and ledge.width + 48 == 350)
    set.ledge(false)
    assert(not ledge.shown)
end

function tests.blizzard_dragons_replace_ours_if_a_file_fails()
    local file = "Interface\\AddOns\\Wyrmwork\\Textures\\dragon-left-steel.tga"
    local ns, _, log = load({ [file] = true }, true)
    assert(ns.plate.left.shown and ns.plate.right.shown and not ns.plate.dragonRight.steel.shown)
    assert(ns.plate.ledgeLeft.steel.shown and log[2]:find("Wyrmwork dragons"))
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

function tests.custom_themes_hide_legacy_art_without_losing_settings()
    local saved = { layout = 2, plateWidth = 400, stone = true, metal = true, bronze = true, portrait = true }
    local ns, set = load({}, true, saved)
    assert(ns.plate.width == 400 and saved.stone and saved.metal and saved.bronze and saved.portrait)
    for theme = 1, 4 do
        set.theme(theme)
        assert(not ns.plate.stone.shown and not ns.plate.metal.shown and not ns.plate.bronze.shown)
        assert(not ns.ring.shown)
    end
    set.theme(5)
    assert(ns.plate.stone.shown and ns.plate.bronze.shown and ns.ring.shown)
    set.bronze(false)
    assert(ns.plate.metal.shown)
    set.theme(1)
    ns = load({}, true, saved)
    assert(not ns.plate.stone.shown and not ns.plate.metal.shown and saved.stone and saved.metal)
end

function tests.art_changes_are_deferred_in_combat()
    local ns, set, _, _, game = load({}, true)
    game.combat = true
    set.theme(5)
    set.plateWidth(420)
    assert(ns.db.theme == 5 and ns.db.plateWidth == 420 and ns.pendingArt)
    assert(ns.plate.dragonLeft.steel.shown and not ns.plate.left.shown and ns.plate.width == 350)
    game.combat = false
    game.core(nil, "PLAYER_REGEN_ENABLED")
    assert(not ns.pendingArt and not ns.plate.dragonLeft.steel.shown and ns.plate.left.shown)
    assert(ns.plate.width == 420)
end

function tests.art_creation_waits_if_login_is_in_combat()
    local ns, set, _, _, game = load({}, true, nil, true)
    assert(not ns.plate and not ns.ring and ns.pendingCreate)
    set.theme(2)
    game.combat = false
    -- The diagnostic prints after the deferred creation.
    game.core(nil, "PLAYER_REGEN_ENABLED")
    assert(ns.plate.dragonLeft.steel.shown and not ns.pendingCreate and not ns.pendingArt)
    assert(ns.db.theme == 2)
end

function tests.hud_modules_follow_theme_and_opacity()
    local ns, set = load({}, true)
    local player, target, map = ns.hud.playerPiece, ns.hud.targetPiece, ns.hud.mapPiece
    assert(not player.steel.mirrored and target.steel.mirrored)
    assert(player.steel.width == 232 and map.steel.width == 256)
    assert(player.steel.point[2] == ns.hud.player and map.steel.point[2] == ns.hud.map)
    assert(ns.hud.player.width == 232 and ns.hud.map.width == 198)
    set.unitTrimOpacity(55)
    assert(player.steel.alpha == .55 and target.accent.alpha == .55)
    set.playerTrim(false)
    assert(not player.steel.shown and target.steel.shown)
    set.minimapTrimOpacity(0)
    assert(not map.steel.shown)
    set.minimapTrimOpacity(75)
    set.theme(4)
    assert(target.steel.shown and not target.accent.shown and map.steel.shown and not map.accent.shown)
    set.theme(5)
    assert(not target.steel.shown and not map.steel.shown)
    set.theme(2)
    assert(not player.steel.shown and target.accent.shown and map.accent.shown)
end

function tests.rotating_minimap_and_unknown_geometry_fail_closed()
    local ns, set, _, _, game = load({}, true)
    local hud = ns.hud
    game.rotate = true
    game.rotateCallback()
    assert(not hud.mapPiece.steel.shown and hud.targetPiece.steel.shown)
    game.rotate = false
    game.rotateCallback()
    assert(hud.mapPiece.steel.shown)
    hud.map.width = 200
    ns:Apply()
    assert(not hud.mapPiece.steel.shown)
    hud.map.width = 198
    hud.target.height = game.secret
    set.theme(3)
    assert(hud.mapPiece.steel.shown and not hud.targetPiece.steel.shown)
    hud.target.height = 100
    ns:Apply()
    assert(hud.targetPiece.steel.shown)
end

function tests.hud_changes_wait_for_combat_to_end()
    local ns, set, _, _, game = load({}, true)
    local hud = ns.hud
    game.combat = true
    set.targetTrim(false)
    game.rotate = true
    game.rotateCallback()
    assert(hud.targetPiece.steel.shown and hud.mapPiece.steel.shown and ns.pendingArt)
    game.combat = false
    game.core(nil, "PLAYER_REGEN_ENABLED")
    assert(not hud.targetPiece.steel.shown and not hud.mapPiece.steel.shown and not ns.pendingArt)
end

function tests.hud_missing_files_or_containers_fall_back()
    local file = "Interface\\AddOns\\Wyrmwork\\Textures\\unit-trim-accent.tga"
    local ns = load({[file] = true}, true)
    assert(not ns.hud.playerPiece.steel.shown and not ns.hud.targetPiece.steel.shown)
    assert(ns.hud.mapPiece.steel.shown and ns.plate.dragonLeft.steel.shown)
    ns = load({}, true, nil, false, true)
    assert(not ns.hud.playerPiece and not ns.hud.targetPiece and not ns.hud.mapPiece)
    assert(ns.plate.dragonLeft.steel.shown)
end

function tests.fade_can_be_turned_off()
    local ns, set = load({}, true)
    set.fade(0)
    assert(not ns.plate.fade.shown)
end

function tests.works_without_the_crossbar()
    local ns, set, log = load({}, false)
    set.gryphonSize(120)
    assert(not ns.plate and table.concat(log, "\n"):find("crossbar not found"))
end

local function cast(game, id, cooldown)
    game.cooldowns[id] = cooldown
    game.fire(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "guid", id)
    game.fire(nil, "SPELL_UPDATE_COOLDOWN", id)
end

function tests.lists_a_cooldown_after_its_first_use_in_combat()
    local ns, set, _, _, game = load({}, true)
    local C = ns.Cooldowns
    game.combat = true
    cast(game, 1, "gcd")
    assert(#C.running == 0)
    cast(game, 2, "real")
    cast(game, 1, "gcd")
    assert(#C.running == 1 and C.rows[1].shown and C.rows[1].label.text == "Spell 2")
    assert(not set["SPELL_Spell 2"])
    game.combat = false
    game.fire(nil, "PLAYER_REGEN_ENABLED")
    set["SPELL_Spell 2"](false)
    assert(#C.running == 0 and not C.rows[1].shown)
end

function tests.finished_cooldowns_leave_the_list()
    local ns, _, _, _, game = load({}, true)
    local C = ns.Cooldowns
    cast(game, 2, "real")
    cast(game, 3, "real")
    assert(C.rows[2].label.text == "Spell 3")
    C.rows[1].swipe.OnCooldownDone()
    for _, fn in ipairs(game.timers) do fn() end
    assert(C.rows[1].label.text == "Spell 3" and not C.rows[2].shown)
    game.cooldowns = {}
    game.fire(nil, "SPELL_UPDATE_COOLDOWN")
    assert(not C.rows[1].shown)
end

function tests.stances_are_not_listed()
    local ns, _, _, _, game = load({}, true)
    cast(game, FORM_SPELL, "real")
    assert(not next(ns.Cooldowns.spells))
end

function tests.row_limit_and_side()
    local ns, set, _, _, game = load({}, true)
    set.cooldownRows(3)
    for id = 1, 5 do cast(game, id, "real") end
    assert(#ns.Cooldowns.rows == 3)
    set.cooldownRight(true)
    assert(ns.Cooldowns.list.point[1] == "TOPRIGHT")
    set.cooldowns(false)
    assert(not ns.Cooldowns.list.shown)
end

function tests.cooldown_art_matches_theme_and_falls_back()
    local ns, set, _, _, game = load({}, true)
    cast(game, 2, "real")
    local row = ns.Cooldowns.rows[1]
    assert(row.width == 236 and row.trim.steel.width == 204 and not row.border.shown and row.trim.accent.shown)
    local red = row.bar.barColour[1]
    ns.Cooldowns:ShowSample()
    set.theme(2)
    assert(row.trim.accent.shown and row.bar.barColour[1] ~= red)
    set.theme(5)
    assert(row.border.shown and not row.trim.steel.shown)
    set.theme(1)
    set.cooldownTrim(false)
    assert(row.border.shown and not row.trim.accent.shown and row.label.text == "Sample cooldown 1")
    local file = "Interface\\AddOns\\Wyrmwork\\Textures\\cooldown-trim-steel.tga"
    ns, _, _, _, game = load({[file] = true}, true)
    cast(game, 2, "real")
    row = ns.Cooldowns.rows[1]
    assert(row.border.shown and not row.trim.steel.shown and row.label.text == "Spell 2")
end

function tests.sample_ends_in_combat_and_keeps_real_spells()
    local ns, set, _, _, game = load({}, true)
    local C = ns.Cooldowns
    cast(game, 2, "real")
    C:ShowSample()
    assert(C.rows[3].shown and C.rows[1].label.text == "Sample cooldown 1")
    set.cooldownX(100)
    assert(C.rows[3].shown)
    game.combat = true
    game.fire(nil, "PLAYER_REGEN_DISABLED")
    assert(C.rows[1].label.text == "Spell 2" and not C.rows[2].shown)
    assert(not next(C.spells, (next(C.spells))))
end

function tests.light_crests_follow_only_matching_forever_portraits()
    local ns, set, _, _, game = load({}, true, nil, false, false, true)
    local hud = ns.hud
    local left, right = hud.playerCrest.texture, hud.targetCrest.texture
    assert(left.shown and right.shown and right.mirrored and not left.mirrored)
    assert(left.point[2] == hud.player.PlayerPortrait and right.point[2] == hud.target.Portrait)
    assert(left.point[4] == -23 and right.point[4] == 23 and left.point[5] == 41)
    set.unitTrimOpacity(55)
    assert(left.alpha == .55 and right.alpha == .55)
    game.combat = true
    hud.target.Portrait.width = game.secret
    ns:Apply()
    assert(right.shown)
    game.combat = false
    ns:Apply()
    assert(left.shown and not right.shown)
    hud.target.Portrait.width = 58
    hud.player.width = 240
    ns:Apply()
    assert(not left.shown and right.shown)
    set.theme(2)
    assert(not left.shown and not right.shown)
end

function tests.original_forge_is_default_and_fallback_stays_available()
    local ns, set, _, _, game = load({}, true, nil, false, false, true)
    assert(ns.plate.embrace.texture.point[2] == game.page.BottomCenteredAnchor)
    assert(not ns.plate.rail.texture.shown)
    assert(ns.plate.ironFoundation.texture.shown and not ns.plate.forgedLeft.texture.shown)
    assert(not ns.plate.forgedCradle.texture.shown and not ns.plate.fade.shown)
    assert(not ns.plate.housingLeft.steel.shown and not ns.plate.dragonLeft.steel.shown)
    assert(not ns.hud.playerIron.texture.shown and not ns.hud.mapIron.texture.shown)
    assert(not ns.hud.playerPiece.steel.shown and not ns.hud.mapPiece.steel.shown)
    cast(game, 2, "real")
    local row = ns.Cooldowns.rows[1]
    assert(row.spark.texture.shown and row.casing.texture.shown and row.casing.texture.point[2] == row.icon)
    assert(row.progress.shown and row.progress.duration == row.bar.duration)
    assert(ns.Cooldowns.rows[1].dark.shown and not ns.Cooldowns.rows[1].background.shown)
    set.theme(2)
    assert(not row.progress.shown and not row.spark.texture.shown and not row.casing.texture.shown)
    assert(not ns.plate.ironFoundation.texture.shown and ns.plate.housingLeft.steel.shown)
    assert(not ns.hud.playerIron.texture.shown and ns.hud.playerPiece.steel.shown)
    set.theme(5)
    assert(not ns.plate.ironFoundation.texture.shown and not ns.hud.mapIron.texture.shown)
end

function tests.original_asset_missing_uses_previous_safe_art()
    local base = "Interface\\AddOns\\Wyrmwork\\Textures\\"
    local ns = load({[base .. "forged-embrace.tga"] = true, [base .. "forged-light.tga"] = true},
        true, nil, false, false, true)
    assert(not ns.plate.ironFoundation.texture.shown and ns.plate.forgedLeft.texture.shown)
    assert(ns.plate.forgedCradle.texture.shown and not ns.plate.dragonLeft.steel.shown)
    ns = load({
        [base .. "forged-embrace.tga"] = true, [base .. "forged-light.tga"] = true,
        [base .. "forged-cradle.tga"] = true,
        [base .. "forged-iron-unit.tga"] = true, [base .. "forged-iron-map.tga"] = true,
    }, true, nil, false, false, true)
    assert(not ns.plate.forgedLeft.texture.shown and not ns.plate.forgedCradle.texture.shown)
    assert(ns.plate.dragonLeft.steel.shown and ns.plate.housingLeft.steel.shown)
    assert(ns.hud.playerOriginal.texture.shown and ns.hud.mapOriginal.texture.shown)
end

function tests.native_group_roster_gets_art_and_cooldowns_move_without_mutation()
    local ns, set, _, _, game = load({}, true, nil, false, false, true)
    local frame = game.widget()
    frame.healthBar, frame.selectionHighlight = {}, {}
    frame.x, frame.y, frame.width, frame.height = 16, 630, 150, 36
    _G.CompactPartyFrame = { memberUnitFrames = {frame} }
    assert(ns.Cooldowns.list.point[5] == -26)
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(ns.extras.units[frame].texture.shown and ns.Cooldowns.list.point[5] == -180)
    assert(not frame.point and frame.shown and frame.width == 150)
    assert(ns.Cooldowns.spaceRows == 6)
    game.combat = true
    frame.shown = false
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(ns.Cooldowns.list.point[5] == -180)
    game.combat = false
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(ns.Cooldowns.list.point[5] == -26)
    set.theme(5)
    assert(not ns.extras.units[frame].texture.shown)
end

function tests.drawers_chat_and_swing_art_uses_native_visibility()
    local ns, set, _, _, game = load({}, true, nil, false, false, true)
    local chat, drawer, prompt, swing = game.widget(), game.widget(), game.widget(), game.widget()
    _G.ChatFrame1, _G.SwingTimerMainHandFrame = chat, swing
    _G.ChatFrame1Tab, chat.editBox = game.widget(), game.widget()
    _G.CompactRaidFrameManager = { displayFrame = drawer, GamepadInputIcon = prompt }
    local xp = game.widget()
    xp.BarFrameTexture, swing.Border = game.widget(), game.widget()
    _G.StatusTrackingBarManager = { MainStatusTrackingBarContainer = xp }
    ns:Apply()
    assert(not ns.extras.borders[xp] and not xp.point)
    assert(not xp.BarFrameTexture.colour and not swing.Border.colour)
    assert(ns.extras.borders[chat].background.shown and ns.extras.borders[drawer].complete)
    assert(ns.extras.borders[chat].panel.point[2] == chat and ns.extras.borders[chat].panel.point[5] == -3)
    assert(not ns.extras.borders[chat.editBox] and not ns.extras.borders[_G.ChatFrame1Tab])
    assert(not chat.point and not chat.editBox.point and not _G.ChatFrame1Tab.point)
    assert(ns.extras.borders[prompt].pieces[1].texture.shown)
    drawer.shown = false
    ns:Apply()
    assert(not drawer.shown and prompt.shown)
    set.theme(5)
    assert(not ns.extras.borders[chat].background.shown)
    assert(not xp.BarFrameTexture.colour and not swing.Border.colour)
end

function tests.compact_shell_survives_modifier_changes_and_defers_art_changes()
    local ns, set, _, _, game = load({}, true, nil, false, false, true)
    local page = game.page
    local top, right = page.TopCenteredAnchor.Bar, page.RightCenteredAnchor.Bar
    local pair = ns.extras.nests[top]
    assert(pair.backing.strata == "BACKGROUND" and pair.backing.level == 0)
    assert(pair[1].panel.point[2] == top and pair[2].panel.point[2] == top)
    assert(ns.extras.nests[right][2].panel.point[2] == right)
    game.combat, game.compact = true, false
    top.shown, right.shown = false, true
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(pair[1].background.shown and ns.extras.nests[right][1].background.shown)
    assert(not top.shown and right.shown and not right.point)
    game.combat = false
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(not pair[1].background.shown)
    assert(ns.plate.rail.texture.shown and not ns.plate.embrace.texture.shown)
    game.compact = true
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(pair[2].background.shown)
    assert(ns.plate.embrace.texture.shown and not ns.plate.rail.texture.shown)
    set.theme(5)
    assert(not pair[2].background.shown)
end

function tests.iron_shell_missing_preserves_native_buttons()
    local base = "Interface\\AddOns\\Wyrmwork\\Textures\\"
    local ns, _, _, _, game = load({[base .. "crossbar-fade-mask.tga"] = true},
        true, nil, false, false, true)
    local bar = game.page.BottomCenteredAnchor.Bar
    assert(not ns.extras.nests[bar][1].background.shown and bar.shown)
end

function tests.potion_icon_resolves_before_combat_and_survives_last_item()
    local ns, _, _, _, game = load({}, true, nil, false, false, true)
    local C = ns.Cooldowns
    local items = { 101 }
    _G.C_Container = {
        GetContainerNumSlots = function(bag) assert(not game.combat) return bag == 0 and #items or 0 end,
        GetContainerItemID = function(_, slot) assert(not game.combat) return items[slot] end,
    }
    _G.C_Item = {
        GetItemSpell = function() assert(not game.combat) return "Healing Potion", 123 end,
        GetItemIconByID = function(id) assert(not game.combat) return id + 1000 end,
    }
    C:RefreshItemIcons()
    game.combat = true
    cast(game, 123, "real")
    assert(C.rows[1].icon.file == 1101)
    items = {}
    game.fire(nil, "BAG_UPDATE_DELAYED")
    assert(C.rows[1].icon.file == 1101)
    game.combat = false
    C:RefreshItemIcons()
    assert(C.spells["Spell 123"].itemIcon == 1101)
    items = {101, 102}
    C:RefreshItemIcons()
    assert(not C.spells["Spell 123"].itemIcon)
    C:Draw()
    assert(C.rows[1].icon.file == 1)
end

function tests.nameplate_and_aura_art_skips_forbidden_and_combat()
    local ns, _, _, _, game = load({}, true, nil, false, false, true)
    local plate, unit, bars, health = game.widget(), game.widget(), game.widget(), game.widget()
    plate.UnitFrame, unit.HealthBarsContainer, bars.healthBar = unit, bars, health
    local button, forbidden = game.widget(), game.widget()
    button.Icon, forbidden.Icon, forbidden.forbidden = game.widget(), game.widget(), true
    _G.BuffFrame = game.widget()
    _G.BuffFrame.auraFrames = {button, forbidden}
    _G.C_NamePlate = {GetNamePlates = function() assert(not game.combat) return {plate} end}
    game.combat = true
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(not next(ns.extras.details))
    game.combat = false
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(ns.extras.details[button].texture.shown and ns.extras.details[health].texture.shown)
    assert(not ns.extras.details[forbidden] and not health.point and not button.point)
end

function tests.iron_assets_do_not_double_tint_and_leave_native_dimensions_alone()
    local ns, set = load({}, true, nil, false, false, true)
    assert(ns.plate.ironFoundation.texture.colour[1] == 1)
    assert(ns.plate.ironFoundation.texture.width == 512 and ns.plate.ironFoundation.texture.height == 128)
    assert(ns.hud.playerIron.texture.colour[1] == 1 and ns.hud.mapIron.texture.colour[1] == 1)
    assert(ns.hud.targetIron.texture.mirrored and not ns.hud.playerIron.texture.mirrored)
    assert(ns.hud.player.width == 232 and ns.hud.map.width == 198)
    set.gryphons(false)
    assert(not ns.plate.ironFoundation.texture.shown and ns.plate.forgedCradle.texture.shown)
    set.gryphons(true)
    assert(ns.plate.ironFoundation.texture.shown)
end

function tests.iron_textures_are_uncompressed_rgba_with_clear_native_windows()
    local function read(name, w, h)
        local file = assert(io.open("addon/Wyrmwork/Textures/" .. name .. ".tga", "rb"))
        local data = file:read("*a")
        file:close()
        local a, b, c, d, depth, descriptor = data:byte(13, 18)
        assert(a + 256 * b == w and c + 256 * d == h)
        assert(data:byte(3) == 2 and depth == 32 and descriptor % 16 == 8)
        assert(#data == 18 + w * h * 4)
        local function alpha(x, y)
            if math.floor(descriptor / 32) % 2 == 0 then y = h - 1 - y end
            return data:byte(22 + (y * w + x) * 4)
        end
        local opaque = false
        for y = 0, h - 1, 4 do
            for x = 0, w - 1, 4 do
                if alpha(x, y) > 200 then opaque = true end
            end
        end
        assert(opaque)
        return alpha
    end
    local crest = read("forged-crest", 128, 128)
    read("forged-spark", 32, 32)
    for x = 0, 127 do
        for y = 0, 127 do
            if (x - 110)^2 + (y - 146)^2 <= 64^2 then assert(crest(x, y) == 0) end
        end
    end
    local arc = read("forged-embrace", 1024, 256)
    local function clear(cx, cy, radius)
        for x = cx - radius, cx + radius do
            for y = cy - radius, cy + radius do
                local row = 68 - y * 2
                if row >= 0 and row < 256 then
                    assert(arc(512 + x * 2, row) < 40, x .. "," .. y)
                end
            end
        end
    end
    for _, x in ipairs({-92, -24, 25, 85, -119, -31, 32, 108}) do clear(x, 0, 21) end
    for _, x in ipairs({-58, 55, -75, 70}) do
        clear(x, 23, 21)
        clear(x, -23, 21)
    end
    clear(140, -52, 18)
    local foundation = read("forged-light", 1024, 256)
    local rail = read("forged-fitted-xp", 1024, 64)
    for x = 48, 975 do
        for y = 10, 41 do assert(rail(x, y) == 0) end
    end
    local diamond = read("forged-iron-diamond", 256, 256)
    local unit = read("forged-iron-unit", 512, 256)
    local map = read("forged-iron-map", 512, 512)
    assert(foundation(512, 255) == 0 and foundation(512, 170) > 0)
    assert(foundation(1000, 64) == 0 and diamond(128, 230) == 0)
    assert(unit(132, 126) == 0 and unit(300, 128) == 0)
    for y = 60, 452, 8 do
        for x = 60, 452, 8 do
            if (x - 256)^2 + (y - 256)^2 < 197^2 then assert(map(x, y) == 0) end
        end
    end
end

-- Real Forever enum names and raw settings, but isolated mock layouts.
local function layoutFixture()
    local ns, _, _, _, game = load({}, true, nil, false, false, true)
    local E = _G.Enum
    E.EditModeLayoutType = {Preset = 0, Account = 1, Character = 2}
    E.InputDeviceInterfaceType = {Gamepad = 1, Mkb = 0}
    E.EditModeSystem = {GamepadMainActionBar = 30, UnitFrame = 3, SwingTimer = 29,
        ChatFrame = 8, CooldownViewer = 20, Minimap = 9, StatusTrackingBar = 12}
    E.EditModeUnitFrameSystemIndices = {Player = 1, Target = 2, Party = 4, Raid = 5}
    E.EditModeUnitFrameSetting = {UseRaidStylePartyFrames = 4, UseHorizontalGroups = 6,
        FrameWidth = 10, FrameHeight = 11, RaidGroupDisplayType = 13}
    E.RaidGroupDisplayType = {SeparateGroupsVertical = 0}
    E.EditModeSwingTimerSetting = {Scale = 0, Width = 3, Height = 4, Visibility = 2,
        ShowBarTitle = 5, ShowTime = 6}
    E.EditModeSwingTimerSystemIndices = {MainHand = 1, OffHand = 2, Ranged = 3}
    E.EditModeSwingTimerVisibility = {InCombat = 1}
    E.EditModeGamepadMainActionBarSetting = {Compact = 0}
    E.EditModeChatFrameSetting = {WidthHundreds = 0, WidthTensAndOnes = 1,
        HeightHundreds = 2, HeightTensAndOnes = 3}
    E.EditModeStatusTrackingBarSystemIndices = {StatusTrackingBar1 = 1, StatusTrackingBar2 = 2}
    E.EditModeStatusTrackingBarSetting = {Size = 0}
    E.EditModeCooldownViewerSystemIndices = {Essential = 1, Utility = 2, BuffIcon = 3, BuffBar = 4}
    E.EditModeCooldownViewerSetting = {VisibleSetting = 6}
    E.CooldownViewerVisibleSetting = {Hidden = 2}
    local function system(kind, index, keys)
        local entry = {system = kind, systemIndex = index, settings = {},
            anchorInfo = {point = "CENTER", relativeTo = "UIParent", relativePoint = "CENTER",
                offsetX = 0, offsetY = 0}, isInDefaultPosition = true}
        for _, k in ipairs(keys or {}) do table.insert(entry.settings, {setting = k, value = 0}) end
        return entry
    end
    local active = {layoutName = "My gamepad", layoutType = 1, interfaceStyle = 1,
        systems = {system(30,nil,{0}), system(3,1), system(3,2),
            system(3,4,{4,6,10,11}), system(3,5,{10,11,13}),
            system(29,1,{0,2,3,4,5,6}), system(29,2,{0,2,3,4,5,6}), system(29,3,{0,2,3,4,5,6}),
            system(8,nil,{0,1,2,3}), system(20,1,{6}), system(20,2,{6}), system(20,3,{6}),
            system(20,4,{6}), system(9,nil,{}), system(12,1,{0}), system(12,2,{0})}}
    local preset = {layoutName = "Preset", layoutType = 0, interfaceStyle = 1, systems = {}}
    local all = {preset, active}
    local raw = {layouts = {active}, activeLayout = 2}
    local manager = {GetLayouts = function() return all end, GetActiveLayoutInfo = function() return active end,
        HasActiveChanges = function() return false end, IsShown = function() return false end}
    local calls = {}
    local api = {
        GetLayouts = function() return raw end,
        IsValidLayoutName = function(name) return name == "Wyrmwork Deck Fit" end,
        SaveLayouts = function(payload) calls.save = payload end,
        OnLayoutAdded = function(index, activate, imported) calls.add = {index, activate, imported} end,
    }
    _G.EditModeManagerFrame, _G.C_EditMode = manager, api
    _G.Constants = {EditModeConsts = {EditModeMaxLayoutsPerType = 5}}
    return ns, game, active, all, raw, calls, manager, api
end

function tests.deck_layout_is_a_detached_character_copy()
    local ns, _, active, all, raw, calls = layoutFixture()
    assert(ns:InstallDeckLayout())
    assert(#all == 2 and #raw.layouts == 1 and active.layoutName == "My gamepad")
    local saved = calls.save
    assert(saved.activeLayout == 2 and #saved.layouts == 3)
    assert(saved.layouts[2] ~= active and saved.layouts[2].systems[1] ~= active.systems[1])
    local layout = saved.layouts[3]
    assert(layout.layoutName == "Wyrmwork Deck Fit" and layout.layoutType == 2)
    assert(calls.add[1] == 3 and calls.add[2] and calls.add[3])
    local sys = layout.systems
    assert(sys[1].anchorInfo.offsetY == 90 and sys[1].settings[1].value == 1)
    assert(sys[2].anchorInfo.offsetX == -70 and sys[3].anchorInfo.offsetX == 70)
    assert(sys[2].anchorInfo.offsetY == 330 and sys[3].anchorInfo.offsetY == 330)
    assert(sys[15].anchorInfo.offsetY == 18 and sys[16].anchorInfo.offsetY == 49)
    assert(sys[15].settings[1].value == 8 and sys[16].settings[1].value == 8)
    assert(sys[9].anchorInfo.offsetY == 57)
    assert(sys[14].anchorInfo.offsetX == -12 and sys[14].anchorInfo.point == "TOPRIGHT")
    assert(sys[4].settings[1].value == 1 and sys[4].anchorInfo.relativeTo == "CompactRaidFrameManager")
    assert(sys[6].anchorInfo.relativeTo == "PlayerFrame" and sys[6].anchorInfo.offsetY == -10)
    assert(sys[8].anchorInfo.offsetY == -46 and sys[8].settings[2].value == 1)
    assert(sys[6].settings[1].value == 4)
    assert(sys[9].settings[1].value == 2 and sys[9].settings[2].value == 50)
    assert(sys[10].settings[1].value == 2 and sys[11].settings[1].value == 2)
    assert(sys[12].settings[1].value == 0 and sys[13].settings[1].value == 0)
    assert(active.systems[1].anchorInfo.point == "CENTER" and active.systems[1].settings[1].value == 0)
end

function tests.deck_layout_fails_closed_in_combat_or_with_incomplete_layout()
    local ns, game, active, _, _, calls, manager = layoutFixture()
    game.combat = true
    assert(not ns:InstallDeckLayout() and not calls.save)
    game.combat = false
    manager.HasActiveChanges = function() return true end
    assert(not ns:InstallDeckLayout() and not calls.save)
    manager.HasActiveChanges = function() return false end
    active.systems[1].settings = {}
    assert(not ns:InstallDeckLayout() and not calls.save)
end

function tests.deck_layout_never_overwrites_own_or_other_layout()
    local ns, _, active, all, raw, calls = layoutFixture()
    active.layoutName = "wyrmwork deck fit"
    assert(not ns:InstallDeckLayout() and not calls.save)
    active.layoutName = "My gamepad"
    active.interfaceStyle = 0
    assert(not ns:InstallDeckLayout() and not calls.save)
    active.interfaceStyle = 1
    all[3] = {layoutName = "Unrelated layout", layoutType = 2, interfaceStyle = 1, systems = {}}
    raw.layouts[2] = all[3]
    _G.Constants.EditModeConsts.EditModeMaxLayoutsPerType = 1
    assert(not ns:InstallDeckLayout() and not calls.save)
end

function tests.forge_layout_preserves_previous_wyrmwork_deck()
    local ns, _, active, all, raw, calls = layoutFixture()
    active.layoutName = "Wyrmwork Deck"
    assert(ns:InstallDeckLayout())
    assert(#all == 2 and raw.layouts[1] == active)
    assert(calls.save.layouts[2].layoutName == "Wyrmwork Deck")
    assert(calls.save.layouts[3].layoutName == "Wyrmwork Deck Fit")
end

function tests.deck_layout_keeps_native_viewers_when_wyrmwork_cooldowns_disabled()
    local ns, _, active = layoutFixture()
    ns.db.cooldowns = false
    local layout = ns:BuildDeckLayout(active)
    assert(layout.systems[10].settings[1].value == 0)
    assert(layout.systems[11].settings[1].value == 0)
end

function tests.deck_layout_save_failure_does_not_activate()
    local ns, _, _, _, _, calls, _, api = layoutFixture()
    api.SaveLayouts = function() error("declined") end
    assert(not ns:InstallDeckLayout() and not calls.add)
end

function tests.cooldown_position_reserves_visible_drawer()
    local ns, _, _, _, game = load({}, true, nil, false, false, true)
    local drawer = game.widget()
    drawer.x, drawer.y, drawer.width, drawer.height = 7, 520, 200, 140
    _G.CompactRaidFrameManager = {displayFrame = drawer}
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(ns.Cooldowns.list.point[5] == -290)
    drawer.shown = false
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(ns.Cooldowns.list.point[5] == -26)
end

function tests.deck_layout_refuses_secret_or_out_of_sync_snapshots()
    local ns, game, active, _, raw, calls = layoutFixture()
    raw.activeLayout = game.secret
    assert(not ns:InstallDeckLayout() and not calls.save)
    raw.activeLayout = 2
    raw.layouts = {}
    assert(not ns:InstallDeckLayout() and not calls.save)
    raw.layouts = {active}
    active.systems[1].settings[1].value = game.secret
    assert(not ns:InstallDeckLayout() and not calls.save)
end

function tests.raid_roster_clearance_ignores_non_raid_and_offscreen_units()
    local ns, _, _, _, game = load({}, true, nil, false, false, true)
    local raid, nonRaid, offside = game.widget(), game.widget(), game.widget()
    raid.healthBar, raid.selectionHighlight, raid.groupType = {}, {}, 1
    raid.x, raid.y, raid.width, raid.height = 40, 570, 72, 36
    nonRaid.x, nonRaid.y, nonRaid.width, nonRaid.height, nonRaid.groupType = 40, 450, 72, 36, 0
    offside.x, offside.y, offside.width, offside.height, offside.groupType = 600, 450, 72, 36, 1
    _G.CompactRaidFrameContainer = {ApplyToFrames = function(_, kind, cb)
        assert(kind == "normal")
        cb(raid)
        cb(nonRaid)
        cb(offside)
    end}
    ns.extras.watcher.OnUpdate(nil, 0.6)
    assert(ns.extras.units[raid].texture.shown and not ns.extras.units[nonRaid])
    assert(ns.Cooldowns.list.point[5] == -240)
    assert(not raid.point and not nonRaid.point)
end

local failed = 0
for name, test in pairs(tests) do
    local ok, err = pcall(test)
    _G.print = realPrint
    print((ok and "ok   " or "FAIL ") .. name .. (ok and "" or ": " .. tostring(err)))
    if not ok then failed = failed + 1 end
end
if failed > 0 then os.exit(1) end
