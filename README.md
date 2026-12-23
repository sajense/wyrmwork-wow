# Wyrmwork

<img src="docs/wyrmwork-logo.png" alt="Wyrmwork logo" width="240">

Forged steel dragons and a steel ledge around the compact gamepad crossbar in
World of Warcraft: Forever, with matching unit frames, minimap and cooldown list.

**Status: early test.** This version shows the artwork and a list of your
running cooldowns, on any class. Original art is used for the dragons, ledge,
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

**Options → AddOns → Wyrmwork**: pick a theme (Iron Wyrm, Frostforged,
Obsidian, Ashen Steel or Blizzard), and turn each piece of art on or off,
resize or move the crossbar and cooldown list. Unit frames and minimap follow
Blizzard's own Edit Mode position and scale. Set their opacity independently or
turn them off. The rotating map keeps its native rim. Use **Check the art** to
report loaded textures, native atlas sizes and active artwork. All settings use
Blizzard's D-pad compatible options.

The **cooldown list** shows the icon, name and time left of each running
cooldown at the side of the screen. A spell joins the list after its first
use, and each one can be turned off. **Show a sample** helps you place it.

## License

Copyright (c) 2026 sajense. All rights reserved. See [LICENSE](LICENSE).
