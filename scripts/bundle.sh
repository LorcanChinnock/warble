#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

args=(-scheme Warble -configuration Release -destination generic/platform=macOS ARCHS="arm64 x86_64")
name=WarbleDev
if [ "${WARBLE_RELEASE:-}" = 1 ]; then
    name=Warble
    args+=(-onlyUsePackageVersionsFromResolvedFile WARBLE_DISTRIBUTION=YES)
    identity="${WARBLE_SIGN_IDENTITY:-}"
    if [ -z "$identity" ] || [ "$identity" = "-" ] || ! security find-identity -p codesigning | grep -q "\"$identity\""; then
        echo "error: set WARBLE_SIGN_IDENTITY to the release signing identity; a release must not be signed ad hoc." >&2
        exit 1
    fi
    case "$identity" in
        "Developer ID Application: "*) args+=(OTHER_CODE_SIGN_FLAGS="--timestamp --options runtime") ;;
    esac
fi

adapter_src=Vendor/mediaremote-adapter
case "$(git submodule status "$adapter_src")" in
    -*)
        echo "error: $adapter_src is empty; run git submodule update --init." >&2
        exit 1
        ;;
    +*)
        if [ "${WARBLE_RELEASE:-}" = 1 ]; then
            echo "error: $adapter_src isn't at the commit Warble pins; run git submodule update." >&2
            exit 1
        fi
        echo "warning: $adapter_src isn't at the commit Warble pins; building it as it is." >&2
        ;;
esac

build_number="$(git rev-list --count HEAD 2>/dev/null || echo 1)"
archive="build/$name.xcarchive"
app="build/$name.app"

rm -rf "$archive" "$app"
scripts/xcodebuild.sh "${args[@]}" CURRENT_PROJECT_VERSION="$build_number" -archivePath "$archive" -quiet archive
ditto "$archive/Products/Applications/$name.app" "$app"
codesign --verify --deep --strict "$app"
version="$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$app/Contents/Info.plist")"
echo "Built $app $version ($build_number) for $(lipo -archs "$app/Contents/MacOS/$name")"
