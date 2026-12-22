#!/bin/sh
set -eu
cd "$(dirname "$0")/.."

hits=$(grep -rnE 'NSHostingView\(rootView:|NSHostingController\(' Sources | grep -v 'Sources/Warble/Design/HostingView.swift' || true)
if [ -n "$hits" ]; then
    echo "Use NSView(hosting:) instead; a plain hosting view crashes when content changes under a visible window:"
    echo "$hits"
    exit 1
fi

hits=$(find Sources/WarbleModel Tests/WarbleModelTests -name '*.swift' -exec awk '
    /^(@testable )?import / && !/^(@testable )?import (Foundation|Synchronization|Testing|WarbleModel)$/ &&
        !(/^import CoreGraphics$/ && prev == "#if canImport(CoreGraphics)") { print FILENAME ":" FNR ": " $0 }
    { prev = $0 }' {} +)
if [ -n "$hits" ]; then
    echo "WarbleModel runs on Linux: import only Foundation, or CoreGraphics inside #if canImport(CoreGraphics). Apple-only code goes in WarbleCore:"
    echo "$hits"
    exit 1
fi

if command -v shellcheck > /dev/null; then
    shellcheck site/public/install.sh site/public/uninstall.sh scripts/test-install.sh scripts/test-uninstall.sh scripts/live-check.sh
fi

hits=$(grep -rnE 'onTapGesture\(count: *[2-9]' Sources || true)
if [ -n "$hits" ]; then
    echo "Don't pair onTapGesture(count: 2) with a single-tap gesture; every single click waits out the double-click interval (Shot #452). Use one onTapGesture and read NSApp.currentEvent?.clickCount:"
    echo "$hits"
    exit 1
fi

hits=$(grep -rnE 'monospacedSystemFont' Sources || true)
if [ -n "$hits" ]; then
    echo "Avoid NSFont.monospacedSystemFont; macOS 27 throws while drawing with this font once it has been released and is made again (shot#1639):"
    echo "$hits"
    exit 1
fi

hits=$(awk '/runs-on:.*macos/ && prev !~ /# macOS: / { print FILENAME ":" FNR ": " $0 } { prev = $0 }' .github/workflows/*.yml)
if [ -n "$hits" ]; then
    echo "Put a '# macOS: <reason>' comment above each macOS runs-on, saying why the job can't run on Linux:"
    echo "$hits"
    exit 1
fi

python3 scripts/comments-test.py
python3 scripts/comments.py --check

if command -v actionlint > /dev/null; then
    actionlint
fi
