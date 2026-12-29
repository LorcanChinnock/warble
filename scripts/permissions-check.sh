#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ ${GITHUB_ACTIONS:-} != true ]]; then
    print -u2 "error: this uses the app you use and answers macOS's own prompts, so it only runs on GitHub's throwaway runners."
    exit 1
fi

app=${1:-/Applications/Warble.app}
out=build/permissions
mkdir -p "$out"
out=${out:A}
plist() { /usr/libexec/PlistBuddy -c "Print :$1" "$app/Contents/Info.plist" }
bundle_id=$(plist CFBundleIdentifier)
executable=$(plist CFBundleExecutable)
started_at=$(date '+%Y-%m-%d %H:%M:%S')

wait_for() {
    local deadline=$((SECONDS + $1))
    shift
    while (( SECONDS < deadline )); do
        "$@" && return 0
        sleep 1
    done
    return 1
}

fail() {
    print -u2 "error: $1"
    exit 1
}

app_log() {
    /usr/bin/log show --info --style compact --start "$started_at" --predicate "$1" || true
}

logged() {
    app_log "subsystem == \"$bundle_id\"" | grep -cE "$1" >/dev/null
}

controls() {
    osascript -l JavaScript -e '
        function run(argv) {
            const process = Application("System Events").processes.byName(argv[0])
            const lines = []
            for (const window of process.windows()) {
                lines.push("window\t" + window.name())
                for (const element of window.entireContents()) {
                    const line = []
                    for (const read of [() => element.role(), () => element.attributes.byName("AXIdentifier").value(), () => element.name(), () => element.description(), () => element.value(), () => element.position().join(",")]) {
                        try { const found = read(); line.push(found === null || found === undefined ? "" : String(found)) } catch (error) { line.push("?") }
                    }
                    lines.push(line.join("\t"))
                }
            }
            return lines.join("\n")
        }' "$1"
}

windows() {
    osascript -l JavaScript -e '
        function run() {
            return Application("System Events").processes().map((process) => {
                try { return process.name() + "\t" + process.windows().length } catch (error) { return "?" }
            }).filter((line) => !/\t0$/.test(line)).join("\n")
        }'
}

login_items() {
    sudo sfltool dumpbtm 2>&1 | grep -iB8 -A12 "$bundle_id" || true
}

look() {
    local process name=$1
    shift
    screencapture -x "$out/$name.png" || true
    {
        print "== windows"
        windows 2>&1 || true
        for process in "$@"; do
            print "== $process"
            controls "$process" 2>&1 || true
        done
    } > "$out/$name.txt" 2>&1 || true
}

press_named() {
    osascript -l JavaScript -e '
        function run(argv) {
            const process = Application("System Events").processes.byName(argv[0])
            for (const window of process.windows()) {
                for (const element of window.entireContents()) {
                    try {
                        if (element.role() === "AXButton" && element.name() === argv[1]) {
                            element.actions.byName("AXPress").perform()
                            return "pressed " + argv[1]
                        }
                    } catch (error) {}
                }
            }
            throw new Error("no button named " + argv[1])
        }' "$@"
}

press_beside() {
    osascript -l JavaScript -e '
        function run(argv) {
            const process = Application("System Events").processes.byName(argv[0])
            for (const window of process.windows()) {
                const elements = window.entireContents()
                const read = (get) => { try { return get() } catch (error) { return undefined } }
                const label = elements.find((element) => [read(() => element.value()), read(() => element.name())].includes(argv[1]))
                if (!label) continue
                const top = label.position()[1]
                const beside = elements
                    .filter((element) => argv[2].split("|").includes(read(() => element.role())))
                    .map((element) => ({ element, away: Math.abs(element.position()[1] - top) }))
                    .sort((a, b) => a.away - b.away)[0]
                if (beside && beside.away < 40) {
                    beside.element.actions.byName("AXPress").perform()
                    return "pressed the control beside " + argv[1]
                }
            }
            throw new Error("nothing to press beside " + argv[1])
        }' "$@"
}

finish() {
    screencapture -x "$out/end.png" || true
    windows > "$out/end.txt" 2>&1 || true
    pkill -x "$executable" || true
    pkill -x Music || true
    app_log "subsystem == \"$bundle_id\" OR (process == \"tccd\" AND eventMessage CONTAINS \"$bundle_id\") OR (process == \"backgroundtaskmanagementd\" AND eventMessage CONTAINS[c] \"warble\")" > "$out/log.txt"
}
trap finish EXIT

user_databases() {
    if (( $(sw_vers -productVersion | cut -d . -f 1) < 27 )); then
        print -r -- "$HOME/Library/Application Support/com.apple.TCC/TCC.db"
    else
        sudo find /private/var/containers/Data/ProtectedSystem -path '*/Data/Library/Application Support/com.apple.TCC/TCC.db' -type f
    fi
}

music_permission() {
    local database
    for database in "${databases[@]}"; do
        sudo sqlite3 "$database" "SELECT auth_value, auth_reason, indirect_object_identifier, flags, last_modified FROM access WHERE service = 'kTCCServiceAppleEvents' AND client = '$bundle_id';"
    done
}

ask_music_again() {
    osascript -l JavaScript -e '
        ObjC.import("Foundation")
        $.NSDistributedNotificationCenter.defaultCenter.postNotificationNameObjectUserInfoDeliverImmediately("com.apple.Music.playerInfo", $(), $(), true)' >/dev/null
}

prompt_controls() {
    osascript -l JavaScript -e '
        function run() {
            const lines = []
            for (const name of ["UserNotificationCenter", "CoreServicesUIAgent"]) {
                try {
                    for (const window of Application("System Events").processes.byName(name).windows()) {
                        for (const element of window.entireContents()) {
                            try { lines.push([name, element.role(), element.name(), element.value()].join("\t")) } catch (error) {}
                        }
                    }
                } catch (error) {}
            }
            return lines.join("\n")
        }'
}

watch_prompt() {
    local tick
    for tick in {01..14}; do
        screencapture -x "$out/$1-$tick.png" || true
        { date '+%H:%M:%S'; music_permission; prompt_controls } >> "$out/$1.txt" 2>&1 || true
        sleep 0.5
    done
}

press_allow() {
    osascript -l JavaScript -e '
        function run() {
            const events = Application("System Events")
            for (let attempt = 0; attempt < 60; attempt++) {
                try {
                    for (const window of events.processes.byName("UserNotificationCenter").windows()) {
                        for (const button of window.buttons()) {
                            if (["Allow", "OK"].includes(button.name())) {
                                button.actions.byName("AXPress").perform()
                                return "pressed Allow"
                            }
                        }
                    }
                } catch (error) {}
                delay(0.1)
            }
            throw new Error("no Allow button")
        }'
}

scripts/ci-allow-ui-automation.sh
databases=("${(@f)$(user_databases)}")
defaults write "$bundle_id" SUHasLaunchedBefore -bool true
defaults write "$bundle_id" SUEnableAutomaticChecks -bool false
open "$app"
wait_for 30 logged 'Ready' || fail "$executable didn't start"
open -a Music
sleep 10
for _ in {1..120}; do
    pkill -f 'mediaremote-adapter.pl.* stream' || true
    logged 'Following Music and Spotify' && break
    sleep 1
done
watch_prompt a-unanswered
print "after leaving the first prompt: $(music_permission)"
ask_music_again
watch_prompt b-asked-again
print "after asking again: $(music_permission)"
tccutil reset AppleEvents "$bundle_id"
print "after a reset: $(music_permission)"
ask_music_again
press_allow || true
sleep 2
screencapture -x "$out/c-allowed.png"
print "after Allow: $(music_permission)"
ask_music_again
sleep 8
app_log "subsystem == \"$bundle_id\"" | grep 'Script failed' || true
