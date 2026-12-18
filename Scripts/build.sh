#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=".build/Cat Mode.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" .build/CatMode.iconset
flags=(-module-cache-path .build/modules -target "$(uname -m)-apple-macos14.0")
plutil -lint Resources/Info.plist
cp Resources/Info.plist "$app/Contents/Info.plist"
xcrun swiftc "${flags[@]}" Sources/Artwork.swift Scripts/MakeIcon.swift -o .build/MakeIcon
.build/MakeIcon .build/CatMode.iconset
iconutil -c icns .build/CatMode.iconset -o "$app/Contents/Resources/CatMode.icns"
xcrun swiftc "${flags[@]}" -O -whole-module-optimization -module-name CatModeApp Sources/*.swift -o "$app/Contents/MacOS/CatMode"
codesign --force --sign - --options runtime --timestamp=none "$app"
codesign --verify --strict --verbose "$app"
echo "$PWD/$app"
