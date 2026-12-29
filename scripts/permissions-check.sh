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

scripts/ci-allow-ui-automation.sh
defaults write "$bundle_id" SUHasLaunchedBefore -bool true
login_items > "$out/login-before.txt"
open "$app"
wait_for 30 logged 'Ready' || fail "$executable didn't start"
open "$app"
sleep 4
look 1-settings "$executable"
press_named "$executable" General || true
sleep 3
look 2-general "$executable"
press_beside "$executable" "Open at login" "AXCheckBox|AXSwitch" || true
sleep 5
look 3-login-on "$executable" UserNotificationCenter NotificationCenter
login_items > "$out/login-on.txt"
press_beside "$executable" "Open at login" "AXCheckBox|AXSwitch" || true
sleep 5
login_items > "$out/login-off.txt"
look 4-login-off "$executable"

open -a Music
sleep 10
look 5-music Music
for _ in {1..90}; do
    pkill -f 'mediaremote-adapter.pl.* stream' || true
    logged 'following Music and Spotify' && break
    sleep 1
done
sleep 8
look 6-prompt UserNotificationCenter CoreServicesUIAgent universalAccessAuthWarn SecurityAgent
