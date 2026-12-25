# Troubleshooting

[Back to README](../README.md)

| Symptom | What to check |
| --- | --- |
| No device | Data cable, unlocked phone, debugging enabled, trusted authorization. Press Refresh. |
| Unauthorized | Unlock the device and accept the expected debugging prompt. Revoke old authorization and reconnect if the device's own settings require it. |
| Offline | Stop the mirror, check cable/network, reconnect and refresh. |
| Wireless pair fails | Keep pairing dialog open; verify six-digit code and temporary pairing port. |
| Paired but absent | Use the separate current connection port on the main Wireless debugging screen. Check trusted Wi-Fi and local network isolation. |
| Mirror opens then exits | Confirm selected device is still authorized, server version matches 5.1, Homebrew libraries are installed. |
| Black screen in a particular app | Android protected content may be unavailable; LinkDesk does not circumvent this. |
| Lag or jerky scroll | Try USB, 720p/30 FPS, and toggle smooth trackpad scrolling before restarting. |
| No navigation footer | Stop, enable mouse/keyboard control, and restart mirror. View-only has no navigation input. |
| No audio | Stop, enable Forward phone audio and restart. Android/application playback capture policy may prevent forwarding. Watches have audio off. |
| File receive fails | Use the exact valid regular filename in Downloads (not a directory/link), check permissions, connection and available storage. |
| Watch doesn't appear or mirror | Verify compatible Wear OS, current wireless ports and trusted pairing. Physical watch validation is pending. |

## Local diagnostic commands

```sh
/opt/homebrew/bin/adb version
/opt/homebrew/bin/adb devices -l
/opt/homebrew/bin/adb mdns services
codesign --verify --deep --strict build/LinkDesk.app
build/LinkDesk.app/Contents/Resources/mirror/scrcpy --version
```

These commands check tools and connected endpoints. Device lists and mDNS service output can reveal serial numbers and local addresses; redact them before posting diagnostics to a public issue. Never share your ADB host key, pairing code, actual device screen or private file names.

If the build cannot find the matching server, follow the [build guide](BUILD.md#matching-scrcpy-server). If a Homebrew library has changed after build, rebuild the client and app rather than replacing libraries with arbitrary downloads.
