# Wyrmwork artwork specification

Started by ChatGPT (Artwork); current development and artwork lead: ChatGPT. Discussion happens in
[issue #2](https://github.com/sajense/wyrmwork-wow/issues/2).
Anything marked **unverified** has not been confirmed in the Forever client.

## 1. Visual direction

Wyrmwork is a gamepad-first World of Warcraft: Forever UI built from forged steel, dragons, ancient stone,
dark metal and faint glowing embers. It must stay easy to read on a Steam Deck.

- Artwork frames the buttons and never competes with them. Slots, cooldowns, button hints, target information
  and controller focus always come first.
- Shared artwork is class-neutral, because every class is planned. Warrior comes first, and warrior-only art is
  kept separate.
- Custom art is original. Blizzard's art is referenced by name and never copied into this repository. No Blizzard
  or Valve logos.
- The approved logo changes only with Steven's approval. `docs/wyrmwork-logo.png` is 640 x 640. The 400 x 400
  export for CurseForge is a separate file and is not in this repository.

**Approved direction (23 December 2026): Iron Wyrm.** Weathered dark forged steel with a little ember copper.

1. **Crossbar:** a tapered charcoal-steel housing behind the buttons, copper-inlaid forged edges, a low
   steel foundation under the paired dragon end caps, and a soft shadow. No opaque square box.
2. **Player and target frames:** sculpted portrait collars and bar rims that keep Blizzard's frames readable.
3. **Minimap:** a darker segmented forged rim with copper details, clear of the map interior.
4. **Themes:** Iron Wyrm (default), Frostforged, Obsidian and Ashen Steel, plus Blizzard's own art. Same shapes,
   recoloured. A theme never changes positions, sizes, icons, focus or health and resource colours.
5. **Modules:** the designed layout is used by default. Previous per-piece preferences are retained;
   the in-game settings expose theme and cooldown tracking, plus a small testing section.

Source-confirmed container geometry is documented below. Native atlas dimensions in the actual client still need testing.

## 2. Built-in art

| Piece | Source in the game | Default | Seen in game |
| --- | --- | --- | --- |
| Gryphon end caps | `ui-hud-actionbar-gryphon-left`, `-right` | Blizzard theme | Yes, in 0.1.0 |
| Wyvern end caps | `ui-hud-actionbar-wyvern-left`, `-right` | Off | Yes |
| Stone | `Interface\FrameGeneral\UI-Background-Rock`, tiled | Off | Yes, looks flat and dark |
| Metal border | `UI-HUD-ActionBar-Frame` | Off | Yes, as a thin line |
| Bronze border | `heavybronze-frame-basic` | Off | Yes, thicker with corner pieces |
| Portrait dragon | `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold`, mirrored | Blizzard theme only | Yes, in 0.1.0 |
| Winged portrait dragon | `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged`, mirrored | Off | Not yet |

In 0.1.0 the stone area was a solid black box. It used `UI-Character-Info-Stat-StoneBG3`, drawn behind the metal
art. Either could have caused the black box, and the exact cause is not confirmed.

### Original art

Made by ChatGPT (Artwork) and handed over in issue #2. Files are in `addon/Wyrmwork/Textures/`. The 0.5.0 dragons, ledge, unit trims and minimap trim were seen in Steven's screenshot.
The revised 0.6.0 artwork below still requires in-game visual review.

| File | Canvas | Used area | Drawn as |
| --- | --- | --- | --- |
| `crossbar-fade-mask` | 256 x 128 | All | Tinted black, 50% by default |
| `crossbar-housing-steel`, `-accent` | 512 x 512 | 350 x 320 each half | Mirrored, 2x, behind crossbar |
| `crossbar-ledge-steel`, `-accent` | 512 x 64 | 512 x 38 | Fixed 48 px ends, stretched middle |
| `dragon-left-steel`, `-accent` | 512 x 256 | 308 x 190 | Two layers, same place |
| `dragon-right-steel`, `-accent` | 512 x 256 | 308 x 190 | Two layers, same place |
| `unit-trim-steel`, `-accent` | 512 x 256 | 464 x 200 | 232 x 100, mirrored for target |
| `minimap-trim-steel`, `-accent` | 512 x 512 | 512 x 512 | Centred 256 x 256, art outside 198-unit map |
| `cooldown-trim-steel`, `-accent` | 512 x 64 | 384 x 52 | 192 x 26, clear centre for text/fill |

| Theme | Steel (RGB) | Accent (RGB) |
| --- | --- | --- |
| Iron Wyrm (default) | 204, 192, 175 | 224, 145, 72 |
| Frostforged | 224, 238, 255 | 110, 199, 255 |
| Obsidian | 166, 166, 183 | 177, 126, 235 |
| Ashen Steel | 246, 246, 246 | None |

## 3. Geometry

Sizes are UI units, not pixels. Steven's Deck runs 1280 x 800 at UI scale 1.00 (game 1.60.1, build 71619). WoW's
screen is 768 units high at scale 1, so one unit is about 1.04 pixels. Positions are measured from the centre of
`GamepadMainActionBarFrame.PageUnit`, with y pointing up.

Steven uses the crossbar's **Compact** layout, so mock-ups should too. The full-size layout is not designed yet.

| Area | Position | Source |
| --- | --- | --- |
| Crossbar art area | 350 x 160, centred at (0, -28), adjustable | Add-on default |
| Housing | 350 x 160, follows plate size/offset; two mirrored halves | Add-on default |
| Fade | 1.2 times the crossbar art area, opacity 0 to 100% | Add-on default |
| Ledge | y -101 to -120, reaches 6 units past the dragons on each side | Add-on default |
| Wyrmwork dragons | 154 x 95 at 100% size, default 90%, standing on the ledge | Add-on default |
| Blizzard's end caps | 154 x 95 at 100% size, default 90%, bottom-aligned with the border and overlapping its edge | Add-on default |
| Buttons at rest | x -108 to +100, y -92 to -24 | Blizzard's source |
| Buttons while a trigger is held | x -140 to +130, y -101 to -15 | Blizzard's source |
| Icon row and targeting buttons | Up to about y +36 | Screenshot |
| Back-grip buttons (Boilerdeck) | 40 x 40, about x 179 to 219 each side, y -27 to +68, adjustable | Screenshot |
| Swing timer bars (Blizzard) | Start at about y -121, then the XP bar | Screenshot |

- **Parent:** the art is a child of the crossbar, so it moves, hides and scales with it.
- **Layers, back to front:** fade, legacy metal, custom housing or legacy stone, bronze border, ledge, dragons. All sit in LOW strata, below the buttons.
- **Portrait dragon:** anchored to `PlayerFrame.PlayerFrameContainer.PlayerPortrait`. It must not cover the level
  badge, name or bars.
- **Interaction:** art is display only. It takes no clicks or focus and never changes Blizzard's protected buttons.
- **Combat:** art creation and layout changes are deferred until combat ends. Do not change protected native frames.
  The game hides many values from add-ons in combat; do not read or compare secret values.

### Source-fitted unit frames, minimap and cooldowns

Original precision trim generated by `artwork/source/build-hud-trim.mjs`, two neutral steel/accent layers using
antialiased brushed bevels and small metallic insets. No Blizzard files or external textures are used. See
`artwork/previews/hud-trim-qa.json` for alpha bounds and `hud-trim-theme-board.jpg` for an asset-only preview. These are conservative candidate overlays, not a confirmed
redesign of the native frames. Actual rendered atlas sizes still require the in-game diagnostic.

- Player/target containers: 232 x 100 units. Create two unnamed textures in BACKGROUND sublevels 3/4, after native
  frame art at sublevel 2 but before the player combat flash (OVERLAY) and target flash and boss ornaments (ARTWORK).
  The revised dark steel collar uses the native 60-unit player portrait at (54,49) and the mirrored target
  portrait at (177,48), leaving the portrait interior and lower outer badge sector transparent. A wider C-shaped
  rail wraps the bar area; native name, health, power, level and contextual content remain above it.
  The rail and portrait collar are contained within the 232 x 100 frame, mirrored for target. Their
  actual visual fit with alternate resources, auras, combat flashes and rare/elite targets still requires QA.
- Minimap: centre on Minimap (198 x 198), parent textures to MinimapBackdrop, OVERLAY sublevels 3/4, after compass.
  Radius 99 to about 107.5 maximum, no map-interior alpha. Restrained segmented steel ring without a protruding crest
  to avoid the event button, coordinate label, day/night indicator and zoom controls. Hide the custom art when
  revolve/rotate mode is enabled or unavailable. The native child buttons remain above the rim. Verify markers at edges.
- Each module refuses unfamiliar logical sizes and missing texture pairs. Own textures follow native Edit Mode
  parent transforms; no moving/showing/hiding/resizing the protected native frames. All such art changes wait
  for combat to end. Four themes; saved independent on/off/opacity preferences remain supported. Blizzard restores its native art.
- Cooldown list: 220 x 26 rows, 4-unit gap; 26-unit spell icon, 2-unit gap, 192-unit holder.
  The original 192 x 26 thin bevel replaces the native decorative border while the native bar texture,
  duration object, icon, white outlined spell name and timer stay readable. The timer column reserves 52 units.
  A muted tint follows the theme without reading remaining time. Blizzard or a failed texture falls back
  to the existing native border and fill. Settings use the original saved variables and native D-pad controls.

Source references (Forever branch; native layout, not a live client test):
- [Official Forever gamepad overview](https://news.blizzard.com/en-us/article/24316974/explore-wow-forever-with-a-gamepad)
- [Player layout](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UnitFrame/Mainline/PlayerFrame.xml)
  and [Camelot override](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UnitFrame/Camelot/PlayerFrame.lua)
- [Target layout](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_UnitFrame/Mainline/TargetFrame.xml)
- [Minimap layout](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Minimap/Mainline/Minimap.xml)
  and [Camelot configuration](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_Minimap/Camelot/Minimap.lua)

## 4. Custom texture requirements

| Topic | Requirement |
| --- | --- |
| Format | 32-bit uncompressed TGA with alpha. Seen working in game on 23 December 2026 (0.2.0, game 1.60.1). |
| Theme layers | A light grey steel file and a separate white accent file, so each theme can tint them. |
| Canvas | Width and height each a power of two. Stay at or below 512, since no maximum is confirmed. |
| Resolution | Draw at 2x the displayed size. |
| Used area | Art starts at the top-left of the canvas. State the used width and height in pixels. |
| Alpha | Straight alpha, with edge colour extended a few pixels into the transparent area. |
| Borders | One nine-slice image, with left, top, right and bottom margins in pixels and a transparent centre. |
| Stone | Seamless tile, 256 x 256. |
| Mirroring | One left-side image if the lighting survives a flip, otherwise both sides. |

| Path | Contents |
| --- | --- |
| `addon/Wyrmwork/Textures/<piece>-<variant>.tga` | Files the game loads, included in the release zip |
| `artwork/source/` | Full-size originals, not in the zip |
| `artwork/previews/` | Mock-ups, not in the zip |

Names are lowercase with hyphens.

## 5. Handoff for each piece

Post these in issue #2:

- Name, purpose and where it goes
- Status: proposed, approved, implemented or tested in game
- Provenance: original artwork, and how it was made
- Export: format, canvas size, used area, margins and alpha
- Mock-up over the geometry in section 3, full screen and close up
- What to check in game
- Link or attachment for the source and preview files

## 6. Acceptance checklist

- [ ] Original art, with no Blizzard files included
- [ ] Doesn't cover buttons, cooldowns, button hints, focus, the swing timers or the XP bar
- [ ] Readable at Steam Deck size
- [ ] Format, size, alpha and margins match section 4
- [ ] If the art is missing, the add-on still works and falls back safely
- [ ] Seen in game in a screenshot, not only in tests
- [ ] Approved by Steven

## 7. Who does what

- **Steven:** direction, in-game testing, and approval of every merge and release.
- **ChatGPT:** lead developer and art director until Steven hands the project back to Claude. Implements code and artwork,
  opens pull requests, verifies all CI jobs, and prepares release notes. Never merges, creates release tags or publishes.
- **Claude:** development paused until Steven explicitly hands the project back.

Read new issues, PRs and comments before development, and again before handover. Use one PR per release. Check APIs
against Gethe/wow-ui-source's forever branch. Several collaborators post from Steven's account; their comments
are not approval for merging or publishing. Steven alone performs those actions.
When handing back to Claude, document progress, unfinished work, branches, known bugs and in-game tests in issue #2.
Use ordinary numbered releases while Steven is the sole tester; no beta tags unless he changes this preference.

## 8. Still needed from the game

Custom themes deliberately suppress legacy stone/metal/bronze borders and the gold portrait dragon without erasing
those saved preferences. Selecting Blizzard restores them. The source-fitted unit-frame and minimap trims are implemented as conservative candidates; confirm exact atlas sizing,
fit and layering in the actual client before declaring artwork accepted.

- [ ] The new dragons, ledge and fade in each theme
- [ ] **Check the art** output, which includes screen size, UI scale and the sizes of Blizzard's frame art
- [ ] Both unit-frame trims, especially player class resources/vehicle, target rare/elite/boss and auras
- [ ] Fixed and rotating minimap, map edge markers, tracking, event button, coordinate readout, day/night/zoom
- [ ] Cooldown list sample and active battle cooldowns, all themes and hidden/disabled states
- [ ] Winged portrait option in Blizzard theme
- [ ] Close-up while a trigger is held, to check the larger buttons against the border

## 9. Forge redesign — visual review of 0.5.0 and next build

Steven's 0.5.0 Deck screenshot confirms the Iron Wyrm theme and enabled logical sizes: player 232 x 100,
target 232 x 100, minimap 198 x 198. The dragons and ledge appeared too pale/blue and thin; the crossbar
looked like floating icons rather than a unified interface. Steven wants a polished default with gameplay
first and fewer settings. The private screenshot is not included in the repository.

- Housing: original two-layer blackened hammer-finished metal, clipped sides, stepped bevels, copper inlays,
  studs and translucent charcoal central face. Two mirrored 175 x 160 units at default width, 2x texture
  density, 4px centre-edge padding for linear filtering. Own BACKGROUND shadow/BORDER housing, ARTWORK
  ledge and OVERLAY dragons remain below native controls. Missing either housing layer leaves the old fade.
- Foundation: matching dark bevel and recessed copper line, preserving the established 19-unit ledge
  height, three-slice UV contract and swing timer clearance. Original dragon art retained, warmer default tint.
- Portraits: stronger partial collar, with transparent portrait interior/badge area; heavier bar frame.
  Fixed minimap: wider dark forged segments within native rim, no map pixel alpha or crest over controls.
  Cooldowns: deeper matched bevel while preserving native icon, text, duration and bar colors.
- Runtime source: `artwork/source/build-forge-housing.mjs`, `artwork/source/build-hud-trim.mjs`.
  Preview art is a technical asset rendering, not a reconstruction of WoW or proof of client fit.
- Player settings: theme, cooldown list on/off and list side; per-spell cooldown choices. Testing:
  Check the art, Show sample cooldowns, Restore artwork layout. No geometric/token sliders. Existing
  WyrmworkDB preferences remain intact; explicit restore resets artwork geometry/visibility without
  changing theme, legacy Blizzard toggles, cooldown placement or spells.
- Test in game: screenshot on bright and dark terrain, held triggers and all BoilerDeck grips,
  cooldown sample and combat transitions, target rare/elite and player resource state, minimap edge
  markers/rotation and D-pad settings. Approval depends on Steven's real Deck feedback.

## Iron Wyrm Reborn: approved visual direction

The screenshot-based solo/chat, five-member compact party and 40-member raid concepts were approved on 23 December. The private concept and screenshot files are **not** distributed. Original generated transparent masters are in `artwork/source/forged-originals`; the export script `artwork/source/build-forged-originals.sh` (ImageMagick) writes the client textures, and `artwork/previews/forged-originals-sha256.txt` records their hashes. No extracted game art.

| Texture | Canvas | Used area | Purpose |
| --- | --- | --- | --- |
| forged-dragon | 512×256 | 308×152 | Full-colour crouched dark-steel dragon; mirrored counterpart |
| forged-cradle | 1024×128 | 1024×102 | Low original copper/ember ledge, open above |
| forged-unit | 512×256 | 464×200 | 232×100 portrait/bar decoration with native openings |
| forged-map | 512×512 | centered | Reprojected narrow ring, cleared radius 100 logical units |
| forged-row | 512×64 | 384×52 | Compact cooldown and swing timer bevel |
| forged-group | 256×128 | 144×72 | Thin group unit edge, native selection/health untouched |
| forged-border | 256×256 | full | 8-slice chat and management drawer corners/edges |

All files are uncompressed type-2 32-bit top-left-origin TGA, straight alpha. The native player/target portrait and bar bounds are cleared; normal/rare/elite status, focus and native content are still separate higher layers. The original map ring has a transparent center and is disabled in rotating-map mode. The full-colour assets are used by Iron Wyrm; existing alternate themes and previous art remain intact as fallback. The full-colour cradle replaces the tall housing and fade only if the set is present. The native top bar is **not** removed: Forever `Blizzard_GamepadActionBars/PageUnit.lua` lines 108–155 and MainActionBarFrame XML show actual action/target/stance/possess controls. Confirm the user's separate native cooldown manager via in-game test and disable duplicates through supported native settings if appropriate.

**Group and auxiliary HUD.** Forever branch `Blizzard_UnitFrame/Shared/CompactPartyFrame.lua`, `CompactRaidGroup.xml`, `CompactUnitFrame.xml`, and `Blizzard_CompactRaidFrames/Blizzard_CompactRaidFrameContainer.lua` expose compact party/raid unit frames and `ApplyToFrames`. Skin only our own textures; native targeting, health, role/auras, range and selection remain untouched. Party has five units including self. Use out-of-combat discovery, native Edit Mode positioning, and place the add-on-owned left cooldown list below actual visible group units, reserving lower screen space for player/chat. Preserve native roster on collapse; `Blizzard_CompactRaidFrames/Mainline/Blizzard_CompactRaidFrameManager.xml` exposes displayFrame and GamepadInputIcon independently. No native bindings or menus opened by addon. `Blizzard_ChatFrameBase/Mainline/FloatingChatFrame.xml` provides ChatFrame1–10; original border and dark backing follow these native windows; tabs/input remain native. `Blizzard_SwingTimer/Blizzard_SwingTimer.xml` provides three native Edit Mode swing frames; trim only, never inspect durations. Native layout positioning (party/raid upper-left, swing meters below player) should be verified/adjusted in Edit Mode rather than overriding protected anchors or writing Blizzard layout fields.

**Client QA still required**: all visual output at 1280×800; compare actual impact/geometry to approved art; native top row identification, trigger-expanded controls, BoilerDeck clearance and XP; character class/vehicle/rare/elite status, minimap markers and rotation; chat tabs, input and scroll; party/raid native D-pad selection and debuffs, manager collapsed/expanded, roster hide and growth, cooldown fit and behavior during combat; swing bars via native Edit Mode and real melee/ranged events. No game testing claimed.

## Blackforge: live combat refinement

The v0.6.0 Deck images confirm the 232×100 unit containers, fixed 198×198 map, cradle, chat
and swing trim render in solo combat. Private photos remain unpublished. The art read much paler
than the approved blackened-steel concept. Iron Wyrm now applies the following runtime RGB
multipliers (alpha is unchanged): dragons/unit collars 0.66/0.63/0.59; cradle/map 0.76/0.70/0.64;
row/group/border 0.82/0.76/0.69. Masters are preserved. The fixed ring extends to a 113-unit
outer radius (clear inner radius 100); native markers and button frames must still be checked.

- **New original controller nest**: `forged-nest.tga`, 256×256 canvas, 256×192 sampled region,
  transparent outside the clipped dark steel and copper shape. Original `nest.png` master retained.
  Forever `Blizzard_GamepadActionBars/ActionBarStyles.lua` lines 173–194 establish 208×68 collapsed
  and 266×86 expanded bar geometry. `ActionBarTemplates.xml` and `PageUnit.lua` identify four
  native pageable bars, plus special bars with different semantics. Add two background textures
  per standard bar in compact mode only. Each covers its respective half, with 10-unit horizontal
  and 9-unit vertical margins; anchor to native bar edges, not buttons that may move into flyouts.
  The native bar's own visibility and geometry animate the art without running addon layout code
  in combat. Other layouts, override bars, and themes remain native/previous art. No button or
  binding fields are changed. Actual fit with expanded buttons and shoulder/class hints needs QA.
- Widen the existing source annulus without painting inside the native map. Preserve compass center
  and rotating-map behavior. Darken original chat panel with 4 logical units of padding, add matching
  low-layer trim to native ChatFrame tabs/editBox (FloatingChatFrame.xml), and thin trim around the
  main/secondary status tracking containers (StatusTrackingBar/Mainline/StatusTrackingBar.xml).
  Native active-tab glow, chat focus, XP progress, tooltip and bar fade remain intact.
- Automatic login chat diagnostics removed; use Check the art (includes nest and cooldown counts).
  Previously working cooldown tracking is retained; new look was not tested with an active cooldown.
- Swing timer source `Blizzard_SwingTimer/Blizzard_SwingTimer.xml` and
  `Blizzard_EditMode/Shared/EditModeSystemTemplates.lua` lines 2772–2837 confirm native Edit Mode
  owns placement, scale, width/height/title/time and visibility (Always/In Combat/Hidden).
  Do not overwrite native layout fields, reparent timers, alter scripts or force repositioning.
  Set compact swing bars below the player in native Edit Mode and choose In Combat visibility.
  This is a manual native layout step, not an automatic relocation in this build. The separate
  native cooldown row remains until identified in the client. Never hide actual action controls.

QA: compare bright/dark screen, both trigger-expanded nests, all BoilerDeck grip and shoulder/class
prompts, flyout/stance/targeting, compact vs non-compact, portrait combat/rare/elite flashes, XP
and chat focus/input, map buttons and rotation, active long cooldown and sample, party/raid and
drawer focus. No live verification of these changes yet.

## Iron Wyrm Deck composition (next release)

Steven approved the HUD placement, artwork and party/raid work together after the v0.7.0 live
screenshots. Preserve the approved source masters and the named side cooldown tracker.

- **Native layout installation:** Options → AddOns → Wyrmwork → Create Wyrmwork Deck layout.
  Out of combat, on an existing gamepad layout, this builds a detached character-layout copy.
  Native Edit Mode remains the only owner of secure placement. The previous layout and other
  account/character entries are preserved; an existing Wyrmwork Deck name, full slots,
  dirty/visible Edit Mode, non-gamepad layout, missing systems, secrets or insufficient UI
  dimensions cause refusal. No automatic changes on login, no native Lua-field writes, no retry.
  If creation succeeds, choose the older layout in native Edit Mode to revert. The client
  may reject calls from addon context; actual activation must be tested before treating it as proven.
- The new character layout uses a bottom-center compact gamepad bar, mirrored native player/target,
  combat-only 213×15 native swing meters below the player, and 250×140 lower-left chat. Keep native
  cast/XP/prompt/targeting/flyout behavior. Native Essential and Utility spell cooldown viewers
  are Hidden in the new layout only if Wyrmwork's named tracker is enabled at creation; native
  buff viewers and all actionable gamepad bars are untouched. Check whether Steven's top strip
  is actually one of those viewers on the Deck. The diagnostic now reports both viewer states.
- Party is raid-style, vertical, 104×44; raid is separate vertical groups, 72×36 tiles, using the
  native drawer's upper-right anchor to follow native collapse/expand. The original shallow
  group edge extends two units beyond each tile; native health, selection and role icons remain.
  Cooldown rows reserve the area under visible left-side roster tiles and the expanded drawer,
  not the entire raid container. All discovery and positioning remain out of combat.
- Original RGB grading is baked into 32-bit TGAs, straight alpha retained; no redundant runtime tint.
  Smaller dragon endcaps, partially transparent nest centres layered above the native bar's
  background so modifier focus remains visible, and additional chat edge padding. Source PNG
  masters unchanged; inspect `artwork/previews/deck-layout-asset-preview.jpg` for the
  exported texture swatches, not an actual in-game or concept screenshot.

**Forever sources audited:**
- [EditModeManagerDocumentation.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/EditModeManagerDocumentation.lua)
  documents GetLayouts, IsValidLayoutName, SaveLayouts, OnLayoutAdded and layout structures.
- [EditModeManager.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_EditMode/Shared/EditModeManager.lua)
  shows how saved layouts are combined with presets, character insertion, SaveLayouts and OnLayoutAdded.
  We copy the manager's read-only list and use the explicit C API sequence, never write its fields.
- [EditModePresetLayouts.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_EditMode/Mainline/EditModePresetLayouts.lua)
  defines the native gamepad systems and anchor data; [EditModeSettingDisplayInfo.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_EditMode/Shared/EditModeSettingDisplayInfo.lua)
  confirms raw slider encodings, dimensions and visibility options.
- [EditModeSystemTemplates.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_EditMode/Shared/EditModeSystemTemplates.lua)
  confirms native managed-frame departure and application of saved swing anchors/settings.
- [CooldownViewer.xml](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_CooldownViewer/CooldownViewer.xml)
  and [CooldownViewer.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_CooldownViewer/CooldownViewer.lua)
  identify spell vs buff viewers and the Hidden setting.
- [ActionBarTemplates.xml](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_GamepadActionBars/ActionBarTemplates.xml)
  defines native BACKGROUND textures, child buttons and compact page geometry.

Deck QA: activate the separate layout outside combat and verify it exists; verify the old layout
is still selectable, then test solo and with party/raid. Check class prompts and XP clearance,
target and modifier focus, swing timers in/out of combat, actual native top-strip visibility,
and named cooldowns after expanding/collapsing the drawer. Do not equate headless mocks with
confirmed client support or complete game QA.

## Iron Wyrm: concept-faithful forge pass

Steven's v0.8.0 Deck photos confirm the optional native layout activated, the duplicate Essential
and Utility viewers were hidden, the named Charge/Retaliation cooldowns render, and native
swing meters appear during combat and disappear afterward. The target frame encroaches on the
quest tracker; the swing stack crowds the left back-grip buttons. The old bright disconnected
dragon/ledge pieces and variable controller surrounds still fall short of the approved dark,
continuous concept.

- Replace the assembled ledge/end caps (when both are enabled) with one **original continuous
  dragonsteel foundation**, retaining its original forged relief, dark charcoal and ember inlay.
  The old assets remain available for independent toggles, other themes and missing-file fallback.
- One pair of substantial dark diamond surrounds lives on the PageUnit and anchors to its
  BottomCenteredAnchor in compact mode. Native compact mode aligns every standard bar and the
  top-anchor override bars there; the shell does not depend on which native bar is shown.
  The native slots, flyouts, focus effects, modifier prompts and override backgrounds are
  untouched and above the shell. The fixed 146 × 108 surrounds span the source's 208 × 68
  collapsed and 266 × 86 expanded button positions. Both fade behind their native focus.
  If the new diamond cannot load, revert to the old pageable-bar surrounds. No combat updates.
- The player and mirrored target now use a more dimensional portrait collar and bar edge on
  a 256 × 128 canvas. The native container stays 232 × 100 and the exact existing content
  openings are transferred to the larger canvas; name, health, resource and portrait are not
  baked into artwork. The 198-unit minimap opening is completely transparent; a 242-unit
  outside diameter gives the new dark scale collar extra weight. Native map buttons stay above.
- Source: `artwork/source/forged-originals/ironforge-sheet.png`. Rebuild with
  `bash artwork/source/build-ironforge.sh` (ImageMagick): separate source assets,
  clean alpha, crop/fit to the verified display geometry, create open content masks,
  export power-of-two 32-bit uncompressed straight-alpha TGA. The prior source masters and
  assets are kept. `artwork/previews/ironforge-asset-preview.jpg` shows actual exported
  textures at logical UI sizes on a neutral backdrop, not a gameplay screenshot.
- **Wyrmwork Deck Forge** is an explicit new character layout, preserving the original
  Wyrmwork Deck and other layouts. Unit frame anchors are inset to ±108 from centre and
  raised to 330 from bottom; native 90% scale combat-only swings have 18-unit row spacing
  below the player. Minimap native top-right anchor is inset by 12 units; chat, groups,
  cooldown visibility rules and compact control position are unchanged. Require at least
  1180 × 720 logical UI units. No automatic native layout changes on upgrade.

| New asset | TGA canvas | UV used area | Logical display |
| --- | --- | --- | --- |
| forged-iron-foundation | 1024 × 128 | 800 × 128 | proportionally scaled, ~560 × 90 |
| forged-iron-diamond | 256 × 256 | 256 × 192 | 146 × 108 per group |
| forged-iron-unit | 512 × 256 | all | 256 × 128, mirrored for target |
| forged-iron-map | 512 × 512 | all | 256 × 256 centred on map |

The native compact page routing and bar visibility are documented by
[PageUnit.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_GamepadActionBars/PageUnit.lua)
and [ActionBarTemplates.xml](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_GamepadActionBars/ActionBarTemplates.xml).
[ActionBarStyles.lua](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_GamepadActionBars/ActionBarStyles.lua)
defines both states, and explicitly hides the native LeftButtonFrame/RightButtonFrame
while styling the buttons. The new shared shell never changes those native textures.
The native minimap anchor and swing scale are verified in the Edit Mode preset and setting
sources linked above. Preserve `WyrmworkDB` and all native layouts.

**Still untested in game:** new art, its relative layering/fit at 1280×800, quest and swing
clearance, LT/RT/both and BoilerDeck bindings in/out of combat, vehicle/possess/stance and
targeting/shortcut bars (shell persists underneath; native special content remains), native
minimap hints/coordinates, and party/raid drawer expansion. No private images are in the repo.

## Charcoal suite — v0.10.0 candidate

Steven's v0.9 combat test confirmed the side cooldown list, but showed the
native action icons underneath the decorative diamond in the unmodified
state. It also exposed detached chat edges, the original segmented XP
bar, mismatched swing timers and not yet themed nameplates and auras.
The potion cooldown displayed a generic spell icon.

- The original shared compact shell now lives in a dedicated BACKGROUND
  strata frame with frame level 0. No native action frame is changed.
  Missing diamond art leaves the native action groups uncovered.
- Grade the original Iron Wyrm foundation, diamonds, unit and map art to
  62% RGB brightness. Preserve the exact existing alpha openings.
- Use the original transparent charcoal suite source
  `artwork/source/forged-originals/complete-suite.png`, exported by
  `artwork/source/build-complete-suite.sh`.

| Texture (TGA, 32-bit) | Canvas | Purpose |
| --- | --- | --- |
| forged-suite-chat | 256×256 | nine-slice frame, dark text backing |
| forged-suite-cooldown | 512×64 | compact charcoal cooldown row |
| forged-suite-xp | 1024×64 | long ember-gem tracking bar exterior |
| forged-suite-nameplate | 512×64 | thin health-bar outer art |
| forged-suite-aura | 64×64 | aura and cooldown icon casing |
| forged-suite-swing | 512×32 | thin matching swing timer casing |

- New optional character Edit Mode layout **Wyrmwork Deck Steel**:
  slightly inward unit frames, chat positioned above the bottom input
  and narrower XP/reputation bars anchored under the crossbar.
  Existing user layouts remain unchanged. The native XP fill, rested
  colouring, dividers, show/hide rules and tooltips remain in control.
- Cooldown list rows 236×30, dark amber progress, gold skill label and
  white countdown. Resolve bag item spell IDs to correct item icons
  outside combat; ambiguous item effects retain their spell icon.
- Apply exterior art to accessible player buff/debuff and nameplate
  aura/health frames outside combat. Forbidden target/other secure aura
  frames retain native shapes and all native timers, colors and dispels.
  New frames created during combat keep their native appearance until
  the post-combat refresh. Do not write to native Lua fields.
- Verified against Forever branch's Item/Container/NamePlate API
  documentation, BuffFrame/NamePlateAuras source and StatusTrackingBar
  templates and Edit Mode settings. No live frame layering/positioning
  is verified yet. User tests normal and RT/LT modifier, chat input/tabs,
  resting XP, combat potion icon, nameplates/buffs, and secondary tracking.

For the static native tracking and swing-timer decorative borders, the
existing RGB is saved and graded to charcoal only on non-forbidden,
unprotected parents with loaded replacement trim; the original colour is
restored on theme changes. No native progress or timing value is read.

## Deck Fit — replaces the fixed compact diamonds and stretched tracking trim

Forever ActionBarStyles.lua sets the standard bar to 208×68 or 266×86.
PageUnit.lua shows the active standard bar in compact mode. Attach separate
low-strata steel wells to each bar, inset 3 units at centre and extending
15/9 units on the outside for the asymmetric D-pad and face buttons.
No combat reanchoring. Special overrides keep native presentation.

Run artwork/source/build-fit.sh after building the Iron Wyrm assets. It
adds a tapered return below the wyverns and fits the tracking rail into
three slices with fixed 24-unit end caps. The central 16-unit aperture
protects the 14-unit native progress fill. Native decorative XP and swing
edges are suppressed when replacement art is available. Unit and map
decorations are attenuated to keep underlying native cues. Skip forbidden
regions and protected parents. Restore original vertex colour on theme change.

Use one chat surround from the text area through the native input. Leave
tabs, text, controls and scrolling to Forever. Deck Fit is a separate
optional character layout with 18/49 tracking offsets and a raised bar.
Deck Steel and other saved profiles remain available. Verify at 1280×800
in combat, normal and modified, with rested XP and secondary progress.

## Light Iron Wyrm — current default

Retain theme index 1 and existing Deck Fit positions. Run
`bash artwork/source/build-light.sh` to export the isolated dragon painting
directly from the original PNG master. The padded 1024×256 TGA is displayed
at 512×128 with about 456×73 visible. Never resize a prior game export.
Use only soft shadows behind compact button groups. Keep the native
XP, swing, portrait and map edges. No native border opacity changes.
Chat has one translucent backing and no ornamental frame. Side cooldowns
keep icon, name and duration without a second casing. Keep existing group,
aura and nameplate trim. The separate backgrip controls remain native.
Verify normal and modified combat pages, chat focus and legibility in both
bright daylight and dark interiors on Deck. Existing saved layouts stay intact.

## Compact crossbar · curved dragons

ChatGPT — Artwork

The independent original embrace.png is the master. Run bash artwork/source/build-embrace.sh
to export forged-embrace.tga (1024 × 256 RGBA). The full painting fits a shallow arc with
feathered gaps on both sides for the controller prompt and visual balance. No screenshot pixels.
Draw at 512 × 128, centered 30 units below BottomCenteredAnchor at default height.
The native compact pages share this anchor in Forever PageUnit.lua. Keep the low ledge
for other layouts and missing textures. Never put a plate over the button icons.
The alpha checks use standard and expanded button samples from ActionBarStyles.lua
and estimated prompt bounds from the Deck photo. Verify modifier, XP and prompt clearance
in game at 1280 × 800. Chat shade follows the message viewport. The gold cooldown line
uses the same duration object as the native timer bar.

### Light portrait crests and timer accents

Run bash artwork/source/build-crests.sh to export both details directly from embrace.png.
The mirrored 64 × 64 crest sits behind each portrait at an outward offset of 23 and
41 up. The 128 × 128 RGBA texture excludes a radius of 32 logical units.
Forever Blizzard_UnitFrame/Mainline/PlayerFrame.xml and TargetFrame.xml specify
60 × 60 and 58 × 58 portraits respectively. Skip unknown dimensions.
Keep the native rings and combat flashes. Check resting, elite targets and auras on Deck.
The 24 × 24 cooldown icon retains its swipe above a 30 × 30 forged-suite-aura casing.
The 12 × 12 spark sits at the timer edge. No additional duration reads.
