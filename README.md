# LinkDesk — local Phone Link for Mac
Native Apple silicon macOS 14+ application for Android screen mirroring, control, optional audio and clipboard, and individual file transfers. Uses locally installed ADB and scrcpy; no Android app needed for these features, no service/account/Internet relay. No notifications, SMS, calls, background sync, or Android companion in v0.4.

## Setup
Use a trusted Mac. Android: Settings → About phone → Software information, tap Build number seven times. Developer options → USB debugging. Plug into Mac using a data cable, unlock and approve the phone's debugging permission, then Refresh. Start mirroring explicitly; view-only, audio off, clipboard off by default. The separate scrcpy window is resizable. With mouse and keyboard control enabled, a locally customized scrcpy 5.1 client renders a 56-point navigation strip (Recents, Home, Back) in the same window, below the video without overlaying phone content. It sends matching key-down/key-up pairs through the existing control channel; view-only sessions cannot send them. Smooth trackpad scrolling converts fractional vertical deltas into continuous Android touch drags with idle release; turn it off to use normal wheel events. Horizontal scrolling remains standard. Actual app scrolling behavior may vary. Android's protected content can be black.

Wireless: both devices on trusted private Wi-Fi. Enable Wireless debugging, Pair device with pairing code, enter displayed IPv4 address, pairing port and six-digit code in LinkDesk. If ADB doesn't automatically discover the paired connection, enter the distinct connection port shown on the main Wireless debugging page. Do not use legacy adb tcpip mode (port 5555). Disable debugging and forget the Mac on Android when done. ADB is powerful; authorizing a workstation is a broader permission than LinkDesk alone.

File transfers are explicit: send one user-selected file into Android Downloads with a unique prefix; receive one named file from Downloads into a user-selected Mac destination. No media indexing, automatic download or recording. Android device serials and pairing codes are not logged or persisted by LinkDesk; adb maintains its own authorized host keys.

## Build
On an Apple silicon Mac with Xcode Command Line Tools and Homebrew installed:
```sh
brew install android-platform-tools scrcpy meson ninja pkgconf ffmpeg sdl3 libusb
./build.sh
```
The bundling script requires the **matching scrcpy 5.1 Android server** at `/opt/homebrew/Cellar/scrcpy/5.1/share/scrcpy/scrcpy-server`. If Homebrew has moved to another version, use the matching official v5.1 release, not a newer server. The modified client source is included; no compiled binaries or local device credentials are tracked. Open build/LinkDesk.app. Native swiftc build, ad-hoc signed (not notarized). The build runs offline validation; actual Android connection needs a physical phone.

## Acknowledgements
- Genymobile scrcpy, Apache-2.0: https://github.com/Genymobile/scrcpy
- Android Debug Bridge and official documentation: https://developer.android.com/tools/adb
LinkDesk packages a locally built, modified scrcpy 5.1 client and the matching unmodified Homebrew scrcpy server. The upstream Apache-2.0 license is included with the app and in this repository. Modified upstream source is vendored in upstream/scrcpy-5.1. See [third-party notices](THIRD_PARTY_NOTICES.md). Changes affect main.c, screen.c/.h, input_manager.c/.h and scrcpy.c. ADB remains an external Homebrew dependency. Not affiliated with Microsoft, Samsung or Google.

## Galaxy Watch / Wear OS
Galaxy Watch4 and newer running supported Wear OS with Wireless debugging can use the same trusted local Wi-Fi pairing. Older Tizen watches are not supported by ADB. On the watch: Settings → About watch → Software information → tap Software version five times, Developer options → enable ADB and Wireless debugging → Pair new device. Enter the displayed temporary pairing code and port in LinkDesk, then the separate connection port if necessary. No permanent Android companion installation. LinkDesk identifies the device via the Android hardware type watch feature, selects the exact endpoint after successful connection, and offers a low-load mirror profile (native display up to 512 px, 30 FPS, 2 Mbps, optional control). Watch audio/clipboard/file transfer and phone-oriented touch scrolling are disabled. Stop the running mirror before changing devices. No health sensor access or background sync. Watch screen encoder and hardware-button behavior depend on model and firmware; a live physical watch test is required. Disable wireless debugging when done to save battery.
Samsung's official guide: https://developer.samsung.com/sdp/blog/en/2024/04/30/connect-galaxy-watch-to-android-studio-over-wi-fi

## Verification and limitations
The build runs both Swift logic tests and scrcpy navigation/scrolling self-tests, and verifies the app signature. Samsung Galaxy S26 Ultra USB authorization and display detection were tested on physical hardware; wireless pairing and Galaxy Watch hardware behavior require device testing. USB or Wireless debugging is required for screen mirroring in v0.4. Android secure screens may not be capturable.

## Privacy and security
See [SECURITY.md](SECURITY.md). No cloud account, telemetry, Android companion or background screen recording is included.
