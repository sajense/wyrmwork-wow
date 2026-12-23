#!/usr/bin/env bash
# Original charcoal dragonsteel assets, exported with native apertures.
set -euo pipefail
cd "$(dirname "$0")/../.."
src=artwork/source/forged-originals/complete-suite.png
dest=addon/Wyrmwork/Textures
export_piece() {
    convert "$src" -crop "$1" +repage -resize "$2!" -background none -gravity northwest -extent "$3" \
        -alpha on -depth 8 -type TrueColorAlpha -compress none "$dest/forged-suite-$4.tga"
}
export_piece 690x590+8+61 256x256 256x256 chat
export_piece 690x147+752+308 512x64 512x64 cooldown
export_piece 828x136+707+500 1024x64 1024x64 xp
export_piece 884x205+75+737 512x64 512x64 nameplate
export_piece 290x275+1095+675 64x64 64x64 aura
export_piece 690x147+752+308 512x32 512x32 swing
