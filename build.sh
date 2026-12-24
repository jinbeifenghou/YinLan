#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
dest="$PWD/隐栏.app/Contents"
mkdir -p "$dest/MacOS" "$dest/Resources" .build/YinLan.iconset
swiftc Scripts/Icon.swift -o .build/icon
.build/icon
iconutil -c icns .build/YinLan.iconset -o "$dest/Resources/YinLan.icns"
cp Info.plist "$dest/"
for arch in arm64 x86_64; do
    swiftc -O -target "$arch-apple-macos13.0" Sources/*.swift -o ".build/$arch"
done
lipo -create .build/arm64 .build/x86_64 -output "$dest/MacOS/YinLan"
codesign --force --sign - "$dest/.."
codesign --verify --strict "$dest/.."
