#!/usr/bin/env bash
# Export the original Iron Wyrm concept-derived sheet for Forever.
# Keep source masters and all previous fallback textures intact.
set -euo pipefail
cd "$(dirname "$0")/../.."
src=artwork/source/forged-originals/ironforge-sheet.png
dest=addon/Wyrmwork/Textures
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

tga() {
    convert "$1" -channel RGB -evaluate multiply 0.62 +channel -alpha on -depth 8 -type TrueColorAlpha -compress none "$dest/$2.tga"
}
# Remove stray specks outside the shapes, retaining the original soft alpha at their edges.
cut() {
    convert "$src" -crop "$1" +repage "$tmp/crop.png"
    convert "$tmp/crop.png" -alpha extract -threshold 50% \
        -define connected-components:area-threshold=1000 -define connected-components:mean-color=true \
        -connected-components 8 \
        -threshold 50% -morphology Dilate Disk:1 -alpha copy "$tmp/mask.png"
    convert "$tmp/crop.png" "$tmp/mask.png" -compose DstIn -composite "$2"
}
# One connected dragonsteel foundation rather than a separate ledge and caps.
cut 1490x237+23+10 "$tmp/base.png"
convert "$tmp/base.png" -resize 800x128! -background none -gravity northwest -extent 1024x128 "$tmp/base-pad.png"
tga "$tmp/base-pad.png" forged-iron-foundation

# Dimensional, dark controller diamond. Partial-alpha interior shows native focus FX.
cut 350x334+380+242 "$tmp/diamond.png"
convert "$tmp/diamond.png" -resize 256x192! "$tmp/nest.png"
convert -size 256x192 xc:none -fill 'rgba(255,255,255,0.28)' \
    -draw 'polygon 128,18 232,96 128,174 24,96' -blur 0x3 "$tmp/nest-mask.png"
convert "$tmp/nest.png" "$tmp/nest-mask.png" -compose DstOut -composite \
    -compose Over -background none -gravity northwest -extent 256x256 "$tmp/nest-clear.png"
tga "$tmp/nest-clear.png" forged-iron-diamond

# Unit trim uses two art segments fitted to an expanded 256x128 canvas.
# Map the portrait opening and the bar aperture independently to the exact
# native windows, leaving the level badge and native status layers intact.
cut 604x265+880+640 "$tmp/unit-bar.png"
cut 320x338+583+588 "$tmp/unit-portrait.png"
convert -size 512x256 xc:none \
    \( "$tmp/unit-bar.png" -resize 312x223! \) -geometry +175+8 -composite \
    \( "$tmp/unit-portrait.png" -resize 222x219! \) -geometry +0+0 -composite "$tmp/unit-fit.png"
convert -size 512x256 xc:none -fill white -draw 'circle 132,126 195,126 rectangle 192,82 456,174' \
    "$tmp/unit-mask.png"
convert "$tmp/unit-fit.png" "$tmp/unit-mask.png" -compose DstOut -composite "$tmp/unit-clear.png"
tga "$tmp/unit-clear.png" forged-iron-unit

# Radial re-fit makes the entire native 198-unit circular map open. Dark forged
# scales and gem points occupy the 22-unit exterior rather than a thin gold line.
cut 488x488+54+521 "$tmp/map.png"
convert "$tmp/map.png" -resize 500x500! -background none -gravity center -extent 512x512 "$tmp/map-fit.png"
convert "$tmp/map-fit.png" -channel RGBA \
    -fx 'rad=hypot(i-255.5,j-255.5); rr=174+(rad-198)*76/44; rad<198||rad>242?0:p{255.5+(i-255.5)*rr/rad,255.5+(j-255.5)*rr/rad}' \
    "$tmp/map-ring.png"
convert -size 512x512 xc:none -fill white -draw 'circle 256,256 456,256' "$tmp/map-mask.png"
convert "$tmp/map-ring.png" "$tmp/map-mask.png" -compose DstOut -composite "$tmp/map-clear.png"
tga "$tmp/map-clear.png" forged-iron-map
