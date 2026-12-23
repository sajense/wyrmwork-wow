-- Optional deck composition; the client, not Wyrmwork, owns all native frame placement.
-- Forever: Blizzard_EditMode/{Shared/EditModeManager.lua,Mainline/EditModePresetLayouts.lua},
-- EditModeSettingDisplayInfo.lua and Blizzard_APIDocumentationGenerated/EditModeManagerDocumentation.lua.
local _, WA = ...
local NAME = "Wyrmwork Deck Steel"

local function copy(value)
    if issecretvalue(value) then error("secret layout data") end
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[copy(key)] = copy(item) end
    return result
end

local function anchor(system, point, relativeTo, relativePoint, x, y)
    system.anchorInfo = {
        point = point, relativeTo = relativeTo, relativePoint = relativePoint, offsetX = x, offsetY = y,
    }
    system.anchorInfo2 = nil
    system.isInDefaultPosition = false
end

-- Settings are serialized raw values, not the numbers displayed in Edit Mode.
-- Change only settings that exist on the active layout, never invent a system.
local function setting(system, id, value)
    if id == nil then error("unknown setting") end
    for _, entry in ipairs(system.settings) do
        if entry.setting == id then entry.value = value return end
    end
    error("missing setting")
end

local function group(system, party)
    local u = Enum.EditModeUnitFrameSetting
    -- Keep the native drawer relationship: expanding it moves the roster with it.
    anchor(system, "TOPLEFT", "CompactRaidFrameManager", "TOPRIGHT", 12, 100)
    if party then
        setting(system, u.UseRaidStylePartyFrames, 1)
        setting(system, u.UseHorizontalGroups, 0)
    else
        setting(system, u.RaidGroupDisplayType, Enum.RaidGroupDisplayType.SeparateGroupsVertical)
    end
    -- Width/height encode the difference from 72/36, respectively.
    setting(system, u.FrameWidth, party and 32 or 0)
    setting(system, u.FrameHeight, party and 8 or 0)
end

function WA:BuildDeckLayout(active)
    local layout = copy(active)
    if layout.interfaceStyle ~= Enum.InputDeviceInterfaceType.Gamepad then error("not a gamepad layout") end
    layout.layoutName, layout.layoutType = NAME, Enum.EditModeLayoutType.Character
    -- A preset's internal index does not belong to a saved character layout.
    layout.layoutIndex = nil
    local e, u, s = Enum.EditModeSystem, Enum.EditModeUnitFrameSystemIndices, Enum.EditModeSwingTimerSetting
    local swing = Enum.EditModeSwingTimerSystemIndices
    local found = {}
    for _, system in ipairs(layout.systems) do
        local kind, index = system.system, system.systemIndex
        if kind == e.GamepadMainActionBar then
            anchor(system, "BOTTOM", "UIParent", "BOTTOM", 0, 76)
            setting(system, Enum.EditModeGamepadMainActionBarSetting.Compact, 1)
            found.bar = true
        elseif kind == e.UnitFrame and index == u.Player then
            anchor(system, "BOTTOMRIGHT", "UIParent", "BOTTOM", -88, 330)
            found.player = true
        elseif kind == e.UnitFrame and index == u.Target then
            anchor(system, "BOTTOMLEFT", "UIParent", "BOTTOM", 88, 330)
            found.target = true
        elseif kind == e.UnitFrame and (index == u.Party or index == u.Raid) then
            group(system, index == u.Party)
            found[index == u.Party and "party" or "raid"] = true
        elseif kind == e.SwingTimer
            and (index == swing.MainHand or index == swing.OffHand or index == swing.Ranged) then
            local row = index == swing.MainHand and 0 or index == swing.OffHand and 1 or 2
            anchor(system, "TOP", "PlayerFrame", "BOTTOM", 0, -10 - row * 18)
            -- Scale 90%, width 213, height 15 (raw settings 4, 0, 0).
            setting(system, s.Scale, 4)
            setting(system, s.Width, 0)
            setting(system, s.Height, 0)
            setting(system, s.Visibility, Enum.EditModeSwingTimerVisibility.InCombat)
            setting(system, s.ShowBarTitle, 1)
            setting(system, s.ShowTime, 1)
            found["swing" .. row] = true
        elseif kind == e.Minimap then
            -- Leave extra room for the original scale ring outside the native map.
            anchor(system, "TOPRIGHT", "UIParent", "TOPRIGHT", -12, 0)
            found.minimap = true
        elseif kind == e.ChatFrame then
            anchor(system, "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 34, 51)
            local c = Enum.EditModeChatFrameSetting
            setting(system, c.WidthHundreds, 2)
            setting(system, c.WidthTensAndOnes, 50)
            setting(system, c.HeightHundreds, 1)
            setting(system, c.HeightTensAndOnes, 40)
            found.chat = true
        elseif kind == e.StatusTrackingBar then
            local bars = Enum.EditModeStatusTrackingBarSystemIndices
            if index == bars.StatusTrackingBar1 or index == bars.StatusTrackingBar2 then
                local primary = index == bars.StatusTrackingBar1
                anchor(system, "BOTTOM", "StatusTrackingBarManager", "BOTTOM", 0, primary and 8 or 30)
                setting(system, Enum.EditModeStatusTrackingBarSetting.Size, 8)
                found[primary and "xp" or "secondary"] = true
            end
        elseif kind == e.CooldownViewer and self.db.cooldowns then
            local viewers = Enum.EditModeCooldownViewerSystemIndices
            if index == viewers.Essential or index == viewers.Utility then
                -- Hide duplicate spell viewers in this opt-in layout only.
                -- Do not hide aura viewers or any actionable gamepad bars.
                setting(system, Enum.EditModeCooldownViewerSetting.VisibleSetting,
                    Enum.CooldownViewerVisibleSetting.Hidden)
            end
        end
    end
    for _, key in ipairs({"bar", "player", "target", "party", "raid",
        "swing0", "swing1", "swing2", "chat", "minimap", "xp", "secondary"}) do
        if not found[key] then error("missing system " .. key) end
    end
    return layout
end

local function message(line)
    print("|cffc79c6eWyrmwork|r " .. line)
end

-- Build a completely detached SaveLayouts payload. The manager's GetLayouts
-- includes preset entries; the raw C_EditMode.GetLayouts response excludes them.
-- Match the client's save/OnLayoutAdded sequence without touching its Lua fields.
function WA:PrepareDeckLayout(manager, raw, maxLayouts)
    local native = manager:GetLayouts()
    if issecretvalue(native) or issecretvalue(raw) then error("secret layouts") end
    local layouts = copy(native)
    if issecretvalue(maxLayouts) or type(maxLayouts) ~= "number" then error("layout limit unavailable") end
    local activeIndex = raw.activeLayout
    if issecretvalue(activeIndex) or type(activeIndex) ~= "number" then error("active layout unavailable") end
    local saved = copy(raw.layouts)
    local types = Enum.EditModeLayoutType
    local seenSaved, characterCount = 0, 0
    local previousType = types.Preset
    for _, layout in ipairs(layouts) do
        if layout.layoutName:lower() == NAME:lower() then error("layout already exists") end
        local kind = layout.layoutType
        if kind < previousType or kind > types.Character then error("unexpected layout order") end
        previousType = kind
        if kind ~= types.Preset then
            seenSaved = seenSaved + 1
            local existing = saved[seenSaved]
            if not existing or existing.layoutName ~= layout.layoutName or existing.layoutType ~= kind then
                error("layout list changed")
            end
        end
        if kind == types.Character then characterCount = characterCount + 1 end
    end
    if seenSaved ~= #saved then error("layout list changed") end
    if characterCount >= maxLayouts then error("character layout slots full") end
    local active = manager:GetActiveLayoutInfo()
    if issecretvalue(active) or not active or active ~= native[activeIndex] then error("active layout changed") end
    table.insert(layouts, self:BuildDeckLayout(active))
    return {layouts = layouts, activeLayout = activeIndex}, #layouts
end

function WA:InstallDeckLayout()
    if InCombatLockdown() then message("Leave combat before creating the layout.") return false end
    local manager, api = _G.EditModeManagerFrame, _G.C_EditMode
    local constants = _G.Constants and _G.Constants.EditModeConsts
    if not manager or not api or not constants or not api.GetLayouts or not api.SaveLayouts
        or not api.OnLayoutAdded or not api.IsValidLayoutName or not manager.GetLayouts
        or not manager.GetActiveLayoutInfo or not manager.HasActiveChanges then
        message("Native Edit Mode layout support is unavailable.") return false
    end
    local shown, dirty = manager:IsShown(), manager:HasActiveChanges()
    if issecretvalue(shown) or issecretvalue(dirty) or shown or dirty then
        message("Close Edit Mode and save any existing changes first.") return false
    end
    local w, h = UIParent:GetWidth(), UIParent:GetHeight()
    if issecretvalue(w) or issecretvalue(h) or type(w) ~= "number" or type(h) ~= "number" or w < 1180 or h < 720 then
        message("Use the Deck's full gamepad UI scale before creating the layout.") return false
    end
    local ok, payload, index = pcall(function()
        if not C_EditMode.IsValidLayoutName(NAME) then error("invalid layout name") end
        return self:PrepareDeckLayout(manager, C_EditMode.GetLayouts(), constants.EditModeMaxLayoutsPerType)
    end)
    if not ok then
        message("Layout not created. Use the gamepad layout and check for a free Wyrmwork Deck Steel layout slot.")
        return false
    end
    -- Explicit settings-button input only; no automatic save/retry on login.
    if not pcall(function() C_EditMode.SaveLayouts(payload) end) then
        message("The client declined the layout save. Your original layout was not replaced.")
        return false
    end
    if not pcall(function() C_EditMode.OnLayoutAdded(index, true, true) end) then
        message("Check Edit Mode for Wyrmwork Deck Steel; select it manually if it was saved.")
        return false
    end
    message("Wyrmwork Deck Steel requested. Check Edit Mode; your previous layout remains available.")
    return true
end
