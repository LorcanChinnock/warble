#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")/.."
[[ ${GITHUB_ACTIONS:-} == true ]] || exit 1

app=${PWD}/build/DerivedData/Build/Products/Debug/WarbleDev.app
bundle_id=com.lorcanwashere.Warble.dev
started_at=$(date '+%Y-%m-%d %H:%M:%S')
mkdir -p build/prompt
app_log() { /usr/bin/log show --style compact --start "$started_at" --predicate "subsystem == \"$bundle_id\"" || true }

scripts/ci-allow-ui-automation.sh
tccutil reset AppleEvents "$bundle_id" || true
pkill -x Music || true
sleep 3
defaults write "$bundle_id" SUHasLaunchedBefore -bool true
open "$app"
open -a Music
sleep 10
osascript -l JavaScript -e '
    function run() {
        const process = Application("System Events").processes.byName("UserNotificationCenter")
        const allow = () => {
            try {
                for (const window of process.windows()) {
                    const button = window.buttons().find((each) => each.name() === "Allow")
                    if (button) return button
                }
            } catch (error) {}
        }
        const wait = (seconds, until) => {
            const end = Date.now() + seconds * 1000
            while (Date.now() < end) { if (until()) return true; delay(0.2) }
            return false
        }
        if (!wait(240, allow)) return "RESULT '"$1"': no prompt"
        const shown = Date.now()
        const closed = wait(150, () => !allow())
        const seconds = ((Date.now() - shown) / 1000).toFixed(1)
        if (closed) return "RESULT '"$1"': the prompt closed by itself after " + seconds + " seconds"
        allow().actions.byName("AXPress").perform()
        return "RESULT '"$1"': the prompt was still open after " + seconds + " seconds; pressed Allow"
    }' &
watcher=$!
for _ in {1..150}; do
    pkill -f 'mediaremote-adapter.pl.* stream' || true
    app_log | grep -c 'Following Music and Spotify' >/dev/null && break
    sleep 1
done
wait "$watcher"
screencapture -x build/prompt/end.png
sleep 8
app_log | grep -E 'Following Music|Script failed' | sed "s/^/RESULT $1: /" || true
pkill -x WarbleDev || true
