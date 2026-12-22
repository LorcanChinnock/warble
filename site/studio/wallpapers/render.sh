#!/bin/sh
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
out="$1"
size="${2:-2400}"
height=$((size * 5 / 8))
mkdir -p "$out"
work="$(mktemp -d)"
chrome="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
draw() {
    "$chrome" --headless=new --hide-scrollbars --user-data-dir="$work/$1" --window-size="$size,$height" --screenshot="$work/$1.png" --virtual-time-budget=3000 "file://$here/silk.html?w=$size&h=$height&$2" >/dev/null 2>&1
    cwebp -quiet -q 84 "$work/$1.png" -o "$out/$1.webp"
    cp "$work/$1.png" "$out/$1.png"
}
draw dusk "p=0a0d2e,2733c4,9a56e8,f486a6,ffd7a8&seed=2.1&scale=1.5&gloss=.22" &
draw sea "p=04222e,0a6b86,38b2c4,a9e4dc,f6f3d7&seed=5.7&scale=1.4&gloss=.25" &
draw ember "p=1a0508,8c1420,ee4a2c,ff9a4d,ffe3b8&seed=9.4&scale=1.5&gloss=.2" &
wait
draw moss "p=07170f,17573a,5da667,c5dc8c,fbf4cf&seed=12.2&scale=1.45&gloss=.18" &
draw violet "p=0d0724,40229a,8d62ee,d3a8f6,fff0f4&seed=17.9&scale=1.5&gloss=.26" &
draw ink "p=020203,0a0c12,1a1f2c,39435c,8e9ab4&seed=21.3&scale=1.35&gloss=.16" &
wait
draw pearl "p=b9c3d6,d9dfeb,f1eef2,fbeadf,ffffff&seed=3.3&scale=1.3&gloss=.10" &
draw rose "p=3a0b25,b02a68,f0719a,ffb8b0,fff1df&seed=26.6&scale=1.5&gloss=.2" &
wait
