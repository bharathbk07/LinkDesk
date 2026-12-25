# Testing and compatibility

[Back to README](../README.md)

## Verified development checks for v0.4

| Check | Result |
| --- | --- |
| Clean arm64 macOS build | Passed |
| Local ad-hoc code-signing verification | Passed |
| Swift tests: ADB device parsing, endpoint/port/PIN and filename validation | Passed |
| Swift tests: default permissions, exact endpoint selection, watch profile | Passed |
| Client self-test: footer geometry, rendering and hit testing | Passed |
| Client self-test: fractional touch drag and idle release | Passed |
| Samsung Galaxy S26 Ultra USB authorization and display detection | Verified on physical hardware |
| Wireless pair/connect on physical Android | Not yet verified |
| Galaxy Watch physical display/encoder/navigation | Not yet verified |
| End-to-end audio, clipboard and file transfer across devices | Requires device-specific validation |

Automated tests use synthetic inputs; they do not inspect phone content. Run `./build.sh` to reproduce the build and offline checks on an Apple silicon Mac, or use the server path override in [BUILD.md](BUILD.md).

## Manual acceptance checklist

Use non-sensitive sample content, such as Calculator and a dummy text file, on a device you own and authorize.

- [ ] USB: authorize and detect; confirm unauthorized/offline devices cannot start a mirror.
- [ ] Wi-Fi: pair using displayed code and connection port; disconnect and reconnect.
- [ ] View-only: confirm the display renders and input isn't forwarded.
- [ ] Control: confirm tap, type, Back, Home and Recents function in the mirror.
- [ ] Scroll: try slow/fractional trackpad input and normal wheel mode.
- [ ] Audio/clipboard: opt in separately; verify expected behavior and stop afterward.
- [ ] Transfer: send a dummy file, receive it back, compare bytes; verify unsupported names are rejected.
- [ ] Multiple devices: stop one mirror and select the next, verify correct endpoint.
- [ ] Wear OS: repeat discovery and mirror tests; confirm low-load profile and disabled controls.
- [ ] Stop session, disconnect and disable debugging. Verify no mirror remains running.

When filing an issue, state macOS/Android/Wear OS versions, processor architecture, connection type, reproduction steps and expected/observed results. Avoid personal device identifiers.
