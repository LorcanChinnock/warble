#!/bin/sh
set -eu
cd "$(dirname "$0")/../../.."
work="$PWD/build/albums"
mkdir -p "$work"
for shot in dunes arches ferry moons cherries; do
    [ -n "${WARBLE_KEEP_SCENES:-}" ] || /Applications/Blender.app/Contents/MacOS/Blender -b -noaudio --factory-startup -P site/studio/albums/scene.py -- "$shot" "$work/$shot.png" 1200 2>&1 | grep -E "Error|Traceback" || true
done
cp site/studio/albums/covers.html "$work/covers.html"
"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --headless=new --user-data-dir="$work/profile" --no-first-run --hide-scrollbars --allow-file-access-from-files --window-size=1200,10800 --virtual-time-budget=8000 --screenshot="$work/all.png" "file://$work/covers.html" 2>/dev/null
row=0
for name in copper-season vacancy undertow pale-rooms night-ferry hothouse after-eleven far-side sweet-enough; do
    ffmpeg -v error -y -i "$work/all.png" -vf "crop=1200:1200:0:$((row * 1200)),scale=600:600:flags=lanczos" -q:v 2 "$work/$name.jpg"
    row=$((row + 1))
done
