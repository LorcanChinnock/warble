#!/bin/bash
set -u
cd "$(dirname "$0")/.." || exit 1

if [ "${GITHUB_ACTIONS:-}" != true ]; then
    echo "This changes protected VoiceOver settings, so it only runs on a GitHub runner, which is thrown away afterwards."
    exit 1
fi

app=${1:-build/DerivedData/Build/Products/Debug/WarbleDev.app}
out=${VOICEOVER_OUTPUT:-build/voiceover}
transcript="$out/transcript.txt"
failures=0
mkdir -p "$out"

ask() { perl -e 'alarm 15; exec @ARGV' osascript -e "$1" 2>&1; }
between_items='missing value'
item_now() { ask 'tell application "VoiceOver" to return text under cursor of vo cursor'; }
under() {
    local heard tries=0
    heard=$(item_now)
    while [ "$heard" = "$between_items" ] && [ "$tries" -lt 8 ]; do
        sleep 0.25
        heard=$(item_now)
        tries=$((tries + 1))
    done
    printf '%s\n' "$heard"
}
said() { ask 'tell application "VoiceOver" to return content of last phrase'; }
help_hint='You are currently on'
menu_item() {
    local phrase
    phrase=$(said)
    case "$phrase" in
    "$help_hint"*) under ;;
    *) printf '%s\n' "$phrase" ;;
    esac
}
snapshot() { printf '%s|%s' "$(under)" "$(said)"; }
await() {
    local deadline=$((SECONDS + $1 + 1))
    shift
    until "$@"; do
        [ "$SECONDS" -lt "$deadline" ] || return 1
        sleep 0.2
    done
}
changed_from() { [ "$(snapshot)" != "$1" ]; }
press() {
    local modifiers="" before
    [ -z "${2:-}" ] || modifiers=" using {$2}"
    before=$(snapshot)
    ask "tell application \"System Events\" to key code $1$modifiers" >/dev/null
    await "${3:-1}" changed_from "$before"
}
vo_keys='control down, option down'
right() { press 124 "$vo_keys"; }
left() { press 123 "$vo_keys"; }
activate() { press 49 "$vo_keys" 2; }
into() { press 125 "$vo_keys, shift down" 2; }
out_of() { press 126 "$vo_keys, shift down" 2; }
picture() { screencapture -x "$out/$1.png"; }
tell() { echo "$1" | tee -a "$transcript"; }

expect() {
    if printf '%s' "$2" | grep -qE "$3"; then
        tell "ok    $1: $2"
    else
        tell "FAIL  $1: heard \"$2\", expected $3"
        failures=$((failures + 1))
    fi
}

card_controls=('Open the app' 'Position slider' 'Shuffle button' 'Previous track' '(Pause|Play) button'
    'Next track' 'Repeat button' '(Mute|Unmute) button' 'Volume slider' 'Output pop up')

index_of() {
    local i
    for i in "${!card_controls[@]}"; do
        if printf '%s' "$1" | grep -qE "${card_controls[$i]}"; then
            echo "$i"
            return
        fi
    done
    return 1
}

find_control() {
    local from to move step here previous
    if from=$(index_of "$(under)") && to=$(index_of "$1"); then
        for ((step = from; step < to; step++)); do right; done
        for ((step = from; step > to; step--)); do left; done
    fi
    for move in left right; do
        previous=""
        for step in $(seq 1 12); do
            here=$(under)
            printf '%s' "$here" | grep -qE "$1" && return
            [ "$here" != "$previous" ] || break
            previous=$here
            "$move"
        done
    done
}

finder='icon view|status bar|Folder'

notch_state() {
    /usr/bin/log show --last 25m --style compact --predicate 'subsystem == "dev.lorcan.Warble.dev" AND category == "notch"' \
        | grep -oE 'Notch (resting|expanded|hidden|empty)' | tail -1
}

allow_scripting() {
    local db="$HOME/Library/Application Support/com.apple.TCC/TCC.db" client
    for client in /opt/hca/hosted-compute-agent /usr/local/opt/runner/provisioner/provisioner /bin/bash /usr/bin/osascript; do
        sqlite3 "$db" "insert or replace into access (service, client, client_type, auth_value, auth_reason, auth_version, indirect_object_identifier_type, indirect_object_identifier) values ('kTCCServiceAppleEvents', '$client', 1, 2, 3, 1, 0, 'com.apple.VoiceOver')"
    done
    sudo sh -c 'printf a > /private/var/db/Accessibility/.VoiceOverAppleScriptEnabled'
    defaults write com.apple.VoiceOver4/default SCREnableAppleScript -bool true
    defaults write com.apple.VoiceOverTraining doNotShowSplashScreen -bool true
    defaults write com.apple.HIToolbox AppleDictationAutoEnable -bool false
}

voiceover_answers() { ask 'tell application "VoiceOver" to return text under cursor of vo cursor' >/dev/null; }
on_finder() { under | grep -qE "$finder"; }
notch_is() { [ "$(notch_state)" = "$1" ]; }

start() {
    defaults write dev.lorcan.Warble.dev SUHasLaunchedBefore -bool true
    (/System/Library/CoreServices/VoiceOver.app/Contents/MacOS/VoiceOverStarter &) 2>/dev/null
    await 20 voiceover_answers
    ask 'tell application "Finder" to open home' >/dev/null
    ask 'tell application "Finder" to activate' >/dev/null
    await 5 on_finder
    press 124
    expect "VoiceOver before Warble opens" "$(under)" "$finder"
    "$app/Contents/MacOS/WarbleDev" -notchPreviewState resting 2>/dev/null &
    await 15 notch_is resting
    sleep 1
    expect "VoiceOver once the notch has appeared" "$(under)" "$finder"
}

allow_scripting
start

ask 'tell application "System Events" to tell process "WarbleDev" to click menu bar item 1 of menu bar (count of menu bars)' >/dev/null
sleep 2
press 125
expect "menu's first item" "$(menu_item)" 'Open the Notch'
picture 1-menu
press 36 "" 4
await 6 notch_is expanded
expect "notch after choosing it" "$(notch_state)" expanded
expect "first thing read" "$(under)" 'Now playing: Preview track .* by Preview artist'
picture 2-card

for control in 'Open the app.* button' 'of 4:00 Position slider' 'Shuffle button' 'Previous track button' '(Pause|Play) button' \
    'Next track button' 'Repeat button' '(Mute|Unmute) button' 'percent Volume slider' 'Output pop up button'; do
    right
    expect "next control" "$(under)" "$control"
done
picture 3-last-control

find_control 'Pause button'
activate
expect "pause pressed" "$(under)" 'Play button'
find_control 'Shuffle button'
activate
expect "shuffle pressed" "$(under)" 'On Shuffle button'
find_control 'Mute button'
activate
expect "mute pressed" "$(under)" 'Unmute button'
activate

move_slider() {
    local before lower higher
    find_control "$1 slider"
    before=$(under)
    into
    left
    left
    lower=$(under)
    right
    higher=$(under)
    out_of
    tell "$1 slider: $before, two steps left: $lower, one step right: $higher"
    if [ "$before" = "$lower" ] || [ "$lower" = "$higher" ]; then
        tell "FAIL  the $1 slider didn't move"
        failures=$((failures + 1))
    fi
}
move_slider Position
move_slider Volume
picture 4-sliders

find_control 'Output pop up button'
activate
expect "output pressed" "$(said)" 'menu \([0-9]+ items?\)|currently in a menu'
picture 5-output
press 53
expect "notch after closing the output menu" "$(notch_state)" expanded

press 53 "" 3
await 6 notch_is resting
expect "notch after Esc" "$(notch_state)" resting
front=$(ask 'tell application "System Events" to return name of first process whose frontmost is true')
expect "app in front after Esc" "$front" Finder
expect "VoiceOver after Esc" "$(under)" "$finder"
picture 6-closed

ask 'tell application "VoiceOver" to tell commander to perform command "open window chooser"' >/dev/null
sleep 2
press 125
expect "window chooser" "$(menu_item)" 'from WarbleDev'
press 36 "" 2
into
press 49 "$vo_keys, command down" 2
press 125
expect "action on the closed notch" "$(menu_item)" 'Open the Notch'
picture 7-action
press 36 "" 4
await 6 notch_is expanded
expect "notch after the action" "$(notch_state)" expanded
picture 8-reopened

tell "$failures failed."
[ "$failures" = 0 ]
