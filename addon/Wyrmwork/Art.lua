-- Wyrmwork: the art around the gamepad crossbar and on the player portrait.
-- Shared by every class. Display only: no secure frames, bindings or combat data.

local _, WA = ...

-- Every piece is an atlas named in Blizzard's Forever UI source.
local ART = {
    gryphonLeft = "ui-hud-actionbar-gryphon-left",
    gryphonRight = "ui-hud-actionbar-gryphon-right",
    wyvernLeft = "ui-hud-actionbar-wyvern-left",
    wyvernRight = "ui-hud-actionbar-wyvern-right",
    metal = "UI-HUD-ActionBar-Frame",
    bronze = "heavybronze-frame-basic",
    ring = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold",
    ringWinged = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged",
}

-- The tiling rock from Forever's character window (Camelot/PaperDollFrame.xml).
local STONE = "Interface\\FrameGeneral\\UI-Background-Rock"

-- Our own original art. The files are grey and white, and the theme colours them.
local FILES = "Interface\\AddOns\\Wyrmwork\\Textures\\"

-- A soft-edged shape, tinted black. A little larger than the plate area.
local FADE = "crossbar-fade-mask"
local FADE_SCALE = 1.2
local HOUSING_U, HOUSING_V = 350 / 512, 320 / 512

-- Steel and accent colours, 0 to 255. Ashen Steel has no accent. The last
-- theme has no colours: it uses Blizzard's own dragons and no ledge.
WA.THEMES = {
    { name = "Iron Wyrm", steel = { 204, 192, 175 }, accent = { 224, 145, 72 } },
    { name = "Frostforged", steel = { 224, 238, 255 }, accent = { 110, 199, 255 } },
    { name = "Obsidian", steel = { 166, 166, 183 }, accent = { 177, 126, 235 } },
    { name = "Ashen Steel", steel = { 246, 246, 246 } },
    { name = "Blizzard" },
}

-- The used part of each dragon file: 308x190 of 512x256 pixels, drawn at 2x.
local DRAGON_U, DRAGON_V = 308 / 512, 190 / 256
-- Less overlap than Blizzard's end caps, so the snout stays clear of the buttons.
local DRAGON_OVERLAP = 22
-- Both files have a small empty edge. This closes the gap between them.
local DRAGON_BASE = 3

-- The ledge file is 512x64 with 38 rows used, drawn at 2x. Its ends keep
-- their shape and the middle stretches.
local LEDGE_HEIGHT, LEDGE_END = 19, 24
local LEDGE_U, LEDGE_V = 48 / 512, 38 / 64
-- Above the plate's bottom edge, which puts it between the buttons and the
-- swing timers.
local LEDGE_RISE = 7
-- How far the ledge reaches past the dragons.
local LEDGE_MARGIN = 6

-- Blizzard's art that ours will sit around. Its size is only known in the game.
local MEASURE = {
    { "player", "UI-HUD-UnitFrame-Player-PortraitOn" },
    { "target", "UI-HUD-UnitFrame-Target-PortraitOn" },
    { "level badge", "UI-HUD-UnitFrame-SmallCircle" },
    { "minimap", "UI-HUD-Minimap-Frame" },
    { "day and night", "UI-HUD-Minimap-Frame-Cycle" },
}

local CHECK = {
    { "gryphons", "gryphonLeft", "gryphonRight" },
    { "wyverns", "wyvernLeft", "wyvernRight" },
    { "metal frame", "metal" },
    { "bronze frame", "bronze" },
    { "portrait dragon", "ring" },
    { "winged portrait dragon", "ringWinged" },
}

-- Blizzard's end cap size (Camelot/MainMenuBarEndCaps.xml).
local CAP_WIDTH, CAP_HEIGHT = 154, 95
-- How far the end caps overlap the plate, so they hug its edge.
local CAP_OVERLAP = 40

local function setArt(texture, key, shown)
    local found = C_Texture.GetAtlasInfo(ART[key]) ~= nil
    if shown and found then texture:SetAtlas(ART[key]) end
    texture:SetShown(shown and found)
end

-- A steel texture with its accent on top, both cut and placed the same way.
local function newPiece(plate, file, layer, left, right, bottom, sublevel)
    local piece = {}
    sublevel = sublevel or 1
    piece.steel = plate:CreateTexture(nil, layer, nil, sublevel)
    piece.accent = plate:CreateTexture(nil, layer, nil, sublevel + 1)
    piece.loaded = true
    for kind, texture in pairs({ steel = piece.steel, accent = piece.accent }) do
        if not texture:SetTexture(FILES .. file .. "-" .. kind .. ".tga") then piece.loaded = false end
        texture:SetTexCoord(left, right, 0, bottom)
        texture:Hide()
    end
    return piece
end

local function showPiece(piece, theme, shown, opacity)
    for kind, texture in pairs({ steel = piece.steel, accent = piece.accent }) do
        local colour = theme[kind]
        texture:SetShown(shown and piece.loaded and colour ~= nil)
        texture:SetAlpha(opacity or 1)
        if colour then texture:SetVertexColor(colour[1] / 255, colour[2] / 255, colour[3] / 255) end
    end
end

local function placePiece(piece, width, height, ...)
    for _, texture in ipairs({ piece.steel, piece.accent }) do
        texture:SetSize(width, height)
        texture:ClearAllPoints()
        texture:SetPoint(...)
    end
end

-- Original full-colour Iron Wyrm artwork. Other presets retain their existing art.
function WA:NewOriginal(parent, file, layer, left, right, bottom, sublevel)
    local texture = parent:CreateTexture(nil, layer, nil, sublevel)
    -- RGB grading is baked into the texture; the game receives exactly that colour.
    local asset = { texture = texture, loaded = texture:SetTexture(FILES .. file .. ".tga") }
    texture:SetVertexColor(1, 1, 1)
    texture:SetTexCoord(left, right, 0, bottom)
    texture:Hide()
    return asset
end

function WA:ShowOriginal(asset, shown, opacity)
    if not asset then return false end
    local active = not not (shown and asset.loaded and self:GetTheme() == self.THEMES[1])
    asset.texture:SetShown(active)
    asset.texture:SetAlpha(opacity or 1)
    return active
end

function WA:PlaceOriginal(asset, width, height, ...)
    asset.texture:SetSize(width, height)
    asset.texture:ClearAllPoints()
    asset.texture:SetPoint(...)
end

-- Shared implementation for our display-only two-layer textures.
function WA:GetTheme()
    return WA.THEMES[math.floor(self.db.theme + 0.5)] or WA.THEMES[1]
end

function WA:NewTintedPiece(parent, file, layer, left, right, bottom, sublevel)
    return newPiece(parent, file, layer, left, right, bottom, sublevel)
end

function WA:PlaceTintedPiece(piece, width, height, ...)
    placePiece(piece, width, height, ...)
end

function WA:ShowTintedPiece(piece, enabled, opacity)
    local theme = self:GetTheme()
    showPiece(piece, theme, enabled and theme.steel ~= nil, opacity)
end

function WA:Report()
    local found, missing = {}, {}
    for _, piece in ipairs(CHECK) do
        local ok = true
        for i = 2, #piece do
            if not C_Texture.GetAtlasInfo(ART[piece[i]]) then ok = false end
        end
        table.insert(ok and found or missing, piece[1])
    end
    if self.plate then
        table.insert(self.plate.hasStone and found or missing, "stone")
        table.insert(self.plate.hasFade and found or missing, "crossbar fade")
        table.insert(self.plate.hasDragons and found or missing, "Wyrmwork dragons")
        table.insert(self.plate.hasLedge and found or missing, "steel ledge")
        table.insert(self.plate.hasHousing and found or missing, "forge housing")
    end
    print("|cffc79c6eWyrmwork|r found: " .. (#found > 0 and table.concat(found, ", ") or "none"))
    print("|cffc79c6eWyrmwork|r missing: " .. (#missing > 0 and table.concat(missing, ", ") or "none"))
    local version, build = GetBuildInfo()
    local width, height = GetPhysicalScreenSize()
    print(("|cffc79c6eWyrmwork|r game %s (%s), screen %dx%d, UI scale %.2f"):format(
        version, build, width, height, UIParent:GetEffectiveScale()))
    local sizes = {}
    for _, art in ipairs(MEASURE) do
        local info = C_Texture.GetAtlasInfo(art[2])
        table.insert(sizes, art[1] .. " " .. (info and ("%dx%d"):format(info.width, info.height) or "missing"))
    end
    print("|cffc79c6eWyrmwork|r atlas: " .. table.concat(sizes, ", ", 1, 3))
    print("|cffc79c6eWyrmwork|r atlas: " .. table.concat(sizes, ", ", 4, 5))
    if not self.plate then
        print("|cffc79c6eWyrmwork|r gamepad crossbar not found, so the bar art can't show.")
    end
    if not self.ring then
        print("|cffc79c6eWyrmwork|r player portrait not found, so its dragon can't show.")
    end
    if self.plate then
        local plate = self.plate
        local function state(texture) return texture:IsShown() and "on" or "off" end
        print(("|cffc79c6eWyrmwork|r crossbar: dragons %s, ledge %s, fade %s"):format(
            state(plate.dragonLeft.steel), state(plate.ledgeMiddle.steel), state(plate.fade)))
        print("|cffc79c6eWyrmwork|r housing: " .. state(plate.housingLeft.steel))
        print("|cffc79c6eWyrmwork|r iron foundation: " .. state(plate.ironFoundation.texture))
        print(("|cffc79c6eWyrmwork|r legacy: caps %s, stone %s, metal %s, bronze %s"):format(
            state(plate.left), state(plate.stone), state(plate.metal), state(plate.bronze)))
    end
    self:ReportHUD()
    self:ReportExtras()
end

function WA:Create()
    -- A child of the crossbar, so it shows, hides, moves and scales with it.
    local bar = _G.GamepadMainActionBarFrame
    if bar then
        local plate = CreateFrame("Frame", nil, bar)
        plate:SetFrameStrata("LOW")
        self.anchor = bar.PageUnit or bar
        plate.fade = plate:CreateTexture(nil, "BACKGROUND", nil, -1)
        plate.fade:SetPoint("CENTER")
        plate.hasFade = plate.fade:SetTexture(FILES .. FADE .. ".tga")
        plate.fade:SetVertexColor(0, 0, 0)
        -- The metal art may have a dark middle, so the stone goes on top of it.
        plate.metal = plate:CreateTexture(nil, "BACKGROUND")
        plate.metal:SetAllPoints()
        plate.housingLeft = newPiece(plate, "crossbar-housing", "BORDER", 0, HOUSING_U, HOUSING_V, 1)
        plate.housingRight = newPiece(plate, "crossbar-housing", "BORDER", HOUSING_U, 0, HOUSING_V, 1)
        plate.hasHousing = plate.housingLeft.loaded and plate.housingRight.loaded
        plate.bronze = plate:CreateTexture(nil, "ARTWORK")
        plate.bronze:SetAllPoints()
        plate.stone = plate:CreateTexture(nil, "BORDER")
        plate.stone:SetPoint("TOPLEFT", 6, -6)
        plate.stone:SetPoint("BOTTOMRIGHT", -6, 6)
        plate.hasStone = plate.stone:SetTexture(STONE, "REPEAT", "REPEAT")
        plate.stone:SetHorizTile(true)
        plate.stone:SetVertTile(true)
        plate.left = plate:CreateTexture(nil, "OVERLAY")
        plate.right = plate:CreateTexture(nil, "OVERLAY")
        plate.dragonLeft = newPiece(plate, "dragon-left", "OVERLAY", 0, DRAGON_U, DRAGON_V)
        plate.dragonRight = newPiece(plate, "dragon-right", "OVERLAY", 0, DRAGON_U, DRAGON_V)
        plate.hasDragons = plate.dragonLeft.loaded and plate.dragonRight.loaded
        plate.ledgeLeft = newPiece(plate, "crossbar-ledge", "ARTWORK", 0, LEDGE_U, LEDGE_V)
        plate.ledgeMiddle = newPiece(plate, "crossbar-ledge", "ARTWORK", LEDGE_U, 1 - LEDGE_U, LEDGE_V)
        plate.ledgeRight = newPiece(plate, "crossbar-ledge", "ARTWORK", 1 - LEDGE_U, 1, LEDGE_V)
        plate.hasLedge = plate.ledgeLeft.loaded and plate.ledgeMiddle.loaded and plate.ledgeRight.loaded
        plate.forgedLeft = self:NewOriginal(plate, "forged-dragon", "OVERLAY", 0, 308 / 512, 152 / 256, 1)
        plate.forgedRight = self:NewOriginal(plate, "forged-dragon", "OVERLAY", 308 / 512, 0, 152 / 256, 1)
        plate.forgedCradle = self:NewOriginal(plate, "forged-cradle", "ARTWORK", 0, 1, 102 / 128, 1)
        plate.embrace = self:NewOriginal(plate, "forged-embrace", "ARTWORK", 0, 1, 1, 2)
        plate.rail = self:NewOriginal(plate, "forged-light", "ARTWORK", 0, 1, 1, 2)
        plate.ironFoundation = plate.rail
        self.plate = plate
    end

    local container = _G.PlayerFrame and _G.PlayerFrame.PlayerFrameContainer
    if container and container.PlayerPortrait then
        local holder = CreateFrame("Frame", nil, container)
        holder:SetAllPoints()
        holder:SetFrameLevel(container:GetFrameLevel() + 1)
        self.ring = holder:CreateTexture(nil, "OVERLAY")
        self.portrait = container.PlayerPortrait
    end
    self:CreateHUD()
    self:CreateExtras()
end

-- Our dragons on a steel ledge. The ledge reaches under both dragons.
local function applyWyrmwork(plate, theme, db, dragons)
    local ledge = db.ledge and theme.steel ~= nil and plate.hasLedge
    local scale = db.gryphonSize / 100
    local width, height = CAP_WIDTH * scale, CAP_HEIGHT * scale
    local x = DRAGON_OVERLAP * scale - db.gryphonGap
    local y = LEDGE_RISE - DRAGON_BASE + db.gryphonHeight
    showPiece(plate.dragonLeft, theme, dragons)
    showPiece(plate.dragonRight, theme, dragons)
    placePiece(plate.dragonLeft, width, height, "BOTTOMRIGHT", plate, "BOTTOMLEFT", x, y)
    placePiece(plate.dragonRight, width, height, "BOTTOMLEFT", plate, "BOTTOMRIGHT", -x, y)

    local length = db.plateWidth
    if dragons then length = math.max(length, length + 2 * (width - x + LEDGE_MARGIN)) end
    local middle = length - 2 * LEDGE_END
    showPiece(plate.ledgeLeft, theme, ledge)
    showPiece(plate.ledgeMiddle, theme, ledge)
    showPiece(plate.ledgeRight, theme, ledge)
    placePiece(plate.ledgeMiddle, middle, LEDGE_HEIGHT, "TOP", plate, "BOTTOM", 0, LEDGE_RISE)
    placePiece(plate.ledgeLeft, LEDGE_END, LEDGE_HEIGHT, "TOPRIGHT", plate, "BOTTOM", -middle / 2, LEDGE_RISE)
    placePiece(plate.ledgeRight, LEDGE_END, LEDGE_HEIGHT, "TOPLEFT", plate, "BOTTOM", middle / 2, LEDGE_RISE)
end

function WA:ApplyPlate()
    if InCombatLockdown() or not self.plate then return end
    local plate, anchor, db = self.plate, self.anchor, self.db
    plate:SetSize(db.plateWidth, db.plateHeight)
    plate:ClearAllPoints()
    plate:SetPoint("CENTER", anchor, "CENTER", 0, db.plateOffset)
    local theme = WA:GetTheme()
    local blizzard = theme.steel == nil
    local page = anchor
    local compact
    if page and page.ShouldUseCompactLayout then compact = page:ShouldUseCompactLayout() end
    plate.compact = not issecretvalue(compact) and compact == true
    local wrap = plate.compact and page.BottomCenteredAnchor
        and plate.embrace.loaded
    plate.ironFoundation = wrap and plate.embrace or plate.rail
    local iron = theme == WA.THEMES[1] and plate.ironFoundation.loaded and db.gryphons and db.ledge
    local pieces = theme == WA.THEMES[1] and plate.forgedLeft.loaded and plate.forgedRight.loaded
        and plate.forgedCradle.loaded
    local forged = iron or pieces
    local housing = not forged and not blizzard and db.housing and plate.hasHousing
    showPiece(plate.housingLeft, theme, housing)
    showPiece(plate.housingRight, theme, housing)
    placePiece(plate.housingLeft, db.plateWidth / 2, db.plateHeight, "RIGHT", plate, "CENTER")
    placePiece(plate.housingRight, db.plateWidth / 2, db.plateHeight, "LEFT", plate, "CENTER")
    -- Preserve the old options, but never let their solid borders cover a custom theme.
    plate.stone:SetShown(blizzard and db.stone and not not plate.hasStone)
    plate.fade:SetSize(db.plateWidth * FADE_SCALE, db.plateHeight * FADE_SCALE)
    plate.fade:SetAlpha(db.fade / 100)
    plate.fade:SetShown(not forged and plate.hasFade and db.fade > 0)
    setArt(plate.bronze, "bronze", blizzard and db.bronze)
    setArt(plate.metal, "metal", blizzard and db.metal and not plate.bronze:IsShown())
    local ours = theme.steel ~= nil and (plate.hasDragons or forged)
    applyWyrmwork(plate, theme, db, db.gryphons and ours and not forged)
    if forged then
        for _, piece in ipairs({plate.ledgeLeft, plate.ledgeMiddle, plate.ledgeRight}) do
            showPiece(piece, theme, false)
        end
    end
    local width = CAP_WIDTH * db.gryphonSize / 100 * 0.86
    local height = width * 152 / 308
    local inset = DRAGON_OVERLAP * db.gryphonSize / 100 - db.gryphonGap
    local rise = -5 + db.gryphonHeight
    WA:PlaceOriginal(plate.forgedLeft, width, height, "BOTTOMRIGHT", plate, "BOTTOMLEFT", inset, rise)
    WA:PlaceOriginal(plate.forgedRight, width, height, "BOTTOMLEFT", plate, "BOTTOMRIGHT", -inset, rise)
    local length = db.plateWidth + (db.gryphons and 2 * (width - inset + LEDGE_MARGIN) or 0)
    WA:PlaceOriginal(plate.forgedCradle, length, length * 102 / 1024, "BOTTOM", plate, "BOTTOM", 0, -12)
    WA:ShowOriginal(plate.rail, false)
    WA:ShowOriginal(plate.embrace, false)
    if wrap then
        WA:PlaceOriginal(plate.embrace, 512, 128, "CENTER", page.BottomCenteredAnchor, "CENTER",
            0, -30 + db.gryphonHeight)
    else
        WA:PlaceOriginal(plate.rail, 512, 128, "BOTTOM", plate, "BOTTOM", 0, -39 + db.gryphonHeight)
    end
    WA:ShowOriginal(plate.ironFoundation, iron)
    WA:ShowOriginal(plate.forgedLeft, not iron and pieces and db.gryphons)
    WA:ShowOriginal(plate.forgedRight, not iron and pieces and db.gryphons)
    WA:ShowOriginal(plate.forgedCradle, not iron and pieces and db.ledge)

    -- Blizzard's end caps, also the fallback if our files don't load.
    local kind = db.wyverns and "wyvern" or "gryphon"
    setArt(plate.left, kind .. "Left", db.gryphons and not ours)
    setArt(plate.right, kind .. "Right", db.gryphons and not ours)
    local scale = db.gryphonSize / 100
    local x = CAP_OVERLAP * scale - db.gryphonGap
    for _, cap in ipairs({ plate.left, plate.right }) do
        cap:SetSize(CAP_WIDTH * scale, CAP_HEIGHT * scale)
        cap:ClearAllPoints()
    end
    plate.left:SetPoint("BOTTOMRIGHT", plate, "BOTTOMLEFT", x, db.gryphonHeight)
    plate.right:SetPoint("BOTTOMLEFT", plate, "BOTTOMRIGHT", -x, db.gryphonHeight)
end

-- Blizzard draws this ring on the target's portrait, on the right of its
-- frame. Yours is on the left, so the art is mirrored. Offsets are the
-- target frame's own, measured from the portrait's centre.
local function applyRing(ring, portrait, db)
    local theme = WA:GetTheme()
    local key = db.winged and "ringWinged" or "ring"
    local info = C_Texture.GetAtlasInfo(ART[key])
    if not (theme.steel == nil and db.portrait and info) then
        ring:Hide()
        return
    end
    ring:SetAtlas(ART[key], true)
    ring:SetTexCoord(info.rightTexCoord, info.leftTexCoord, info.topTexCoord, info.bottomTexCoord)
    ring:ClearAllPoints()
    if db.winged then
        ring:SetPoint("TOPLEFT", portrait, "CENTER", -66, 44)
    else
        ring:SetPoint("TOPLEFT", portrait, "CENTER", -55, 49)
    end
    ring:Show()
end

function WA:Apply()
    -- These display-only textures are attached to native UI; defer changes in combat.
    if InCombatLockdown() then
        self.pendingArt = true
        return
    end
    self.pendingArt = nil
    self:ApplyPlate()
    if self.ring then applyRing(self.ring, self.portrait, self.db) end
    self:ApplyHUD()
    self:ApplyExtras()
end
