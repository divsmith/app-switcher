#!/bin/sh
# Builds build/App Switcher.app. Pass --install to copy it to /Applications and launch it.
set -eu
cd "$(dirname "$0")/.."

swift build -c release
app="build/App Switcher.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
cp "$(swift build -c release --show-bin-path)/AppSwitcher" "$app/Contents/MacOS/"
cp Support/Info.plist "$app/Contents/"
codesign --force --sign - "$app"
echo "Built $app"

if [ "${1:-}" = "--install" ]; then
    pkill -x AppSwitcher || true
    rm -rf "/Applications/App Switcher.app"
    cp -R "$app" /Applications/
    open "/Applications/App Switcher.app"
    echo "Installed and launched"
fi
