#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ ${GITHUB_ACTIONS:-} != true ]]; then
    print -u2 "error: this uses the app you use and answers macOS's own prompts, so it only runs on GitHub's throwaway runners."
    exit 1
fi

app=${1:-/Applications/Warble.app}
app=${app:A}
out=${PERMISSIONS_OUTPUT:-build/permissions}
mkdir -p "$out"
out=${out:A}
plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$app/Contents/Info.plist" }
bundle_id=$(plist CFBundleIdentifier)
executable=$(plist CFBundleExecutable)
started_at=$(date '+%Y-%m-%d %H:%M:%S')
passed=0
failed=0

wait_for() {
    local deadline=$((SECONDS + $1))
    shift
    while (( SECONDS < deadline )); do
        "$@" && return 0
        sleep 1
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
    screencapture -x "$out/$((passed + failed)).png" || true
}

app_log() {
    /usr/bin/log show --style compact --start "${1:-$started_at}" --predicate "subsystem == \"$bundle_id\"" || true
}

logged() {
    app_log | grep -c "$1" >/dev/null
}

control() {
    osascript -l JavaScript -e '
        function run(argv) {
            for (const window of Application("System Events").processes.byName(argv[0]).windows()) {
                for (const element of window.entireContents()) {
                    try {
                        if (element.role() === argv[1] && element.name() === argv[2]) {
                            if (argv[3] === "press") element.actions.byName("AXPress").perform()
                            return String(element.value())
                        }
                    } catch (error) {}
                }
            }
            throw new Error("no " + argv[1] + " named " + argv[2])
        }' "$executable" "$@"
}

switch_is() { [[ $(control AXCheckBox "Open at login" read 2>/dev/null) == "$1" ]] }

login_item() {
    sudo sfltool dumpbtm 2>/dev/null | awk -v id="$bundle_id" '/Disposition:/ { disposition = $0 } /^ *Identifier:/ && $NF ~ "^[0-9]+[.]" id "$" { print disposition }' | tail -1
}

macos_says() { [[ $(login_item) == *"[$1,"* ]] }

set_open_at_login() {
    control AXCheckBox "Open at login" press >/dev/null || return 1
    wait_for 10 switch_is "$1" || { print -u2 "the switch didn't change"; return 1 }
    wait_for 10 macos_says "$2" || { print -u2 "macOS has: $(login_item)"; return 1 }
}

user_databases() {
    if (( $(sw_vers -productVersion | cut -d . -f 1) < 27 )); then
        print -r -- "$HOME/Library/Application Support/com.apple.TCC/TCC.db"
    else
        sudo find /private/var/containers/Data/ProtectedSystem -path '*/Data/Library/Application Support/com.apple.TCC/TCC.db' -type f
    fi
}

music_is_allowed() {
    local database
    for database in "${databases[@]}"; do
        [[ $(sudo sqlite3 "$database" "SELECT auth_value FROM access WHERE service = 'kTCCServiceAppleEvents' AND client = '$bundle_id' AND indirect_object_identifier = 'com.apple.Music';") == 2 ]] && return 0
    done
    return 1
}

press_allow() {
    osascript -l JavaScript -e '
        function run(argv) {
            const process = Application("System Events").processes.byName("UserNotificationCenter")
            const deadline = Date.now() + Number(argv[1]) * 1000
            while (Date.now() < deadline) {
                try {
                    for (const window of process.windows()) {
                        const asks = window.staticTexts().some((text) => String(text.value()).includes(argv[0]) && String(text.value()).includes("Music"))
                        const allow = window.buttons().find((button) => button.name() === "Allow")
                        if (asks && allow) {
                            allow.actions.byName("AXPress").perform()
                            return "pressed Allow"
                        }
                    }
                } catch (error) {}
                delay(0.2)
            }
            throw new Error("macOS never asked")
        }' "$executable" "$1"
}

stop_the_adapter() {
    pkill -f 'mediaremote-adapter.pl.* stream' || true
    logged 'Following Music and Spotify'
}

allow_music() {
    local answer
    press_allow 200 &
    answer=$!
    wait_for 180 stop_the_adapter || { print -u2 "$executable never turned to AppleScript"; kill "$answer" 2>/dev/null; return 1 }
    ( sleep 20; kill "$answer" 2>/dev/null ) &
    wait "$answer" || { print -u2 "macOS never asked. $executable's log: $(app_log | grep 'Script failed' | tail -1)"; return 1 }
    wait_for 10 music_is_allowed || { print -u2 "macOS didn't record the permission"; return 1 }
}

reads_music() {
    local since
    music_is_allowed || return 1
    sleep 6
    since=$(date '+%Y-%m-%d %H:%M:%S')
    osascript -l JavaScript -e '
        ObjC.import("Foundation")
        $.NSDistributedNotificationCenter.defaultCenter.postNotificationNameObjectUserInfoDeliverImmediately("com.apple.Music.playerInfo", $(), $(), true)' >/dev/null
    sleep 8
    ! app_log "$since" | grep 'Script failed'
}

finish() {
    pkill -x "$executable" || true
    pkill -x Music || true
    app_log > "$out/log.txt"
}
trap finish EXIT

scripts/ci-allow-ui-automation.sh
databases=("${(@f)$(user_databases)}")
defaults write "$bundle_id" SUHasLaunchedBefore -bool true
defaults write "$bundle_id" SUEnableAutomaticChecks -bool false
open "$app"
wait_for 30 logged 'Ready' || { print -u2 "error: $executable didn't start"; exit 1 }
open "$app"
wait_for 20 control AXButton General press >/dev/null 2>&1 || { print -u2 "error: Settings didn't open"; exit 1 }
wait_for 20 switch_is 0 || { print -u2 "error: Open at login isn't there, or is already on"; exit 1 }

journey "Open at login turns on, and macOS lists it" set_open_at_login 1 enabled
journey "Open at login turns off again" set_open_at_login 0 disabled

open -a Music
sleep 10
journey "macOS asks before $executable controls Music, and Allow is kept" allow_music
journey "$executable reads Music without an error" reads_music

print "$passed passed, $failed failed"
(( failed == 0 ))
