-- Original decorative trim. Native unit frames and the minimap stay intact.
-- Forever source: Blizzard_UnitFrame/Mainline/PlayerFrame.xml and TargetFrame.xml,
-- Camelot/PlayerFrame.lua and TargetFrame.lua; Blizzard_Minimap/Mainline/Minimap.xml and Camelot/Minimap.lua.
local _, WA = ...

local UNIT_W, UNIT_H = 232, 100
local MAP_DIAMETER, MAP_TEXTURE = 198, 256

local function sizeOf(frame)
    if not frame or InCombatLockdown() then return end
    local w, h = frame:GetWidth(), frame:GetHeight()
    if issecretvalue(w) or issecretvalue(h) then return end
    if type(w) == "number" and type(h) == "number" then return w, h end
end

local function fits(frame, width, height)
    local w, h = sizeOf(frame)
    return w ~= nil and math.abs(w - width) < 0.5 and math.abs(h - height) < 0.5
end

local function unitTrim(container, mirrored)
    if not container then return end
    -- The native frame art is BACKGROUND sublevel 2. Native flashes and
    -- rare/boss ornaments are on higher layers; the content is a separate frame.
    local u = 464 / 512
    local left, right = 0, u
    if mirrored then left, right = u, 0 end
    local piece = WA:NewTintedPiece(container, "unit-trim", "BACKGROUND", left, right, 200 / 256, 3)
    WA:PlaceTintedPiece(piece, UNIT_W, UNIT_H, "CENTER", container, "CENTER")
    local original = WA:NewOriginal(container, "forged-unit", "BACKGROUND", left, right, 200 / 256, 3)
    WA:PlaceOriginal(original, UNIT_W, UNIT_H, "CENTER", container, "CENTER")
    -- A larger dark steel silhouette surrounds the exact native content windows.
    local iron = WA:NewOriginal(container, "forged-iron-unit", "BACKGROUND", mirrored and 1 or 0,
        mirrored and 0 or 1, 1, 3)
    WA:PlaceOriginal(iron, 256, 128, "CENTER", container, "CENTER")
    return piece, original, iron
end

-- Stay below the portrait, combat flash, classification art and resting indicator.
local function crest(container, portrait, mirrored)
    if not portrait then return end
    local asset = WA:NewOriginal(container, "forged-crest", "BACKGROUND",
        mirrored and 1 or 0, mirrored and 0 or 1, 1, 0)
    WA:PlaceOriginal(asset, 64, 64, "CENTER", portrait, "CENTER", mirrored and 23 or -23, 41)
    return asset
end

function WA:CreateHUD()
    -- Never write fields into Blizzard's frames. Keep our own texture references.
    local hud = {}
    self.hud = hud
    hud.player = _G.PlayerFrame and _G.PlayerFrame.PlayerFrameContainer
    hud.target = _G.TargetFrame and _G.TargetFrame.TargetFrameContainer
    hud.playerPiece, hud.playerOriginal, hud.playerIron = unitTrim(hud.player, false)
    hud.targetPiece, hud.targetOriginal, hud.targetIron = unitTrim(hud.target, true)

    hud.playerCrest = crest(hud.player, hud.player and hud.player.PlayerPortrait, false)
    hud.targetCrest = crest(hud.target, hud.target and hud.target.Portrait, true)

    hud.map = _G.Minimap
    local backdrop = _G.MinimapBackdrop
    if hud.map and backdrop then
        -- Native compass texture is OVERLAY sublevel 2; buttons are child frames.
        -- The original rim's transparent centre excludes every map pixel.
        hud.mapPiece = self:NewTintedPiece(backdrop, "minimap-trim", "OVERLAY", 0, 1, 1, 3)
        self:PlaceTintedPiece(hud.mapPiece, MAP_TEXTURE, MAP_TEXTURE, "CENTER", hud.map, "CENTER")
        hud.mapOriginal = self:NewOriginal(backdrop, "forged-map", "OVERLAY", 0, 1, 1, 3)
        self:PlaceOriginal(hud.mapOriginal, MAP_TEXTURE, MAP_TEXTURE, "CENTER", hud.map, "CENTER")
        hud.mapIron = self:NewOriginal(backdrop, "forged-iron-map", "OVERLAY", 0, 1, 1, 3)
        self:PlaceOriginal(hud.mapIron, MAP_TEXTURE, MAP_TEXTURE, "CENTER", hud.map, "CENTER")
    end
    -- The Forever minimap uses this registry to rebuild its fixed/rotating compass.
    local registry = _G.CVarCallbackRegistry
    if registry then
        registry:RegisterCallback("rotateMinimap", function() WA:Apply() end)
    end
end

local function fixedMap()
    local registry = _G.CVarCallbackRegistry
    if not registry then return false end
    local rotating = registry:GetCVarValueBool("rotateMinimap")
    return not issecretvalue(rotating) and rotating == false
end

local function apply(piece, original, iron, enabled, opacity, frame, width, height)
    if not piece then return end
    -- Fail closed on an unfamiliar native frame layout; no stretching over controls.
    local light = WA:GetTheme() == WA.THEMES[1] and WA.plate and WA.plate.ironFoundation.loaded
    local valid = not light and enabled and opacity > 0 and fits(frame, width, height)
    local applied = WA:ShowOriginal(iron, valid, opacity / 100)
    local fallback = WA:ShowOriginal(original, valid and not applied, opacity / 100)
    WA:ShowTintedPiece(piece, valid and not applied and not fallback, opacity / 100)
end

function WA:ApplyHUD()
    local hud, db = self.hud, self.db
    if not hud then return end
    local light = self:GetTheme() == self.THEMES[1] and self.plate and self.plate.ironFoundation.loaded
    local opacity = db.unitTrimOpacity / 100
    local function show(asset, frame, portrait, diameter, enabled)
        if not asset then return end
        local valid = light and enabled and opacity > 0 and fits(frame, UNIT_W, UNIT_H)
            and fits(portrait, diameter, diameter)
        self:ShowOriginal(asset, valid, opacity)
    end
    show(hud.playerCrest, hud.player, hud.player and hud.player.PlayerPortrait, 60, db.playerTrim)
    show(hud.targetCrest, hud.target, hud.target and hud.target.Portrait, 58, db.targetTrim)
    apply(hud.playerPiece, hud.playerOriginal, hud.playerIron, db.playerTrim, db.unitTrimOpacity,
        hud.player, UNIT_W, UNIT_H)
    apply(hud.targetPiece, hud.targetOriginal, hud.targetIron, db.targetTrim, db.unitTrimOpacity,
        hud.target, UNIT_W, UNIT_H)
    apply(hud.mapPiece, hud.mapOriginal, hud.mapIron, db.minimapTrim and fixedMap(), db.minimapTrimOpacity,
        hud.map, MAP_DIAMETER, MAP_DIAMETER)
end

local function report(label, frame, piece, original, iron, detail)
    local w, h = sizeOf(frame)
    local size = w and ("%gx%g"):format(w, h) or "size unavailable"
    local status = not piece and "not found"
        or (detail and detail.texture:IsShown()) and "crest enabled"
        or not (piece.loaded or (original and original.loaded) or (iron and iron.loaded)) and "texture missing"
        or (piece.steel:IsShown() or (original and original.texture:IsShown()) or (iron and iron.texture:IsShown()))
            and "enabled" or "hidden"
    print(("|cffc79c6eWyrmwork|r %s: %s (%s)"):format(label, size, status))
end

function WA:ReportHUD()
    local hud = self.hud or {}
    print("|cffc79c6eWyrmwork|r theme: " .. self:GetTheme().name)
    report("player trim", hud.player, hud.playerPiece, hud.playerOriginal, hud.playerIron, hud.playerCrest)
    report("target trim", hud.target, hud.targetPiece, hud.targetOriginal, hud.targetIron, hud.targetCrest)
    report("minimap trim", hud.map, hud.mapPiece, hud.mapOriginal, hud.mapIron)
end
