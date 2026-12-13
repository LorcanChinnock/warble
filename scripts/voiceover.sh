#!/bin/bash
set -u
cd "$(dirname "$0")/.."

if [ "${GITHUB_ACTIONS:-}" != true ]; then
    echo "This changes protected VoiceOver settings, so it only runs on a GitHub runner, which is thrown away afterwards."
    exit 1
fi

app=${1:-build/DerivedData/Build/Products/Debug/WarbleDev.app}
out=${VOICEOVER_OUTPUT:-build/voiceover}
mkdir -p "$out"

ask() { perl -e 'alarm 15; exec @ARGV' osascript -e "$1" 2>&1; }
vo() { ask "tell application \"VoiceOver\" to $1" >/dev/null; sleep "${2:-1}"; }
command() { vo "tell commander to perform command \"$1\"" "${2:-1}"; }
under() { ask 'tell application "VoiceOver" to return text under cursor of vo cursor'; }
said() { ask 'tell application "VoiceOver" to return content of last phrase'; }
key() { ask "tell application \"System Events\" to key code $1" >/dev/null; sleep "${2:-1}"; }
note() { echo "$1 | under: $(under) | said: $(said)" | tee -a "$out/transcript.txt"; }

db="$HOME/Library/Application Support/com.apple.TCC/TCC.db"
for client in /opt/hca/hosted-compute-agent /usr/local/opt/runner/provisioner/provisioner /bin/bash /usr/bin/osascript; do
    sqlite3 "$db" "insert or replace into access (service, client, client_type, auth_value, auth_reason, auth_version, indirect_object_identifier_type, indirect_object_identifier) values ('kTCCServiceAppleEvents', '$client', 1, 2, 3, 1, 0, 'com.apple.VoiceOver')"
done
sudo sh -c 'printf a > /private/var/db/Accessibility/.VoiceOverAppleScriptEnabled'
defaults write com.apple.VoiceOver4/default SCREnableAppleScript -bool true
defaults write com.apple.VoiceOverTraining doNotShowSplashScreen -bool true
defaults write com.apple.HIToolbox AppleDictationAutoEnable -bool false

"$app/Contents/MacOS/WarbleDev" -notchPreviewState resting &
sleep 6
(/System/Library/CoreServices/VoiceOver.app/Contents/MacOS/VoiceOverStarter &) 2>/dev/null
sleep 8
note "start"
screencapture -x "$out/1-start.png"

command "go to status menus"
note "status menus"
for step in 1 2 3 4 5 6; do
    case "$(under)" in *Warble*) break ;; esac
    command "move right"
    note "status $step"
done
command "perform action for item" 2
note "menu open"
screencapture -x "$out/2-menu.png"
command "move down"
note "menu down"
case "$(under)" in *"Open the Notch"*) ;; *) command "move up"; note "menu up" ;; esac
command "perform action for item" 3
note "card opened"
screencapture -x "$out/3-card.png"
for step in $(seq 1 18); do
    command "move right"
    note "right $step"
done
screencapture -x "$out/4-end.png"
key 53 2
note "after escape"
screencapture -x "$out/5-closed.png"
/usr/bin/log show --last 5m --style compact --predicate 'subsystem == "dev.lorcan.Warble.dev" AND category == "notch"' | grep "Notch " | tee "$out/notch.log"
