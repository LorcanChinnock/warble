#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

built=${1:-}
app=${built:-build/DerivedData/Build/Products/Debug/WarbleDev.app}
[[ -n $built ]] || make build >/dev/null
if [[ ! -d $app ]]; then
    print -u2 "error: there is no app at $app"
    exit 1
fi
app=${app:A}
plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$app/Contents/Info.plist" }
executable=$(plist CFBundleExecutable)
subsystem=$(plist CFBundleIdentifier)
if [[ $executable != WarbleDev && ${GITHUB_ACTIONS:-} != true ]]; then
    print -u2 "error: $executable is the app you use, so its tests only run on GitHub's throwaway runners."
    exit 1
fi
resources=$app/Contents/Resources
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
        function run(argv) {
            const process = Application("System Events").processes.byName(argv[0])
            const found = []
            for (const window of process.windows()) {
                for (const element of window.entireContents()) {
                    let line = ""
                    try { line = element.role() } catch (error) {}
                    try { line += "\t" + (element.attributes.byName("AXIdentifier").value() || "") } catch (error) { line += "\t" }
                    try { line += "\t" + (element.value() || "") } catch (error) { line += "\t" }
                    found.push(line)
                }
            }
            return found.join("\n")
        }' "$executable" 2>/dev/null
}

card_shows() {
    card | cut -f3 | grep -qxF -- "$1"
}

has_button() {
    card | cut -f1,2 | grep -qxF -- "AXButton"$'\t'"$1"
}

press() {
    osascript -l JavaScript -e '
        function run(argv) {
            const process = Application("System Events").processes.byName(argv[1])
            for (const window of process.windows()) {
                for (const element of window.entireContents()) {
                    try {
                        if (element.role() === "AXButton" && element.attributes.byName("AXIdentifier").value() === argv[0]) {
                            element.actions.byName("AXPress").perform()
                            return "pressed"
                        }
                    } catch (error) {}
                }
            }
            throw new Error("no button showing " + argv[0])
        }' "$1" "$executable" >/dev/null
}

open_the_card() {
    osascript -e "tell application \"System Events\" to tell process \"$executable\"
        tell menu bar item 1 of menu bar (count of menu bars) to click
        delay 1
        click menu item \"Open the Notch\" of menu 1 of menu bar item 1 of menu bar (count of menu bars)
    end tell" >/dev/null
}

app_log() {
    /usr/bin/log show --style compact --last "$(( (SECONDS - started_at) / 60 + 2 ))m" --predicate "subsystem == \"$subsystem\"" || true
}

notch_expanded() {
    app_log | grep -oE 'Notch (resting|expanded|hidden|empty)' | tail -1 | grep -qx 'Notch expanded'
}

open_the_notch_shows_the_demos_song() {
    wait_for 30 player_has title "Paper Lanterns" || { print -u2 "the demo isn't playing Paper Lanterns: $(now_playing title)"; return 1 }
    wait_for 30 eval 'app_log | grep -q "Playback shown"' || { print -u2 "$executable never showed playback"; return 1 }
    open_the_card || return 1
    wait_for 10 notch_expanded || { print -u2 "the notch didn't open"; return 1 }
    wait_for 10 card_shows "From Slow Weather" || { print -u2 "the card shows: $(card | cut -f3 | grep . | tr '\n' '|')"; return 1 }
    has_button pause.fill
}

pause_pauses_the_player() {
    press pause.fill || return 1
    wait_for 10 player_has playing false || { print -u2 "the demo is still playing"; return 1 }
    wait_for 10 has_button play.fill
}

play_plays_it_again() {
    press play.fill || return 1
    wait_for 10 player_has playing true || { print -u2 "the demo is still paused"; return 1 }
    wait_for 10 has_button pause.fill
}

next_skips_to_the_next_song() {
    press forward.fill || return 1
    wait_for 10 player_has title "Low Tide Radio" || { print -u2 "the demo is on $(now_playing title)"; return 1 }
    wait_for 10 card_shows "From Harbour Lights"
}

logged_no_errors() {
    local entries errors
    entries=$(app_log)
    [[ $entries == *"Playback shown"* ]] || { print -u2 "the log showed none of $executable's messages"; return 1 }
    errors=$(print -r -- "$entries" | awk '$3 == "E" || $3 == "F"')
    [[ -z $errors ]] || { print -r -- "$errors"; return 1 }
}

left_no_crash_report() {
    [[ -z $(find "$reports" -name "$executable*" -mmin -$(( (SECONDS - started_at) / 60 + 1 )) 2>/dev/null) ]]
}

finish() {
    pkill -x WarbleDemo 2>/dev/null || true
    pkill -x "$executable" 2>/dev/null || true
    make stop >/dev/null 2>&1 || true
}
trap finish EXIT

docs/demo/build.sh >/dev/null
pkill -x WarbleDemo 2>/dev/null || true
scripts/dev.sh prepare >/dev/null
open "$app"
wait_for 20 pgrep -x "$executable" >/dev/null || { print -u2 "error: $executable didn't start"; exit 1; }
[[ -f $resources/mediaremote-adapter.pl ]] || { print -u2 "error: the adapter isn't in $resources"; exit 1; }
open "$demo" --args --track 1
sleep 3

journey "Open the Notch shows the song the demo player is playing" open_the_notch_shows_the_demos_song
journey "Pause pauses the player" pause_pauses_the_player
journey "Play plays it again" play_plays_it_again
journey "Next track skips to the next song" next_skips_to_the_next_song
journey "$executable logged no errors" logged_no_errors
journey "$executable left no crash report" left_no_crash_report

print "$passed passed, $failed failed"
if (( failed > 0 )); then
    print "$executable's log:"
    app_log | tail -100
fi
(( failed == 0 ))
