#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

subsystem=dev.lorcan.Warble.dev
resources=build/DerivedData/Build/Products/Debug/WarbleDev.app/Contents/Resources
demo=docs/demo/build/WarbleDemo.app
reports="$HOME/Library/Logs/DiagnosticReports"
started_at=$SECONDS
passed=0
failed=0

wait_for() {
    local seconds=$1
    shift
    local deadline=$((SECONDS + seconds))
    while (( SECONDS < deadline )); do
        "$@" && return 0
        sleep 0.5
    done
    return 1
}

journey() {
    local name=$1
    shift
    if "$@"; then
        print "pass  $name"
        passed=$((passed + 1))
    else
        print "FAIL  $name"
        failed=$((failed + 1))
    fi
}

now_playing() {
    local report
    report=$(/usr/bin/perl "$resources/mediaremote-adapter.pl" "$resources/MediaRemoteAdapter.framework" "$resources/MediaRemoteAdapterTestClient" get 2>/dev/null) || return 1
    osascript -l JavaScript -e 'function run(argv) { let o = JSON.parse(argv[0] || "null"); if (o && o.payload) o = o.payload; return o && o[argv[1]] !== undefined ? String(o[argv[1]]) : "" }' "$report" "$1"
}

player_has() {
    [[ $(now_playing "$1") == "$2" ]]
}

card() {
    osascript -l JavaScript -e '
        function run() {
            const process = Application("System Events").processes.byName("WarbleDev")
            const found = []
            for (const window of process.windows()) {
                for (const element of window.entireContents()) {
                    try { found.push(element.role() + "\t" + element.description()) } catch (error) {}
                }
            }
            return found.join("\n")
        }' 2>/dev/null
}

card_shows() {
    card | grep -qF -- "$1"
}

has_button() {
    card | grep -qxF -- "AXButton"$'\t'"$1"
}

press() {
    osascript -l JavaScript -e '
        function run(argv) {
            const process = Application("System Events").processes.byName("WarbleDev")
            for (const window of process.windows()) {
                for (const element of window.entireContents()) {
                    try {
                        if (element.role() === "AXButton" && element.description() === argv[0]) {
                            element.actions.byName("AXPress").perform()
                            return "pressed"
                        }
                    } catch (error) {}
                }
            }
            throw new Error("no button named " + argv[0])
        }' "$1" >/dev/null
}

open_the_card() {
    osascript -e 'tell application "System Events" to tell process "WarbleDev"
        tell menu bar item 1 of menu bar (count of menu bars) to click
        delay 1
        click menu item "Open the Notch" of menu 1 of menu bar item 1 of menu bar (count of menu bars)
    end tell' >/dev/null
}

warbledev_log() {
    /usr/bin/log show --style compact --last "$(( (SECONDS - started_at) / 60 + 2 ))m" --predicate "subsystem == \"$subsystem\"" || true
}

notch_expanded() {
    warbledev_log | grep -oE 'Notch (resting|expanded|hidden|empty)' | tail -1 | grep -qx 'Notch expanded'
}

shows_the_song_the_demo_plays() {
    wait_for 30 player_has title "Paper Lanterns" || { print -u2 "the demo isn't playing Paper Lanterns: $(now_playing title)"; return 1 }
    wait_for 30 eval 'warbledev_log | grep -q "Playback shown"' || return 1
    wait_for 10 card_shows "Now playing: Paper Lanterns by Juniper Hale"
}

open_the_notch_shows_the_controls() {
    open_the_card || return 1
    wait_for 10 notch_expanded || return 1
    wait_for 10 has_button "Pause"
}

pause_pauses_the_player() {
    press "Pause" || return 1
    wait_for 10 player_has playing false || { print -u2 "the demo is still playing"; return 1 }
    wait_for 10 has_button "Play"
}

play_plays_it_again() {
    press "Play" || return 1
    wait_for 10 player_has playing true || { print -u2 "the demo is still paused"; return 1 }
    wait_for 10 has_button "Pause"
}

next_skips_to_the_next_song() {
    press "Next track" || return 1
    wait_for 10 player_has title "Low Tide Radio" || { print -u2 "the demo is on $(now_playing title)"; return 1 }
    wait_for 10 card_shows "Now playing: Low Tide Radio by The Quiet Engines"
}

logged_no_errors() {
    local entries errors
    entries=$(warbledev_log)
    [[ $entries == *"Playback shown"* ]] || { print -u2 "the log showed none of WarbleDev's messages"; return 1 }
    errors=$(print -r -- "$entries" | awk '$3 == "E" || $3 == "F"')
    [[ -z $errors ]] || { print -r -- "$errors"; return 1 }
}

left_no_crash_report() {
    [[ -z $(find "$reports" -name 'WarbleDev*' -mmin -$(( (SECONDS - started_at) / 60 + 1 )) 2>/dev/null) ]]
}

finish() {
    pkill -x WarbleDemo 2>/dev/null || true
    make stop >/dev/null 2>&1 || true
}
trap finish EXIT

docs/demo/build.sh >/dev/null
pkill -x WarbleDemo 2>/dev/null || true
make run >/dev/null
wait_for 20 pgrep -x WarbleDev >/dev/null || { print -u2 "error: WarbleDev didn't start"; exit 1; }
[[ -f $resources/mediaremote-adapter.pl ]] || { print -u2 "error: the adapter isn't in $resources"; exit 1; }
open "$demo" --args --track 1
sleep 3

journey "WarbleDev shows the song the demo player is playing" shows_the_song_the_demo_plays
journey "Open the Notch shows the controls" open_the_notch_shows_the_controls
journey "Pause pauses the player" pause_pauses_the_player
journey "Play plays it again" play_plays_it_again
journey "Next track skips to the next song" next_skips_to_the_next_song
journey "WarbleDev logged no errors" logged_no_errors
journey "WarbleDev left no crash report" left_no_crash_report

print "$passed passed, $failed failed"
(( failed == 0 ))
