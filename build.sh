#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH=/opt/homebrew/bin:$PATH
export PKG_CONFIG_PATH="/opt/homebrew/opt/ffmpeg/lib/pkgconfig:/opt/homebrew/opt/sdl3/lib/pkgconfig:/opt/homebrew/opt/libusb/lib/pkgconfig"
src=upstream/scrcpy-5.1
server="${LINKDESK_SERVER_PATH:-/opt/homebrew/Cellar/scrcpy/5.1/share/scrcpy/scrcpy-server}"
if [[ ! -f "$server" ]]; then
  echo "Missing scrcpy 5.1 server. See docs/BUILD.md for the matching official server." >&2
  exit 1
fi
if [[ -n "${LINKDESK_SERVER_PATH:-}" ]]; then
  expected=7adb82c9634e015df3b34d7eef44a2a0fde4cd2a5d302a886e438e47f15c1739
  actual="$(shasum -a 256 "$server" | awk '{print $1}')"
  if [[ "$actual" != "$expected" ]]; then
    echo "scrcpy server checksum mismatch; use the official v5.1 server." >&2
    exit 1
  fi
fi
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
cp "$server" "$helpers/scrcpy-server"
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
