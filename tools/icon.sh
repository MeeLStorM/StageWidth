#!/bin/bash
set -euo pipefail
mkdir -p build/StageWidth.iconset
for px in 16 32 128 256 512; do
    for scale in 1 2; do
        suffix=""
        if [[ "$scale" == 2 ]]; then suffix="@2x"; fi
        size=$((px * scale))
        rsvg-convert -w "$size" -h "$size" docs/icon.svg -o "build/StageWidth.iconset/icon_${px}x${px}${suffix}.png"
    done
done
iconutil -c icns build/StageWidth.iconset -o Resources/StageWidth.icns
