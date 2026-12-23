#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
d=addon/Wyrmwork/Textures
s=artwork/source/forged-originals/complete-suite.png
# Retain both forged points, give the rails a full-width clear 16-unit window.
# Each end uses 48 source pixels at 2x, with no central fill in the texture.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
convert "$s" -crop 828x136+707+500 +repage "$tmp/rail.png"
convert -size 1024x64 xc:none \
  \( "$tmp/rail.png" -crop 70x92+0+0 +repage -resize 48x52! \) -geometry +0+0 -composite \
  \( "$tmp/rail.png" -crop 70x92+758+0 +repage -resize 48x52! \) -geometry +976+0 -composite \
  \( "$tmp/rail.png" -crop 688x22+70+15 +repage -resize 928x10! \) -geometry +48+0 -composite \
  \( "$tmp/rail.png" -crop 688x72+70+64 +repage -resize 928x22! \) -geometry +48+42 -composite \
  -depth 8 -type TrueColorAlpha -compress none "$d/forged-fitted-xp.tga"
# Add a complete lower return beneath the wyverns with room for the centre jewel.
convert -size 1024x128 xc:none \
  \( "$d/forged-iron-foundation.tga" -crop 800x128+0+0 +repage -resize 800x113! \) -geometry +0+0 -composite \
  \( "$tmp/rail.png" -crop 684x72+72+64 +repage -resize 750x36! -channel RGB -evaluate multiply 0.8 +channel \) \
  -geometry +25+89 -composite -depth 8 -type TrueColorAlpha -compress none "$d/forged-fitted-base.tga"
