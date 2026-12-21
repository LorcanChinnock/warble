#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."
name="$1"
shift
player="$1"
shift
takes="${WARBLE_TAKES:-$HOME/Movies/warble-site-takes}"
mkdir -p "$takes"
muted=$(osascript -e 'output muted of (get volume settings)')
volume=$(osascript -e 'output volume of (get volume settings)')
restore() {
    pkill -x WarbleDemo || true
    pkill -x backdrop || true
    osascript -e "set volume output volume $volume" -e "set volume output muted $muted"
}
trap restore EXIT
osascript -e 'set volume output volume 45 without output muted'
build/backdrop &
[ "$player" = none ] || open docs/demo/build/WarbleDemo.app --args $player
sleep 3
build/record "site/studio/takes/$name.txt" "$takes/$name.mov" "$@"
