#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
src=artwork/source/forged-originals/embrace.png
dest=addon/Wyrmwork/Textures
# Native portrait centre relative to this double-resolution crop is (110,146).
convert "$src" -crop 280x280+0+214 +repage -resize 128x128 \
  \( -size 128x96 xc:white -size 128x32 gradient:white-black -append \
     -fill black -draw 'circle 110,146 110,81' -alpha copy \) -compose DstIn -composite \
  -depth 8 -type TrueColorAlpha -compress none "$dest/forged-crest.tga"
convert "$src" -crop 80x80+728+723 +repage -resize 32x32 \
  \( -size 32x32 xc:none -fill white -draw 'polygon 16,0 30,16 16,31 2,16' \) \
  -compose DstIn -composite -depth 8 -type TrueColorAlpha -compress none "$dest/forged-spark.tga"
