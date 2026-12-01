#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

release=/Applications/Warble.app
legacy=/Applications/WarbleDev.app
debug_app=build/DerivedData/Build/Products/Debug/WarbleDev.app
state="/tmp/warble-dev-$(id -u)"
marker="$state/release-was-running"

gone() {
    i=0
    while pgrep -x "$1" >/dev/null; do
        [ "$i" -ge "$2" ] && return 1
        i=$((i + 1))
        sleep 0.1
    done
}

quit() {
    pgrep -x "$1" >/dev/null || return 0
    debugged=0
    for pid in $(pgrep -x "$1"); do
        parent=$(ps -o ppid= -p "$pid" | tr -d ' ')
        case "$(ps -o comm= -p "$parent" 2>/dev/null)" in
            */debugserver) kill "$parent" 2>/dev/null && debugged=1 ;;
        esac
    done
    [ "$debugged" = 1 ] && gone "$1" 20 && return 0
    pkill -x "$1" || true
    gone "$1" 30 && return 0
    pkill -9 -x "$1" || true
    gone "$1" 50 && return 0
    echo "error: $1 is still running; quit it in Activity Monitor." >&2
    exit 1
}

prepare() {
    if pgrep -x Warble >/dev/null; then
        mkdir -p "$state"
        touch "$marker"
        quit Warble
        echo "Quit the installed Warble; scripts/dev.sh stop reopens it."
    fi
    if pgrep -x WarbleDev >/dev/null; then
        quit WarbleDev
        echo "Quit the WarbleDev that was already running."
    fi
    if [ -d "$legacy" ]; then
        rm -rf "$legacy"
        echo "Removed $legacy, left by an older make run."
    fi
}

stop() {
    quit WarbleDev
    pkill -f 'WarbleDev\.app/Contents/Resources/.*mediaremote-adapter' 2>/dev/null || true
    if [ -f "$marker" ]; then
        rm -f "$marker"
        if [ -d "$release" ]; then
            open "$release"
            echo "Stopped WarbleDev and reopened Warble."
            return
        fi
    fi
    echo "Stopped WarbleDev."
}

status() {
    found=0
    for name in WarbleDev Warble; do
        for pid in $(pgrep -x "$name"); do
            found=1
            echo "$name (pid $pid): $(ps -o comm= -p "$pid")"
        done
    done
    [ "$found" = 1 ] || echo "Neither WarbleDev nor Warble is running."
    [ -f "$marker" ] && echo "The installed Warble was quit for WarbleDev; scripts/dev.sh stop reopens it."
    return 0
}

command="${1:-}"
[ $# -gt 0 ] && shift
case "$command" in
    prepare) prepare ;;
    run)
        scripts/xcodebuild.sh -scheme Warble -configuration Debug -destination "platform=macOS,arch=$(uname -m)" -quiet build
        prepare
        if [ $# -gt 0 ]; then open "$debug_app" --args "$@"; else open "$debug_app"; fi
        echo "Running $debug_app. Stop it with make stop."
        ;;
    stop) stop ;;
    status) status ;;
    *)
        cat >&2 <<'USAGE'
Usage: scripts/dev.sh prepare            quit every WarbleDev and the release, before a launch
       scripts/dev.sh run [app arguments] build Debug as Xcode's Run does, then launch it, e.g. -notchPreviewState resting
       scripts/dev.sh stop               quit WarbleDev and reopen the release if prepare quit it
       scripts/dev.sh status             show which copies of WarbleDev and Warble are running
USAGE
        exit 2
        ;;
esac
