#!/bin/bash
set -euo pipefail

EVERYTHING=0
HOME_DIR="${WARBLE_UNINSTALL_HOME:-$HOME}"
TESTING=0
[ -n "${WARBLE_UNINSTALL_HOME:-}" ] && TESTING=1
ID="dev.lorcan.Warble"

say() { printf '%s\n' "$*"; }
fail() { printf 'Warble was not removed: %s\n' "$*" >&2; exit 1; }

find_app() {
    local dir
    for dir in "${WARBLE_UNINSTALL_APPS:-/Applications}" "$HOME_DIR/Applications"; do
        if [ -d "$dir/Warble.app" ]; then
            printf '%s\n' "$dir/Warble.app"
            return 0
        fi
    done
    return 1
}

main() {
    for arg in "$@"; do
        case "$arg" in
            --everything) EVERYTHING=1 ;;
            *) fail "unknown option $arg" ;;
        esac
    done
    [ "$(uname -s)" = "Darwin" ] || fail "Warble only runs on a Mac."

    app=""
    app="$(find_app)" || true

    if [ -n "$app" ] && [ "$TESTING" = 0 ] && pgrep -x Warble > /dev/null 2>&1; then
        say "Quitting Warble..."
        osascript -e "tell application id \"$ID\" to quit" > /dev/null 2>&1 || true
        for _ in 1 2 3 4 5 6 7 8 9 10; do
            pgrep -x Warble > /dev/null 2>&1 || break
            sleep 0.5
        done
    fi

    if [ "$EVERYTHING" = 1 ]; then
        if [ "$TESTING" = 0 ]; then
            tccutil reset All "$ID" > /dev/null 2>&1 || say "Couldn't clear Warble's permissions. Remove Warble in System Settings › Privacy & Security › Automation."
            defaults delete "$ID" > /dev/null 2>&1 || true
        fi
        rm -f "$HOME_DIR/Library/Preferences/$ID.plist" "$HOME_DIR/Library/HTTPStorages/$ID.binarycookies"
        rm -rf "$HOME_DIR/Library/Application Support/$ID" "$HOME_DIR/Library/Caches/$ID" "$HOME_DIR/Library/HTTPStorages/$ID"
        say "Removed Warble's settings, permissions and cache."
    fi

    if [ -n "$app" ]; then
        trash="$HOME_DIR/.Trash"
        mkdir -p "$trash"
        name="Warble.app"
        [ -e "$trash/$name" ] && name="Warble $(date +%H.%M.%S).app"
        mv "$app" "$trash/$name" || fail "couldn't move $app to the Trash."
        say "Moved Warble to the Trash."
    else
        say "Warble.app isn't in Applications, so there was no app to remove."
    fi

    if [ "$EVERYTHING" = 0 ]; then
        say "Kept your settings and permissions. Run again with --everything to remove them too."
    fi
    say "If Warble was set to open at login, remove it in System Settings › General › Login Items & Extensions."
}

main "$@"
