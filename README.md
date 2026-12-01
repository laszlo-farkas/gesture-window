<div align="center">

# Gesture Window

**Trackpad gestures, window snapping, and edge controls for macOS.**

![License](https://img.shields.io/badge/license-BSD--3--Clause-blue)
![CI](https://img.shields.io/github/actions/workflow/status/laszlo-farkas/gesture-window/release.yml?branch=main&label=CI)
![macOS](https://img.shields.io/badge/macOS-14%2B-000000?logo=apple&logoColor=white)
![Swift](https://img.shields.io/badge/Swift-6-FA7343?logo=swift&logoColor=white)
![Version](https://img.shields.io/github/v/release/laszlo-farkas/gesture-window?label=version)
![Menu bar](https://img.shields.io/badge/menu%20bar-app-4D4D4D)
![Signed](https://img.shields.io/badge/signed-Developer%20ID%20%2B%20notarized-success)

<br>

<p><sub>Free and open source. Tips help me maintain releases, signing, and macOS compatibility.</sub></p>

<a href="https://paypal.me/laszlofarkas78/5USD"><img src="https://img.shields.io/badge/Buy%20me%20a%20coffee-$5-FF8406?style=for-the-badge&logo=buymeacoffee&logoColor=white" alt="Buy me a coffee ($5)"></a>
&nbsp;
<a href="https://paypal.me/laszlofarkas78/8USD"><img src="https://img.shields.io/badge/Buy%20me%20a%20beer-$8-D48E27?style=for-the-badge&logo=beer&logoColor=white" alt="Buy me a beer ($8)"></a>

<br>

<p><a href="#install">Install</a> · <a href="#default-gestures">Gestures</a> · <a href="#build-from-source">Build</a> · <a href="#support">Support</a> · <a href="https://github.com/laszlo-farkas/gesture-window/releases/latest">Releases</a></p>

</div>

Gesture Window is a native macOS menu bar app for trackpad gestures, window snapping, and trackpad edge controls. It uses SwiftUI for Settings, AppKit for the menu bar and previews, and a standalone Swift module for gesture recognition.

## Install

1. Download the Apple Silicon ZIP from the [latest GitHub release](https://github.com/laszlo-farkas/gesture-window/releases/latest).
2. Unzip it and move **Gesture Window.app** into Applications.
3. Open the app and follow the welcome screen to grant Accessibility access.

The release requires macOS 14 or later. It is signed with Developer ID and notarized by Apple. The Liquid Glass appearance is available on macOS 26 or later.

## Getting started

The welcome screen guides you through granting Accessibility access, trying a swipe, and optionally enabling launch at login. If the trackpad is unavailable at startup or its touch stream stops, the app retries automatically. **Health check** also lets you reconnect it manually.

macOS may require Screen & System Audio Recording permission for screenshots. Suppressing scrolling during a gesture requires a working event filter. The pointer can still move while you use an edge slider. Gesture Window passively observes keystrokes and window drags. If macOS denies access, **Health check** directs you to Input Monitoring.

## Default gestures

| Gesture | Action |
| --- | --- |
| Three-finger swipe up or down | Raise or lower system volume using native media-key events |
| Three-finger swipe left or right | Snap the window under the pointer to the corresponding half |
| Three-finger tap | Maximize the window under the pointer, keeping the menu bar and Dock visible |
| Four-finger tap | Capture a selected area. Press Space to choose a window or Esc to cancel |
| Five-finger tap | Capture the entire primary display |

In **Gestures**, you can reassign or turn off individual three-, four-, and five-finger taps and directional swipes. In **Screenshots**, you can choose between saving a PNG to the Desktop and copying to the clipboard, and set whether to play a shutter sound.

### Window snapping

Drag a window to a side edge to snap it to a half, to the top to maximize it, or to a corner to snap it to a quarter. A preview shows where the window will land. Apps with size constraints snap within their supported dimensions. Drag a snapped window away and release it outside a snap zone to restore its previous size.

### Edge sliders and trackpad preview

Both edge sliders start disabled. Assign either edge to system volume or built-in display brightness. You can set the zone width, sensitivity, acceleration, and direction for each edge. **Trackpad Preview** shows active touches as dots and reports recognized gestures without running their assigned actions.

## Universal Control

Gesture Window uses raw touch data from a trackpad connected to the local Mac. Universal Control shares keyboard and pointer input across Macs. On the controlled Mac, open **Trackpad Preview** to check whether it receives individual touches. Gesture Window needs those touches to recognize custom gestures and use edge sliders. A trackpad connected directly to the controlled Mac provides local touch data.

## Build from source

Use Swift 6 and the Xcode command-line tools. You can also open `Package.swift` in Xcode. The `--local` flag packages a development build with an ad hoc signature by default.

```sh
swift test
./Scripts/build-app.sh --local
open "dist/local/Gesture Window.app"
```

### Build a notarized release locally

Install a **Developer ID Application** certificate with its private key. The script uses the `aterm-notary` Keychain profile by default. It signs the app, submits it to Apple, waits for acceptance, staples the ticket, and verifies the package with Gatekeeper.

```sh
./Scripts/build-app.sh
```

Set `NOTARY_PROFILE` to use another profile. To create a profile, run the following commands with your Developer Team ID. The first command prompts for your Apple Account and app-specific password.

```sh
xcrun notarytool store-credentials GestureWindow --team-id CNC5873L5X
NOTARY_PROFILE=GestureWindow ./Scripts/build-app.sh
```

The script writes `dist/Gesture Window.app` and `dist/GestureWindow.zip`. It replaces the previous release package after notarization and verification succeed. If you have multiple Developer ID Application certificates, use `SIGNING_IDENTITY` to select one.

### Release from GitHub Actions

The [Release workflow](.github/workflows/release.yml) runs when a `vX.Y.Z` tag is pushed. The tag version must match `CFBundleShortVersionString` in `Scripts/Info.plist`. The workflow runs the tests, signs and notarizes the app, and publishes the Apple Silicon ZIP and its SHA-256 checksum. A manual run from `main` uploads the build as an artifact on the Actions run page.

In the GitHub `release` environment, set the `SIGNING_IDENTITY` variable to the Developer ID certificate's SHA-1 fingerprint. The workflow reads these environment secrets and imports the certificate into a temporary Keychain on the runner.

- `APPLE_CERTIFICATE_BASE64`
- `APPLE_CERTIFICATE_PASSWORD`
- `APPLE_DEVELOPER_TEAM_ID`
- `APPLE_ID`
- `APPLE_APP_SPECIFIC_PASSWORD`

## Project structure

- `Sources/GestureCore` defines gesture bindings and recognition. `Tests/GestureCoreTests` covers gesture behavior, recognition thresholds, trackpad recovery, and window sizing.
- `Sources/TrackpadBridge` loads the macOS interfaces for raw trackpad input and display brightness at runtime. It stores raw touch input in a fixed-capacity buffer. These interfaces are undocumented, so verify hardware behavior after macOS upgrades.
- `Sources/GestureWindow` implements the native UI, preferences, Accessibility-based window control, event filtering, system volume, and screenshots.

Run the diagnostics command to check trackpad registration, Accessibility access, and event filter availability. Test physical gestures and macOS actions on the target Mac as well.

```sh
"./dist/Gesture Window.app/Contents/MacOS/GestureWindow" --diagnostics
```

## Optional update and licensing services

By default, **Settings → Updates** checks the latest public GitHub release for this repository and links directly to the Apple Silicon ZIP. Automatic checks remain off until enabled. You can override the feed in Settings or supply `GW_UPDATE_FEED` when packaging. A custom HTTPS feed returns a version and its download URL.

```json
{"version":"0.2.0","url":"https://example.com/Gesture-Window-0.2.0-Apple-Silicon.zip"}
```

**Check Now** fetches the feed immediately. Automatic checks are off by default. When enabled, successful checks are at least one day apart. If a newer version is available, the app shows its download link.

To enable the optional license client, package the app with `GW_LICENSE_URL` set to your HTTPS endpoint. The client sends the license key and a SHA-256 hash of a locally generated installation ID in a POST request, such as `{"key":"…","installation":"…"}`. The server returns `{"valid":true}` or `{"valid":false}`. The app stores accepted keys in Keychain and rechecks them roughly weekly. Local features stay available when the network is unreachable. Payment processing, key issuance, and the server are supplied by the distributor.

Gesture Window sends no analytics or crash reports. Raw touch data is processed locally and discarded.

## Support

Optional PayPal tips help maintain releases, signing, and macOS compatibility. The same buttons are available in **Settings → Support**.

<a href="https://paypal.me/laszlofarkas78/5USD">
  <img src="https://img.shields.io/badge/Buy%20me%20a%20coffee-$5-FF8406?style=for-the-badge&logo=buymeacoffee&logoColor=white" alt="Buy me a coffee ($5)">
</a>
&nbsp;
<a href="https://paypal.me/laszlofarkas78/8USD">
  <img src="https://img.shields.io/badge/Buy%20me%20a%20beer-$8-D48E27?style=for-the-badge&logo=beer&logoColor=white" alt="Buy me a beer ($8)">
</a>

## License

Gesture Window's source code and GitHub release builds are distributed under the [BSD 3-Clause License](LICENSE).
