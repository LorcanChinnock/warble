#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
work="$1"
laptop=site/src/art/laptop
walls=site/src/art/walls
mkdir -p "$laptop" "$walls"
render() { /Applications/Blender.app/Contents/MacOS/Blender -b -noaudio --factory-startup -P site/studio/scene.py -- "$@" 2>&1 | grep -E "Error|Traceback" || true; }
for shot in macro macrolight; do
    render "$shot" "$work/$shot.png" 2880 1800 40 "$work/ember.png"
    cwebp -quiet -q 86 -alpha_q 90 "$work/$shot.png" -o "$laptop/$shot.webp"
done
cp "$work/macro.json" "$laptop/macro.json"
for shot in whole wholelight; do
    render "$shot" "$work/$shot.png" 2400 2100 32 "$work/ember.png"
done
python3 site/studio/trim.py "$work" "$laptop" whole wholelight
for wall in dusk sea ember moss violet ink pearl rose; do cp "$work/$wall.webp" "$walls/$wall.webp"; done
