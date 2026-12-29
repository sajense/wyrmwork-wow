#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
# Fit the full silhouette to a shallow arc. Leave transparent side gutters.
convert artwork/source/forged-originals/embrace.png -crop 1536x584+0+221 +repage \
    -resize 900x248! -gravity center -background none -extent 1024x256 \
    \( -size 1024x256 xc:none -fill white -draw "roundrectangle 739,117 845,252 20,20 roundrectangle 178,117 284,252 20,20" -blur 0x8 \) -compose DstOut -composite \
    -depth 8 -type TrueColorAlpha -compress none addon/Wyrmwork/Textures/forged-embrace.tga
