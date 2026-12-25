# Architecture

[Back to README](../README.md)

## Components

| Component | Source / location | Responsibility |
| --- | --- | --- |
| SwiftUI dashboard | `Sources/LinkDesk.swift` | Device list, pairing, session settings, file transfer UI, state and lifecycle |
| LinkRules | Same Swift source | Validate endpoints / PINs / filenames, parse ADB device list and build mirror arguments |
| Tools | Same Swift source | Execute explicitly scoped ADB subprocesses, arguments and timeouts; remove alternate remote ADB settings |
| LinkModel | Same Swift source | Discover/select device, query watch feature, pair/connect/disconnect, launch/stop mirror |
| Modified scrcpy client | `upstream/scrcpy-5.1/app/src/` | Decode/display video; optional audio/input; integrated footer and fractional touch scrolling |
| Matching scrcpy Android server | Official scrcpy 5.1 server | Capture the device display and handle authorized input |
| Android platform-tools | External Homebrew dependency | Authorized USB or paired wireless transport |

## Connection and session flow

```mermaid
sequenceDiagram
    actor U as User
    participant UI as LinkDesk
    participant A as Local ADB
    participant D as Android device
    participant C as scrcpy client
    U->>D: Enable debugging and authorize Mac
    U->>UI: Detect devices or pair/connect
    UI->>A: Query authorized devices
    A->>D: Read watch hardware feature
    A-->>UI: Device state and feature
    U->>UI: Select device and start mirror
    UI->>C: Launch with exact device ID and settings
    C->>D: Start matching server via ADB
    D-->>C: Encoded display via local tunnel
    opt Control explicitly enabled
        U->>C: Mouse / keyboard / navigation
        C->>D: Input event
    end
    U->>UI: Stop mirroring
    UI->>C: Terminate local mirror session
```

The dashboard and scrcpy mirror are separate native windows. With control enabled, the mirror has a 56-point navigation footer below the video; geometry and hit regions are part of the SDL client, not a floating overlay. Smooth scrolling turns fractional vertical deltas into touch down/move/up events and releases the drag after idle; watch mode skips phone-oriented scrolling. The SwiftUI layout adapts between two columns and a stacked layout.

## Data boundaries

- **Media:** Android server → local ADB tunnel → client decoder/rendering. No cloud relay, server account or LinkDesk recording.
- **Control:** opt-in app setting → local scrcpy client → Android server. View-only launches with `--no-control`.
- **Files:** explicit single-file ADB push/pull into Android Downloads. File receipt is staged temporarily before saving to the chosen Mac destination.
- **Authorization:** ADB stores host keys/pairing independently from LinkDesk. The app uses endpoint validation and removes alternate ADB server environment overrides; these are not a sandbox around ADB's broader device privileges.
- **Discovery:** `adb devices -l` then exact-device feature query for authorized devices. No installed-app enumeration or background file indexing.

## Repository layout

```text
LinkDesk/
├── Sources/                  SwiftUI implementation and app icon source
├── AppIcon.icns               macOS application icon
├── Info.plist                 Bundle metadata
├── build.sh                   Client/app compilation, signing, self-tests
├── upstream/scrcpy-5.1/       Vendored upstream source and license
├── docs/                     Guides, diagrams and app icon preview
├── README.md
├── PRIVACY.md
├── SECURITY.md
├── CHANGELOG.md
└── THIRD_PARTY_NOTICES.md
```

Local build outputs, ADB keys, credentials, retired companion projects and backups are not tracked.
