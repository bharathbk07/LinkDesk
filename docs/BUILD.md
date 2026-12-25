# Build and install

[Back to README](../README.md)

## Requirements

- Apple silicon Mac (arm64), macOS 14+; enough disk space for Homebrew dependencies and the build.
- Xcode Command Line Tools, Swift compiler and Homebrew under `/opt/homebrew`.
- Local Android platform-tools (ADB), scrcpy **5.1** Android server, Meson, Ninja, pkgconf, FFmpeg, SDL3 and libusb.

```sh
xcode-select --install   # Skip if already installed
brew install android-platform-tools scrcpy meson ninja pkgconf ffmpeg sdl3 libusb
git clone https://github.com/bharathbk07/LinkDesk.git
cd LinkDesk
```

## Matching scrcpy server

The vendored scrcpy client is v5.1. The unmodified server must be the same version. If the Homebrew scrcpy version is 5.1, the default server path is:

```text
/opt/homebrew/Cellar/scrcpy/5.1/share/scrcpy/scrcpy-server
```

If your installed version differs, download the matching server from the [official scrcpy v5.1 release](https://github.com/Genymobile/scrcpy/releases/tag/v5.1). Its published checksum is in the vendored [upstream build guide](../upstream/scrcpy-5.1/doc/build.md):

```sh
mkdir -p build/deps
curl --fail --location --output build/deps/scrcpy-server-v5.1 \
  https://github.com/Genymobile/scrcpy/releases/download/v5.1/scrcpy-server-v5.1
printf '%s  %s\n' \
  7adb82c9634e015df3b34d7eef44a2a0fde4cd2a5d302a886e438e47f15c1739 \
  build/deps/scrcpy-server-v5.1 | shasum -a 256 -c
LINKDESK_SERVER_PATH="$PWD/build/deps/scrcpy-server-v5.1" ./build.sh
```

Never substitute a different-version server. No Android SDK or companion APK is required to build the Mac app when using the prebuilt matching server.

## Compile and run

```sh
./build.sh
open build/LinkDesk.app
```

Use the override above instead of plain `./build.sh` if you downloaded the matching server yourself. The build compiles the patched native client with Meson/Ninja, compiles the SwiftUI app using swiftc and packages the helper, matching server, icon and upstream license. It then ad-hoc signs and verifies the bundle, and runs the logic and navigation self-tests.

The bundled Mac app uses Homebrew dynamic libraries, so keep its dependencies installed. This is not a notarized or self-contained commercial installer. Build and run only source you trust; do not disable Gatekeeper or Android Play Protect.

## Verify

```sh
codesign --verify --deep --strict build/LinkDesk.app
build/LinkDesk.app/Contents/MacOS/LinkDesk --self-test
build/LinkDesk.app/Contents/Resources/mirror/scrcpy --linkdesk-selftest
```

Move the verified `build/LinkDesk.app` to Applications using Finder if desired. Rebuild after dependency upgrades. If native build artifacts are stale, remove only generated `upstream/scrcpy-5.1/build-linkdesk` and rerun the build; do not delete the vendored source.

To uninstall, stop the session, quit LinkDesk and remove the app bundle via Finder. Disable debugging and revoke authorizations on Android as appropriate. Removing the app does not automatically remove Homebrew tools or ADB's keys.
