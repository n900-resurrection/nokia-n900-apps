#!/bin/bash
# Draw the icons of llm-chat with ImageMagick: icon.png (256 px) and icons/48.png, icons/64.png (a speech bubble with three dots on the dark rounded square).
# The PNGs are committed; run this only to change the design. Run on the host (see mk/app.mk).
set -euo pipefail
cd "$(dirname "$0")"
convert() { command convert +set date:create +set date:modify -define png:exclude-chunk=date,time "$@"; }
mkdir -p icons
convert -size 256x256 xc:none -fill '#26323f' -draw 'roundrectangle 8,8 247,247 44,44' \
  -fill '#e8eef5' -draw 'roundrectangle 40,56 216,164 26,26' -draw 'polygon 76,160 76,210 126,160' \
  -fill '#f28c1e' -draw 'circle 90,110 90,122' -draw 'circle 128,110 128,122' -draw 'circle 166,110 166,122' \
  icon.png
for s in 64 48; do convert icon.png -resize ${s}x${s} icons/$s.png; done
