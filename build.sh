#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH=/opt/homebrew/bin:$PATH
export PKG_CONFIG_PATH="/opt/homebrew/opt/ffmpeg/lib/pkgconfig:/opt/homebrew/opt/sdl3/lib/pkgconfig:/opt/homebrew/opt/libusb/lib/pkgconfig"
src=upstream/scrcpy-5.1
if [[ ! -f "$src/build-linkdesk/build.ninja" ]]; then
  (cd "$src"; meson setup build-linkdesk -Dcompile_server=false -Dportable=true --buildtype=release)
fi
ninja -C "$src/build-linkdesk" -j 4
"$src/build-linkdesk/app/scrcpy" --linkdesk-selftest
rm -rf build/LinkDesk.app/Contents/Helpers
mkdir -p build/LinkDesk.app/Contents/{MacOS,Resources/mirror}
cp Info.plist build/LinkDesk.app/Contents/
swiftc -swift-version 5 -O -parse-as-library -target arm64-apple-macos14.0 Sources/LinkDesk.swift -o build/LinkDesk.app/Contents/MacOS/LinkDesk
helpers=build/LinkDesk.app/Contents/Resources/mirror
cp "$src/build-linkdesk/app/scrcpy" "$helpers/scrcpy"
cp /opt/homebrew/Cellar/scrcpy/5.1/share/scrcpy/scrcpy-server "$helpers/"
cp "$src/app/data/"{scrcpy.png,disconnected.png} "$helpers/"
cp "$src/LICENSE" build/LinkDesk.app/Contents/Resources/LICENSE-scrcpy
if [[ -f "$src/NOTICE" ]]; then cp "$src/NOTICE" build/LinkDesk.app/Contents/Resources/NOTICE-scrcpy; fi
if [[ -f AppIcon.icns ]]; then cp AppIcon.icns build/LinkDesk.app/Contents/Resources/; fi
codesign --force --sign - "$helpers/scrcpy"
codesign --force --sign - build/LinkDesk.app
codesign --verify --strict "$helpers/scrcpy"
codesign --verify --deep --strict build/LinkDesk.app
build/LinkDesk.app/Contents/MacOS/LinkDesk --self-test
"$helpers/scrcpy" --linkdesk-selftest
