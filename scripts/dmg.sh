#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

app="${1:?usage: scripts/dmg.sh path/to/App.app}"
name="$(basename "$app" .app)"
dmg="$(dirname "$app")/$name.dmg"
venv=build/dmgbuild

python3 -c 'import sys; sys.exit(sys.version_info < (3, 11))' || { echo "error: dmgbuild needs Python 3.11 or later as python3." >&2; exit 1; }
if ! cmp -s scripts/dmg/requirements.txt "$venv/requirements.txt" 2>/dev/null; then
    rm -rf "$venv"
    python3 -m venv "$venv"
    "$venv/bin/pip" install --quiet --disable-pip-version-check --require-hashes -r scripts/dmg/requirements.txt
    cp scripts/dmg/requirements.txt "$venv/requirements.txt"
fi

rm -f "$dmg"
"$venv/bin/dmgbuild" -s scripts/dmg/settings.py -D app="$app" -D background=scripts/dmg/background.png "$name" "$dmg"

identity="${WARBLE_SIGN_IDENTITY:-}"
if [ -n "$identity" ] && [ "$identity" != "-" ]; then
    flags=()
    case "$identity" in
        "Developer ID Application: "*) flags=(--timestamp) ;;
    esac
    codesign --force --sign "$identity" ${flags[@]+"${flags[@]}"} "$dmg"
    codesign --verify --strict "$dmg"
fi
echo "Wrote $dmg"
