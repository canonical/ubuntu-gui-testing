# Chromium test plan

Automated version of the
[Chromium desktop test plan](https://github.com/ubuntu/wiki-archives/blob/main/UbuntuWiki/D/DesktopTeam-TestPlans-Chromium.wiki).
The suites share one desktop session: `chromium-about` logs in and installs
the Chromium snap from `${CHROMIUM_CHANNEL}` (default: `candidate`), and the
other suites build on it. Keep `Chromium-About` first in every plan, and keep
`Chromium-Password-Storage` before `Chromium-Password-Keyring` (the latter
connects `password-manager-service`). Override it with `-- --variable CHROMIUM_CHANNEL:edge`.

Plans:

- `plans/regular.yaml`: core checks for every candidate snap.
- `plans/extended.yaml`: everything that can be automated in a VM.

## Coverage

| Wiki section | Suite | Notes |
| --- | --- | --- |
| About: about:version | `chromium-about` | |
| About: about:gpu | `chromium-about` | Page renders; hardware acceleration is manual (real hardware only) |
| About: Google services with a changed user agent | manual | Needs a Google account |
| URL schemes: mailto | `chromium-mailto` | Uses evolution |
| URL schemes: snap store | `chromium-snap-url` | Opens `snap://0ad`, which the snapcraft.io button links to |
| Downloads: tarball | `chromium-download-tarball` | |
| Downloads: PDF | `chromium-download-pdf` | |
| Default browser | `chromium-default-browser` | Uses `xdg-settings`, the same backend as the Settings app |
| Theme | `chromium-theme` | Checks for an AppArmor denial on the local theme |
| Referral | `chromium-referral` | Google only |
| Translation | `chromium-translation` | |
| Rendering: html5test, geolocation | `chromium-rendering` | The exact score is not checked |
| Rendering: WebGL aquarium at 60 FPS | manual | Real hardware only |
| Safe Browsing | `chromium-safe-browsing` | |
| Video playback | `chromium-video-playback` | Panning is driven by the keyboard |
| WebRTC: screen capture | `chromium-webrtc-screen-share` | |
| WebRTC: camera and microphone | manual | Needs camera and audio devices |
| Password storage (snap) Test 1 | `chromium-password-storage` | New major releases only |
| Password storage (snap) Test 2 | `chromium-password-keyring` | New major releases only |
| Password storage (deb) | not covered | The deb only exists on Bionic |
| Widevine CDM | manual | Needs the component updater and DRM playback |
| Chromecast | manual | Needs a Chromecast device |
