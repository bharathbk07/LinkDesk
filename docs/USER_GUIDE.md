# User guide

[Back to README](../README.md)

## Connect via USB

1. On Samsung Android, open **Settings → About phone → Software information**. Tap **Build number** seven times and follow the device's prompts. Other Android vendors may organize these settings differently.
2. Open **Developer options** and enable **USB debugging**.
3. Use a data-capable USB cable. Unlock the phone and approve the Mac's RSA fingerprint prompt only if this is your trusted computer.
4. Open LinkDesk and press **Detect devices**. An authorized device appears under **Devices**. If multiple devices are listed, select the one you intend to use.
5. Press **Start mirroring**.

## Connect wirelessly

Use only a trusted private Wi-Fi network. Android 11+ supports paired wireless ADB on compatible devices.

1. Enable **Wireless debugging** under Developer options. Select **Pair device with pairing code**.
2. Keep that dialog open. Copy the displayed private IPv4 address, temporary **pairing port** and six-digit code into the **Wireless pairing** card. Press **Pair securely**.
3. If the phone isn't automatically listed, close the pairing dialog and look at the main Wireless debugging page. Enter the **connection port**, which is usually different from the temporary pairing port, and press **Connect**.
4. Refresh and select the authorized device.

No cable is required after successful wireless pairing. Connection ports can change when debugging or Wi-Fi is restarted. If Android retains the pairing, normally you can reconnect without re-entering a pairing code. Some networks block device discovery; enter the current connection endpoint manually.

The app accepts only private/link-local IPv4 endpoints and ports 1024–65535, excluding legacy port 5555. Never forward ADB ports to the internet.

## Galaxy Watch and Wear OS

Wear OS support is experimental. Galaxy Watch4 and later models running compatible Wear OS with Wireless debugging are the target; older Tizen-based watches are not supported.

1. Connect the watch and Mac to the same trusted Wi-Fi.
2. Watch: **Settings → About watch → Software information**, tap **Software version** five times (menu names may vary).
3. Enable **ADB debugging** and **Wireless debugging**. Choose **Pair new device**.
4. Use the watch's own displayed IP address, pairing port and code in LinkDesk. Enter its connection port separately if required.
5. Select the watch in **Devices**. The app detects Wear OS via its hardware-feature flag and applies the watch profile.

The profile caps the display at 512 pixels on its longest side, 30 FPS and 2 Mbps. Audio, clipboard autosync, file transfers and phone-style smooth scrolling are disabled. Screen size, encoder compatibility and navigation behavior may differ across watch firmware. See [Samsung's official wireless debugging guide](https://developer.samsung.com/sdp/blog/en/2024/04/30/connect-galaxy-watch-to-android-studio-over-wi-fi).

## Mirror and control

| Control | What it does |
| --- | --- |
| Start mirroring | Launches a separate resizable window for the selected device. |
| Allow mouse and keyboard control | Enables input and the embedded Recents / Home / Back footer. Off by default. |
| Smooth trackpad scrolling | Converts fractional vertical trackpad movement into touch drags. Horizontal scroll stays standard. Only available when controlling a phone. |
| Forward phone audio | Opt-in audio forwarding; platform/content limitations apply. |
| Sync clipboard while controlling | Enables clipboard autosync when control is enabled. Off by default. |
| Quality and FPS | 1280/1920/2560 maximum dimension presets, 30/60 FPS targets. Actual dimensions and rate are device-dependent. |
| Stop mirroring | Ends the mirror process. Stop before changing settings or devices. |

For lag or inconsistent scrolling, start with 720p and 30 FPS. If a particular app doesn't respond naturally to touch-style scrolling, disable that toggle before restarting. If a secure app shows a black screen, use the phone directly; LinkDesk does not bypass protected content.

## File transfer

- **Send file to phone:** choose one local file. LinkDesk places it in Android Downloads with a unique prefixed name, rather than overwriting an existing file.
- **Save to Mac:** enter an exact filename from Android Downloads and choose a destination via the macOS save dialog. Directories and symbolic links are not supported. The selected destination may be replaced only through the save flow.

File names accept letters, numbers, spaces, dots, hyphens, underscores and parentheses. Hidden names, paths and directory traversal are rejected. No gallery, contacts, messages or directory indexing is implemented.

## Finish securely

Stop the mirror, disconnect Wi-Fi in LinkDesk if applicable, unplug USB, and disable debugging from Android Developer options when not needed. Disconnecting alone does not revoke ADB authorization. Forget the Mac pairing or revoke USB debugging authorizations when no longer trusted. ADB grants broader capability than LinkDesk's visible feature set.
