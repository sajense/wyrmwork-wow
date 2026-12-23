#!/usr/bin/env bash
# Export original generated masters into client-compatible 32-bit straight-alpha TGA files.
set -euo pipefail
cd "$(dirname "$0")/../.."
src=artwork/source/forged-originals
dest=addon/Wyrmwork/Textures
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tga() {
    # Baked grading of original masters: retain alpha and amber chroma while
    # reducing bright steel peaks. No client-side vertex tint dependencies.
    local grade=1
    case "$2" in
      forged-dragon|forged-unit) grade=0.73 ;;
      forged-cradle|forged-map) grade=0.88 ;;
      forged-row|forged-border|forged-group) grade=0.90 ;;
    esac
    convert "$1" -alpha on -channel RGB -evaluate multiply "$grade" +channel \
        -depth 8 -type TrueColorAlpha -compress none "$dest/$2.tga"
}
pad() { convert "$1" -background none -gravity northwest -extent "$2" "$3"; }

# Dragon and low base use bounded, aspect-preserving cutouts.
convert "$src/dragon.png" -crop 1394x689+109+120 +repage -resize 308x152 "$tmp/dragon.png"
pad "$tmp/dragon.png" 512x256 "$tmp/dragon-pad.png"
tga "$tmp/dragon-pad.png" forged-dragon
convert "$src/low-cradle.png" -crop 2080x206+46+286 +repage -resize 1024x102! "$tmp/cradle.png"
pad "$tmp/cradle.png" 1024x128 "$tmp/cradle-pad.png"
tga "$tmp/cradle-pad.png" forged-cradle

# Native 232x100 frame: keep all of the 60px portrait and name, health and power openings clear.
convert "$src/frame-atlas.png" -crop 725x323+59+120 +repage -resize 452x198! -crop 452x184+0+14 +repage \
    -background none -gravity northwest -splice 6x6 -extent 512x256 "$tmp/unit.png"
convert -size 512x256 xc:none -fill white -draw 'circle 108,98 171,98 rectangle 168,54 432,146' "$tmp/unit-mask.png"
convert "$tmp/unit.png" "$tmp/unit-mask.png" -compose DstOut -composite "$tmp/unit-clear.png"
tga "$tmp/unit-clear.png" forged-unit

# Minimap: centre exactly on source mask, transparent 198x198 game area.
convert "$src/frame-atlas.png" -crop 480x480+866+25 +repage -resize 432x432! \
    -background none -gravity center -extent 512x512 "$tmp/map.png"
convert -size 512x512 xc:none -fill white -draw 'circle 256,256 456,256' "$tmp/map-mask.png"
# Compress the source annulus outwards to keep the entire native map clear.
convert "$tmp/map.png" -channel RGBA -fx 'rad=hypot(i-255.5,j-255.5); rr=155+(rad-198)*54/28; rad<198||rad>226?0:p{255.5+(i-255.5)*rr/rad,255.5+(j-255.5)*rr/rad}' "$tmp/map-compressed.png"
convert "$tmp/map-compressed.png" "$tmp/map-mask.png" -compose DstOut -composite "$tmp/map-clear.png"
tga "$tmp/map-clear.png" forged-map

# Cooldown display: thin rim, no solid fill over native spell name and duration.
convert "$src/frame-atlas.png" -crop 656x100+92+732 +repage -resize 384x52! "$tmp/row.png"
convert -size 384x52 xc:none -fill white -draw 'rectangle 10,10 373,41' "$tmp/row-mask.png"
convert "$tmp/row.png" "$tmp/row-mask.png" -compose DstOut -composite "$tmp/row-clear.png"
pad "$tmp/row-clear.png" 512x64 "$tmp/row-pad.png"
tga "$tmp/row-pad.png" forged-row

# Open-centre border: original corners and edges, used as nine-slice for chat/drawer;
# small group tiles get a separate thin frame outside the semantic overlays.
convert "$src/frame-atlas.png" -crop 456x454+880+560 +repage -resize 256x256! "$tmp/border.png"
convert -size 256x256 xc:none -fill white -draw 'rectangle 30,30 225,225' "$tmp/border-mask.png"
convert "$tmp/border.png" "$tmp/border-mask.png" -compose DstOut -composite "$tmp/border-clear.png"
tga "$tmp/border-clear.png" forged-border
convert "$tmp/border-clear.png" -resize 144x72! "$tmp/group.png"
convert -size 144x72 xc:none -fill white -draw 'rectangle 4,4 139,67' "$tmp/group-mask.png"
convert "$tmp/group.png" "$tmp/group-mask.png" -compose DstOut -composite "$tmp/group-clear.png"
pad "$tmp/group-clear.png" 256x128 "$tmp/group-pad.png"
tga "$tmp/group-pad.png" forged-group

# Single original shallow controller nest. Native bars supply all eight buttons.
# Its 256x192 used area matches the native collapsed/expanded group footprint.
convert "$src/nest.png" -trim +repage -resize 256x192! "$tmp/nest.png"
# Keep native focus lighting visible through the interior; only the outer
# steel and amber edging is opaque in the BACKGROUND layer.
convert -size 256x192 xc:none -fill 'rgba(255,255,255,0.65)' \
    -draw 'polygon 128,25 175,62 225,74 246,96 225,118 175,130 128,167 81,130 31,118 10,96 31,74 81,62' \
    -blur 0x4 "$tmp/nest-mask.png"
convert "$tmp/nest.png" "$tmp/nest-mask.png" -compose DstOut -composite "$tmp/nest-open.png"
pad "$tmp/nest-open.png" 256x256 "$tmp/nest-pad.png"
tga "$tmp/nest-pad.png" forged-nest
