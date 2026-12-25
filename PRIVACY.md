# Privacy

[Back to README](README.md)

LinkDesk v0.4 is designed for local use. The Mac app does not include user accounts, analytics, telemetry, a cloud relay, background backups, screen recording or an Android companion.

| Information | Handling |
| --- | --- |
| Device discovery | ADB device state/model and watch feature are used to populate the device list. |
| Pairing | The user enters the temporary code and network endpoint. The code is cleared from the UI when pairing starts. ADB manages authorization keys separately. |
| Screen and audio | Screen frames flow locally to the Mac only during the mirror session. Audio is optional for supported phone sessions. |
| Input and clipboard | Control is off by default. Clipboard autosync is optional with control; this does not guarantee prevention of all manual clipboard operations while controlling. |
| Files | Only a user-selected single file is sent or an explicitly named Downloads file is retrieved to a chosen Mac destination. |
| Logs and storage | LinkDesk does not persist a device or pairing log. Temporary file transfer data is cleaned up by the app; OS, ADB and scrcpy may maintain their own state. |

The Android debugging authorization is broader than LinkDesk's own UI controls. Enable debugging only for the time you need it, on a trusted device and private network, then disable it. Revoke authorization for computers you no longer trust.

Build-time dependency acquisition requires network access; the running app's documented functionality does not require a cloud account or relay. The project does not claim to audit the behavior of unrelated software on the Mac or Android device. See [Security](SECURITY.md).
