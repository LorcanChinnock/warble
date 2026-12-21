#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

chrome="${CHROME:-/Applications/Google Chrome.app/Contents/MacOS/Google Chrome}"
[ -x "$chrome" ] || { echo "error: set CHROME to a Chrome or Chromium executable." >&2; exit 1; }
for scale in 1 2; do
    suffix=""
    [ "$scale" = 2 ] && suffix="@2x"
    "$chrome" --headless=new --disable-gpu --hide-scrollbars --force-device-scale-factor="$scale" \
        --window-size=640,400 --screenshot="$PWD/scripts/dmg/background$suffix.png" "file://$PWD/scripts/dmg/background.html" > /dev/null 2>&1
done
echo "Wrote scripts/dmg/background.png and background@2x.png"
