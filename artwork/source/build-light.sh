#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
# Single proportional export from the original full-resolution dragon painting.
convert artwork/source/forged-originals/ironforge-sheet.png -crop 1490x237+23+10 +repage \
    -resize 912x145 -gravity center -background none -extent 1024x256 \
    -depth 8 -type TrueColorAlpha -compress none addon/Wyrmwork/Textures/forged-light.tga
