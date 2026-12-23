-- Wyrmwork: Blizzard's own art around the gamepad crossbar.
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

-- Original test art, 128x64. Shows whether Forever loads our own texture files.
local TEST_ART = "Interface\\AddOns\\Wyrmwork\\Textures\\dragon-test.tga"
local TEST_SECONDS = 15

-- Our own soft-edged shape, tinted black. A little larger than the plate area.
local FADE = "Interface\\AddOns\\Wyrmwork\\Textures\\crossbar-fade.tga"
local FADE_SCALE = 1.2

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
    print("|cffc79c6eWyrmwork|r sizes: " .. table.concat(sizes, ", "))
    if not self.plate then
        print("|cffc79c6eWyrmwork|r gamepad crossbar not found, so the bar art can't show.")
    end
    if not self.ring then
        print("|cffc79c6eWyrmwork|r player portrait not found, so its dragon can't show.")
    end
end

-- Above the menu, at double size, so edges are easy to judge.
function WA:TestCustomArt()
    if not self.test then
        local test = CreateFrame("Frame", nil, UIParent)
        test:SetFrameStrata("TOOLTIP")
        test:SetSize(256, 128)
        test:SetPoint("TOP", UIParent, "TOP", 0, -60)
        test.art = test:CreateTexture(nil, "ARTWORK")
        test.art:SetAllPoints()
        self.test = test
    end
    local loaded = self.test.art:SetTexture(TEST_ART)
    print("|cffc79c6eWyrmwork|r test dragon: " .. (loaded and "file accepted" or "file not accepted"))
    self.test:Show()
    self.testRun = (self.testRun or 0) + 1
    local run = self.testRun
    C_Timer.After(TEST_SECONDS, function()
        if run == self.testRun then self.test:Hide() end
    end)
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
        plate.hasFade = plate.fade:SetTexture(FADE)
        plate.fade:SetVertexColor(0, 0, 0)
        -- The metal art may have a dark middle, so the stone goes on top of it.
        plate.metal = plate:CreateTexture(nil, "BACKGROUND")
        plate.metal:SetAllPoints()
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
end

local function applyPlate(plate, anchor, db)
    plate:SetSize(db.plateWidth, db.plateHeight)
    plate:ClearAllPoints()
    plate:SetPoint("CENTER", anchor, "CENTER", 0, db.plateOffset)
    plate.stone:SetShown(db.stone)
    plate.fade:SetSize(db.plateWidth * FADE_SCALE, db.plateHeight * FADE_SCALE)
    plate.fade:SetAlpha(db.fade / 100)
    plate.fade:SetShown(plate.hasFade and db.fade > 0)
    setArt(plate.bronze, "bronze", db.bronze)
    setArt(plate.metal, "metal", db.metal and not plate.bronze:IsShown())

    local kind = db.wyverns and "wyvern" or "gryphon"
    setArt(plate.left, kind .. "Left", db.gryphons)
    setArt(plate.right, kind .. "Right", db.gryphons)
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
    local key = db.winged and "ringWinged" or "ring"
    local info = C_Texture.GetAtlasInfo(ART[key])
    if not (db.portrait and info) then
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
    if self.plate then applyPlate(self.plate, self.anchor, self.db) end
    if self.ring then applyRing(self.ring, self.portrait, self.db) end
end
