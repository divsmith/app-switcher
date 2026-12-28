#!/bin/sh
# Runs the unit tests. Command Line Tools ships Swift Testing outside the default search paths.
set -eu
cd "$(dirname "$0")/.."
dev="$(xcode-select -p)/Library/Developer"
if [ -d "$dev/Frameworks/Testing.framework" ]; then
    exec swift test \
        -Xswiftc -F -Xswiftc "$dev/Frameworks" \
        -Xlinker -F -Xlinker "$dev/Frameworks" \
        -Xlinker -rpath -Xlinker "$dev/Frameworks" \
        -Xlinker -rpath -Xlinker "$dev/usr/lib" "$@"
fi
exec swift test "$@"
