#!/bin/bash
# Menu icon of PumpkinOS: our own drawing of a pumpkin on the common dark square -> icon.png (ImageMagick on the host).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
. "$HERE/../../scripts/icon-lib.sh"
icon_base -fill '#4d8c2b' -draw 'roundrectangle 116,40 140,92 10,10' \
    -fill '#e8801c' -stroke '#a9530a' -strokewidth 5 \
    -draw 'ellipse 82,146 50,66 0,360' -draw 'ellipse 174,146 50,66 0,360' -draw 'ellipse 128,148 54,72 0,360' \
    "$HERE/icon.png"
