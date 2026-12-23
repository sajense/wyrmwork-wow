# Wyrmwork — Artwork Specification

**Status:** Initial draft for Steven and Claude's review. Implementation and export details marked TBD are not approved requirements.  
**Coordination:** [Issue #2](https://github.com/sajense/wyrmwork-wow/issues/2)  
**Prepared by:** ChatGPT — Artwork  
**Baseline:** v0.1.0, 23 December 2026.

## 1. Visual direction and creative ownership

Wyrmwork is a gamepad-first World of Warcraft: Forever UI. Its distinct identity combines forged steel, dragons, ancient stone, dark metallic surfaces and subtle glowing embers. It should read as a cohesive fantasy interface while keeping gameplay information and gamepad interaction immediately legible on Steam Deck.

- Approved marketing logo: `Wyrmwork-400.png`, exactly 400 × 400 PNG, original square composition.
- Do not replace the approved logo without Steven's approval. The existing `docs/wyrmwork-logo.png` is the repository's logo asset; confirm the intended marketing export before replacing it.
- A marketing logo and a runtime UI texture are different deliverables. Do not apply the 400 × 400 logo convention to runtime assets.
- Reference built-in game textures where appropriate, without redistributing Blizzard's original assets. Original custom art must not reproduce Blizzard or Valve logos.
- Keep embellishments secondary to action-slot readability, cooldowns, keybinds, target information, controller focus and interaction.
- No new production textures until target client constraints and actual requested artwork are confirmed.

## 2. Current art-test baseline (observed, not a new layout specification)

The current source is `addon/Wyrmwork/Art.lua`, `Core.lua`, `Options.lua`, and `Wyrmwork.toc`. The latter declares interface 16001; the installed game build and real runtime behavior are TBD.

| Component | Current built-in atlas | Existing default / behavior |
| --- | --- | --- |
| Left/right gryphon | `ui-hud-actionbar-gryphon-left` / `ui-hud-actionbar-gryphon-right` | On; 154 × 95 UI-unit base end caps |
| Left/right wyvern | `ui-hud-actionbar-wyvern-left` / `ui-hud-actionbar-wyvern-right` | Optional alternative |
| Stone | `UI-Character-Info-Stat-StoneBG3` | On; background |
| Metal | `UI-HUD-ActionBar-Frame` | On; border |
| Bronze | `heavybronze-frame-basic` | Optional border replacing metal when available |
| Portrait dragon | `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold` | On; mirrored portrait art |
| Winged dragon | `UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged` | Optional portrait variant |

The plate is parented to `GamepadMainActionBarFrame`, centered on `PageUnit` when available. It uses LOW frame strata; default plate 430 × 220 UI units, adjustable width 300–700 and height 60–300. End caps can scale between 60–200%, with horizontal gap and vertical offset controls. The portrait ring is anchored to the existing player portrait. These values are UI units from the code, not pixel export sizes or verified Steam Deck measurements.

The code already reports missing atlas groups via `C_Texture.GetAtlasInfo` and avoids showing unavailable art. Settings are intended to support D-pad interaction. Existing headless tests do not establish that the real client loads the atlases or that the resulting composition looks correct.

## 3. Initial visual review

Before choosing between native art and custom textures, gather:

- [ ] Full landscape Steam Deck screenshot with the unmodified/default Wyrmwork layout.
- [ ] Close-up of crossbar and portrait, including active/selected slot and D-pad focus state.
- [ ] Screenshot of alternate gryphon/wyvern, metal/bronze and standard/winged portrait states.
- [ ] Chat output from Options → AddOns → Wyrmwork → Check the art (found/missing atlases).
- [ ] Installed client build, display resolution, UI scale, relevant add-ons and settings.
- [ ] Notes on clipping, visual balance, anchor behavior, art obstructing buttons, and readability.
- [ ] Claude's next milestone and exact asset requests.

## 4. Asset contract (complete per proposed asset)

| Field | Requirement |
| --- | --- |
| Asset name / ID | Stable descriptive identifier |
| Purpose and UI region | Specific use, target frame/region and user-visible problem |
| Status | Proposed / approved / implemented / validated |
| Provenance | Original custom artwork or built-in atlas reference; no redistributed Blizzard assets |
| Art source | Original design/reference or atlas identifier |
| Export | Client-supported texture format, width/height in pixels, alpha/transparency, and any size restrictions — TBD with Claude |
| Texture sampling | TexCoord/UV, atlas subdivisions, intentional mirroring, filtering and repeat/stretch behavior — TBD |
| Integration | Repository path, texture path, anchor(s), offsets, strata/layer, logical dimensions — TBD |
| Scale and state | Resolution/UI-scale behavior, focus/default/disabled/selected states as applicable |
| Fallback | Missing asset/atlas behavior and unaffected gamepad interaction |
| Preview | Full-screen and close-up comparison at actual Steam Deck settings |
| QA | Test steps, expected result, observed result, known limitations |
| Approval | Steven's approval and associated issue/PR reference |

### Client-specific open questions for Claude

- Confirm built-in atlas availability and supported runtime texture formats, pixel dimensions and any power-of-two or alpha requirements on Forever's installed build.
- Confirm the exact frame hierarchy, secure-frame restrictions, intended anchor geometry, scale behavior and possible interference with existing addon layouts.
- Identify which pieces should retain native atlas references versus require original custom art; propose integration file paths, namespace and how changes should be loaded.
- Confirm controller focus and button interaction boundaries and any combat/reload restrictions.
- Confirm how the team will verify packaged addon and Decky distribution without publishing a release during artwork testing.

## 5. Acceptance checklist

- [ ] Approved portfolio logo remains intact and unmodified unless Steven approves a revision.
- [ ] All new custom art is original and matches Wyrmwork's approved identity.
- [ ] No original game assets redistributed.
- [ ] Decorative art does not obscure spell buttons, cooldowns, bindings, key status, focus or other important information.
- [ ] Clear controller navigation and focus at actual Steam Deck resolution and UI scale.
- [ ] All requested texture dimensions, formats, transparency, path and coordinates verified against client requirements.
- [ ] Default and alternate settings tested; missing atlas/art is handled safely.
- [ ] Tested visually in game with screenshots, not solely with mocked or headless tests.
- [ ] Claude reviews technical integration and Steven approves the result before merge/release.

## 6. Collaboration and lifecycle

Steven owns direction, testing, final approval. Claude owns Lua/XML, gamepad functionality and integration. ChatGPT — Artwork owns creative direction, gamepad visual design, original asset creation, specifications and artwork QA. Codex supports authorized repository operations.

Use [issue #2](https://github.com/sajense/wyrmwork-wow/issues/2) as the asynchronous coordination channel. Read its latest comments and applicable source before repository work. Use dedicated artwork branches and PRs; identify contributions as ChatGPT — Artwork. Coordinate overlapping changes with Claude, preserve existing approved artwork, never merge main or publish releases without Steven's approval.

This draft deliberately records observed behavior separately from proposed design decisions and unverified client constraints. Update the specification when Steven and Claude agree on requirements.
