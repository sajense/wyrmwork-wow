# Wyrmwork

<img src="docs/wyrmwork-logo.png" alt="Wyrmwork logo" width="240">

Forged steel dragons and sculpted dark-metal controller surrounds around the compact crossbar in
World of Warcraft: Forever, with matching unit frames, minimap and cooldown list.

**Status: early test.** This version shows the artwork and a list of your
running cooldowns, on any class. Original art is used for the dragons, housing, ledge,
fade, unit-frame trim, fixed minimap rim and cooldown borders. Native portraits,
unit status bars, input, and map controls stay intact. The art still needs
final in-game visual testing.

## Install on Steam Deck (Decky Loader)

1. Quick Access (`...`) → Decky → gear icon → **General → Developer Mode** on.
2. Open the **Developer** tab → **Install Plugin From URL** and enter:
   `https://github.com/sajense/wyrmwork-wow/releases/latest/download/wyrmwork-decky.zip`
3. Open Wyrmwork in the Decky menu and press **Install**.

With **Update automatically** on, the add-on updates when the Deck starts
and the plugin offers its own updates. This needs the repository to be
public, because the plugin downloads releases without signing in.

## Settings

**Options → AddOns → Wyrmwork**: choose a theme (Iron Wyrm, Frostforged, Obsidian, Ashen Steel
or Blizzard), enable the cooldown list, and choose its side. The artwork is designed to work out of
the box; unit frames and minimap follow Blizzard's Edit Mode. The rotating map keeps its native rim.
Use the Testing section to check textures, show sample cooldowns or restore the designed artwork
layout. All controls use Blizzard's D-pad compatible options.

The **cooldown list** shows the icon, name and time left of each running cooldown at the side of
the screen. A spell joins the list after its first use, and each can be turned off.

## License

Copyright (c) 2026 sajense. All rights reserved. See [LICENSE](LICENSE).

### Iron Wyrm Reborn

Original sculpted steel dragons and the shallow ember-inlaid cradle replace the old plate in Iron Wyrm, with matching portrait, minimap, cooldown, swing, compact party/raid, chat and group-manager art. Existing native controls, targeting and Edit Mode remain available. The left cooldown list follows visible group frames out of combat and reclaims the top-left space when solo. Other themes and Blizzard fallback are preserved.

### Blackforge refinement

The default Iron Wyrm uses a connected original dragonsteel foundation, a persistent pair of dark
fitted controller surrounds in compact gamepad mode, sculpted unit collars and a heavier dark minimap ring,
a thicker fixed minimap rim, tidier native chat tabs and input trim, and a matching tracking-bar
edge. No extra appearance sliders or automatic login diagnostics.

For the approved compact layout, use the game's **Edit Mode** to place the Main Hand, Off Hand
and Ranged swing timers below the player frame, make them narrower/shorter and set visibility to
**In Combat**. Native Edit Mode owns these timers and saved positions; Wyrmwork does not force changes
to them or remove native actions. Use **Show sample cooldowns** under Testing to check the side list
before testing a real long cooldown.

### Wyrmwork Deck Fit layout

In game, out of combat, open **Options → AddOns → Wyrmwork → Create Wyrmwork Deck Fit layout**.
Start from an existing gamepad layout at the Deck's full UI scale. The installer requests a new
character-specific native Edit Mode layout named **Wyrmwork Deck Fit**; it never replaces the previous Wyrmwork Deck or another
layout. It uses compact controls, inset and raised unit frames, smaller combat swing timers below
the player, a slightly inset minimap, lower-left chat,
compact party and raid frames above the cooldown list. If the named cooldown list is on, the
new layout requests hiding the native Essential and Utility spell viewers, while keeping buffs
and actionable gamepad controls. Switch back to your previous layout in Edit Mode if needed.
If the client refuses the save or activation, do not keep retrying; retain the existing layout
and share the in-game diagnostic. The original Wyrmwork Deck layout worked in v0.8.0; this revised placement needs Deck confirmation.
