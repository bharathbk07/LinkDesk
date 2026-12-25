# Security and privacy

LinkDesk v0.4 uses the Android Debug Bridge on a user-authorized, trusted Mac over USB or paired Wireless debugging on a trusted local network. ADB grants broad access to an Android device: enable it only during use and turn it off afterward. Revoke the Mac from Android Developer options when no longer trusted. Do not expose ADB to the internet or use legacy unauthenticated TCP debugging. Screen mirroring starts explicitly; mouse/keyboard control, audio and clipboard are opt-in. File transfers are explicitly selected individual files. Screen frames and files are not sent to a cloud service by LinkDesk. ADB stores its own device authorization keys independently. Do not commit ADB keys, pairing codes, device identifiers, private backups, logs, or screenshots of personal data.

The app is ad-hoc signed for local use, not notarized. This version has no Android companion app and does not require disabling Play Protect.

## Reporting a vulnerability

Please do not include working exploit details, phone identifiers, ADB keys, pairing codes, or personal screen/file contents in a public issue. Use GitHub's private vulnerability reporting feature if enabled; otherwise open a minimal issue requesting a private reporting channel. Include affected version and a non-sensitive description. Never disable device security protections to reproduce a problem.

See [PRIVACY.md](PRIVACY.md) and the [diagnostic checklist](docs/TESTING.md).
