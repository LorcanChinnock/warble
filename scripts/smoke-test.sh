#!/bin/sh
set -eu

app=${1:-build/WarbleDev.app}
name=$(basename "$app" .app)
seconds=${SMOKE_TEST_SECONDS:-8}
player=${SMOKE_TEST_PLAYER:-}
song_seconds=${SMOKE_TEST_SONG_SECONDS:-30}
reports="$HOME/Library/Logs/DiagnosticReports"

[ -x "$app/Contents/MacOS/$name" ] || { echo "No executable at $app/Contents/MacOS/$name"; exit 1; }
if pgrep -x "$name" >/dev/null; then
    echo "$name is already running; quit it first."
    exit 1
fi

started=$(mktemp)
player_name=""
trap 'rm -f "$started"; pkill -x "$name" 2>/dev/null || true; [ -z "$player_name" ] || pkill -x "$player_name" 2>/dev/null || true' EXIT

if [ -n "$player" ]; then
    player_name=$(basename "$player" .app)
    open "$player"
fi

"$app/Contents/MacOS/$name" &
pid=$!
sleep "$seconds"

if ! kill -0 "$pid" 2>/dev/null; then
    status=0
    wait "$pid" || status=$?
    echo "$name exited with status $status within ${seconds}s."
    sleep 5
    for report in "$reports/$name"*.ips; do
        [ -f "$report" ] && [ "$report" -nt "$started" ] && echo "Crash report: $report"
    done
    exit 1
fi

for report in "$reports/$name"*.ips; do
    if [ -f "$report" ] && [ "$report" -nt "$started" ]; then
        echo "$name left a crash report: $report"
        exit 1
    fi
done

if [ -n "$player" ]; then
    bundle_id=$(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist")
    log_of_app() {
        /usr/bin/log show --last 5m --style compact --predicate "subsystem == \"$bundle_id\" AND processID == $pid"
    }
    waited=0
    until log_of_app | grep "Playback shown" >/dev/null; do
        if [ "$waited" -ge "$song_seconds" ]; then
            echo "$name never showed the song $player_name is playing. Its now-playing log:"
            log_of_app | grep now-playing || true
            exit 1
        fi
        sleep 2
        waited=$((waited + 2))
    done
    echo "$name shows the song $player_name is playing."
fi

kill "$pid"
wait "$pid" 2>/dev/null || true
echo "$name stayed up for ${seconds}s with no crash report."
