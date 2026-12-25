<p align="center">
  <img src="docs/assets/linkdesk-icon.png" alt="LinkDesk app icon" width="120">
</p>

<h1 align="center">LinkDesk</h1>
<p align="center"><strong>Your Android and Wear OS devices, on your Mac.</strong></p>
<p align="center">
  <img src="https://img.shields.io/badge/Version-0.4-1178b5" alt="Version 0.4">
  <img src="https://img.shields.io/badge/macOS-14%2B-222222" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Apple%20silicon-arm64-6e56cf" alt="Apple silicon">
  <img src="https://img.shields.io/badge/Connection-USB%20%7C%20Wi--Fi-168c80" alt="USB and Wi-Fi">
  <img src="https://img.shields.io/badge/Processing-local-22863a" alt="Local processing">
</p>

LinkDesk is a native SwiftUI macOS utility for viewing and optionally controlling Android phones and supported Wear OS watches on a trusted Mac. It combines Android Debug Bridge (ADB) with a customized scrcpy 5.1 client. No Android companion installation, account, cloud relay or subscription is required.

> **Important:** This edition requires USB or Wireless debugging. Only authorize a Mac you trust. Turn debugging off when finished. LinkDesk is an independent project, not Microsoft's Phone Link.

## At a glance

![LinkDesk dashboard and screen mirror schematic](docs/assets/overview.svg)

*Illustration of the v0.4 interface and navigation; not a live device screenshot.*

| Feature | Android phone | Wear OS watch |
| --- | --- | --- |
| Local USB mirroring | Supported | Device-dependent |
| Paired Wi-Fi mirroring | Supported on compatible Android | Experimental |
| Mouse and keyboard control | Optional | Device-dependent |
| Integrated Recents / Home / Back | When control is enabled | Device-dependent |
| Smooth trackpad scrolling | Optional | Disabled |
| Audio forwarding | Optional, subject to Android/app support | Disabled |
| Clipboard autosync | Optional with control | Disabled |
| Individual Downloads file transfers | Send / receive | Disabled |

## Quick start

### 1. Install prerequisites and build

Requires an Apple silicon Mac, macOS 14 or newer, Xcode Command Line Tools and Homebrew. Install these dependencies:

```sh
xcode-select --install
brew install android-platform-tools scrcpy meson ninja pkgconf ffmpeg sdl3 libusb
git clone https://github.com/bharathbk07/LinkDesk.git
cd LinkDesk
./build.sh
open build/LinkDesk.app
```

The build requires the **scrcpy 5.1 server**, not a newer server. If Homebrew installs a different version, see the [build guide](docs/BUILD.md#matching-scrcpy-server) for the official matching server and build instructions. LinkDesk is currently distributed as source; the local build is ad-hoc signed, not notarized.

### 2. Connect your Android phone

- **USB (recommended for initial setup):** enable Developer options and USB debugging, connect a data cable, unlock the phone and approve the debugging prompt.
- **Wireless:** enable Wireless debugging on the phone, open **Pair device with pairing code**, enter the displayed IP address, pairing port and six-digit code in LinkDesk. If the device doesn't appear, enter the distinct connection port shown on the main Wireless debugging screen.
- Press **Detect devices** or **Refresh**, then select the authorized device.

### 3. Start using LinkDesk

Choose quality and frame rate, then click **Start mirroring**. The default is view-only, audio off and clipboard autosync off. Enable **Allow mouse and keyboard control** before starting if you need input or navigation. Stop mirroring before changing devices or options. See the [complete user guide](docs/USER_GUIDE.md), including Galaxy Watch pairing.

## How it works

```mermaid
flowchart LR
    UI["LinkDesk SwiftUI dashboard"] -->|"discover, pair, select"| ADB["Local ADB"]
    UI -->|"launch selected device"| Client["Modified scrcpy client"]
    Client <-->|"local ADB tunnel · USB or paired Wi-Fi"| Server["Matching scrcpy server on Android"]
    ADB <-->|"authorized transport"| Device["Android / Wear OS"]
    Server -->|"encoded display"| Client
    Client -->|"optional user input"| Server
    Client --> Window["Mac mirror window + navigation"]
```

LinkDesk launches a local mirror process for the selected authorized device. The Android-side server supplies video to the client; the client decodes and renders it on the Mac. User input is sent back only if control is enabled. No separate cloud infrastructure is involved. Read the [architecture guide](docs/ARCHITECTURE.md) for module boundaries, data flow, and privacy design.

## Documentation

| Guide | What's inside |
| --- | --- |
| [User guide](docs/USER_GUIDE.md) | USB, wireless and Wear OS setup; controls, quality and file transfer |
| [Build and install](docs/BUILD.md) | Dependencies, scrcpy version matching, local signing, tests |
| [Architecture](docs/ARCHITECTURE.md) | Components, project structure, device and media flows |
| [Troubleshooting](docs/TROUBLESHOOTING.md) | Connection, pairing, mirroring, lag, audio and transfer issues |
| [Testing and compatibility](docs/TESTING.md) | Automated tests, physical validation and manual test checklist |
| [Privacy](PRIVACY.md) | What stays local; ADB authorization and sensitive data |
| [Security](SECURITY.md) | Safe debugging practices and vulnerability reporting |
| [Changelog](CHANGELOG.md) | v0.4 release summary |
| [Third-party notices](THIRD_PARTY_NOTICES.md) | Original projects, credits and upstream license |

## Current limitations

- ADB debugging must be enabled during use. No no-debugging screen-control path is included.
- One active mirror at a time. No notifications, calls, SMS, background sync, health data or Android companion.
- Android protected content may appear blank. Audio forwarding and encoder availability depend on Android version, device firmware and application policy.
- Native Apple silicon build. Intel Macs and other platforms are not supported by this app build.
- Samsung Galaxy S26 Ultra USB authorization and display detection were tested on physical hardware. Wireless pairing and Galaxy Watch behavior still require physical validation.

## Acknowledgements

Special thanks to the [Genymobile scrcpy project and its contributors](https://github.com/Genymobile/scrcpy), the [Android platform-tools team](https://developer.android.com/tools/adb), and the [Samsung Developer team](https://developer.samsung.com/sdp/blog/en/2024/04/30/connect-galaxy-watch-to-android-studio-over-wi-fi). LinkDesk vendors modified scrcpy v5.1 source under its existing [Apache 2.0 license](upstream/scrcpy-5.1/LICENSE). See [third-party notices](THIRD_PARTY_NOTICES.md) for details. Public source availability does not grant a separate license to original LinkDesk code.
