<div align="center">

<img src="https://raw.githubusercontent.com/laszlo-farkas/gesture-window/main/Assets/Gesture-Window-Icon.png" width="96" height="96" alt="Gesture Window app icon" />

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
<a href="https://paypal.me/laszlofarkas78"><img src="https://img.shields.io/badge/Support%20this%20project-Any%20amount-168B75?style=for-the-badge&logo=paypal&logoColor=white" alt="Support this project (choose any amount)"></a>

<br>

<p><a href="#concept">Concept</a> · <a href="#screenshots">Screenshots</a> · <a href="#install">Install</a> · <a href="#default-gestures">Gestures</a> · <a href="#build-from-source">Build</a> · <a href="#support">Support</a> · <a href="https://github.com/laszlo-farkas/gesture-window/releases/latest">Releases</a></p>

</div>

Gesture Window is a native macOS menu bar app for trackpad gestures, window snapping, and trackpad edge controls. It uses SwiftUI for Settings, AppKit for the menu bar and previews, and a standalone Swift module for gesture recognition.

## In action

A real MacBook recording shows windows snapping to either half and all four corners. The animated trackpad shows the three-finger swipe for each move.

<p align="center"><a href="docs/gesture-window-demo.mp4"><img src="docs/gesture-window-demo.gif" width="100%" alt="Real macOS demo: dummy windows snap between screen halves and corners, with an animated trackpad showing each three-finger swipe." /></a></p>

[Watch or download the 16-second MP4](docs/gesture-window-demo.mp4)

## Screenshots

A quick tour of the controls and settings included with Gesture Window. Select any image to view it at full size.

<table>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/screenshots/gesture-window-gestures-v0.1.23.png"><img src="docs/screenshots/gesture-window-gestures-v0.1.23.png" width="100%" alt="Gesture Window settings in dark mode showing the Enable diagonal swipes toggle and all four three-finger quarter actions" /></a>
      <p><strong>Gesture assignments</strong><br>Configure three-, four-, and five-finger taps and swipes, then choose actions such as maximize, minimize, snap, media controls, or screenshots.</p>
    </td>
    <td width="50%" valign="top">
      <a href="docs/screenshots/window-snapping-cropped.png"><img src="docs/screenshots/window-snapping-cropped.png" width="100%" alt="Window snapping settings for halves, maximize, and quarters" /></a>
      <p><strong>Window snapping</strong><br>Drag a window to an edge for a half, to the top to maximize, or to a corner for a quarter. Drag it away to restore its previous size.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/screenshots/edge-sliders-cropped.png"><img src="docs/screenshots/edge-sliders-cropped.png" width="100%" alt="Independent left and right trackpad edge slider controls" /></a>
      <p><strong>Edge sliders</strong><br>Set each edge to brightness, volume, or off. Adjust its zone width, sensitivity, acceleration, and direction.</p>
    </td>
    <td width="50%" valign="top">
      <a href="docs/screenshots/capture-settings-cropped.png"><img src="docs/screenshots/capture-settings-cropped.png" width="100%" alt="Screenshot destination, shutter sound, and selection controls" /></a>
      <p><strong>Screenshots</strong><br>Save captures to the Desktop or clipboard, toggle the shutter sound, and use Space or Esc while selecting an area.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/screenshots/trackpad-preview-cropped.png"><img src="docs/screenshots/trackpad-preview-cropped.png" width="100%" alt="Live trackpad preview showing three finger contact points" /></a>
      <p><strong>Live trackpad preview</strong><br>See touch contacts as dots and check which gesture the app recognizes. Actions stay paused in the preview.</p>
    </td>
    <td width="50%" valign="top">
      <a href="docs/screenshots/settings-health-cropped.png"><img src="docs/screenshots/settings-health-cropped.png" width="100%" alt="General settings with launch at login and Accessibility and trackpad health checks" /></a>
      <p><strong>Setup and health</strong><br>Choose whether to launch at login, and check Accessibility permission and trackpad connection from General settings.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <a href="docs/screenshots/updates-cropped.png"><img src="docs/screenshots/updates-cropped.png" width="100%" alt="Software update settings with automatic checks and Check Now" /></a>
      <p><strong>Software updates</strong><br>Automatic checks are enabled by default. Check Now looks for the latest GitHub release immediately.</p>
    </td>
    <td width="50%" valign="top">
      <a href="docs/screenshots/menu-bar-cropped.png"><img src="docs/screenshots/menu-bar-cropped.png" width="100%" alt="Gesture Window menu bar menu with pause, Settings, preview, update, and support commands" /></a>
      <p><strong>Menu bar controls</strong><br>Pause or resume gestures, open Settings or the trackpad preview, check for updates, and reach Support.</p>
    </td>
  </tr>
</table>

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
| Three-finger swipe up | Maximize the window under the pointer, keeping the menu bar and Dock visible |
| Three-finger swipe down | Minimize the window under the pointer |
| Three-finger swipe left or right | Snap the window under the pointer to the corresponding half |
| Three-finger tap | Maximize the window under the pointer, keeping the menu bar and Dock visible |
| Four-finger tap | Capture a selected area. Press Space to choose a window or Esc to cancel |
| Five-finger tap | Capture the entire primary display |

In **Gestures**, turn on **Enable diagonal swipes** to move the window under the pointer into a screen quarter with a three-finger swipe ↖, ↗, ↙ or ↘. Diagonal swipes are off by default. Straight swipes keep their existing behavior.

In **Gestures**, you can reassign or turn off individual three-, four-, and five-finger taps and directional swipes. In **Screenshots**, you can choose between saving a PNG to the Desktop and copying to the clipboard, and set whether to play a shutter sound.

### Window snapping

Drag a window to a side edge to snap it to a half, to the top to maximize it, or to a corner to snap it to a quarter. A preview shows where the window will land. Apps with size constraints snap within their supported dimensions. Drag a snapped window away and release it outside a snap zone to restore its previous size.

### Edge sliders and trackpad preview

Both edge sliders start disabled. Assign either edge to system volume or built-in display brightness. You can set the zone width, sensitivity, acceleration, and direction for each edge. **Trackpad Preview** shows active touches as dots and reports recognized gestures without running their assigned actions.

## Gesture Designer (unreleased development)

The first private development milestone adds a native **Gesture Designer** page: choose a three-, four-, or five-finger gesture, play a generated motion preview, and edit an existing action with explicit Apply and draft undo/reset. It preserves current settings and does not execute actions during preview. Future gesture families and contexts are visibly marked as planned and cannot be assigned yet. Two-finger gestures are excluded from this product, leaving native macOS interactions to the system.

The second private milestone adds a **Recognition lab** for generated tap/swipe sequences. Compare three replay-only swipe sensitivity profiles and inspect recognition, cancellation and saved-binding conflicts without running actions or changing live settings. The default engine retains its current thresholds while cancelling interrupted, invalid or replaced-contact sequences more conservatively. See the [P1 reliability and hardware-test design](openspec/changes/gesture-replay-reliability/design.md) for precise limits and the separate manual test plan.

The third private milestone adds **Profile rehearsal** using invented app and context rules, bounded versioned canonical JSON roundtrip, explicit overlap diagnostics and advisory macOS gesture warnings from Apple documentation. No profile is activated or saved. The [P2 acceptance design](openspec/changes/gesture-profile-rehearsal/design.md) defines exact precedence and a separate M4 physical-test plan; no hardware result is claimed.

The fourth private milestone adds **Layout rehearsal** with 2×2, 3×2, 3×3 and adjustable weighted grids, two invented mixed-scale displays, size/overlap constraints and an exact conditional group restore proposal. The [P3 geometry design](openspec/changes/gesture-layout-rehearsal/design.md) defines bounded logical coordinates and backing-pixel partitioning. No actual display or window is read or changed; real group movement, rollback and animation remain separate gates.

A further private foundation adds a **one-use previous-frame proposal** for one fictional window incarnation. It rejects duplicate or superseded observations, ambiguous display containment, and stale identity/frame/display/topology. This is a pure model, not an actual restore command. See the [P4 restore ledger design](openspec/changes/gesture-window-restore-ledger/design.md). A separately authorized isolated test window moved and restored exactly across actual mixed-scale displays, then closed; the ordinary app, actual group restore and physical gestures were not tested.

A private **restore continuity session** adds a bounded, strictly sequenced fictional lifecycle seam before any real window restore adapter. It rejects missing/duplicate events, reused incarnation, interrupted placement and stale independent readback. The [continuity design](openspec/changes/gesture-restore-continuity-session/design.md) explicitly separates this synthetic authority model from the existing runtime: verified actual window identity and complete event ordering are still unresolved.

The [phased OpenSpec design](openspec/changes/gesture-designer-foundation/design.md) covers the future editor, conflict detection, per-app profiles, safe import/export, advanced layouts and separately gated system integration. This is a private source milestone, not a feature claim for the published release. The physical trackpad, permissions, native system-gesture coexistence, and hardware/platform acceptance still require dedicated manual verification.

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

Install a **Developer ID Application** certificate with its private key. Set `NOTARY_PROFILE` to your configured Keychain notary profile. It signs the app, submits it to Apple, waits for acceptance, staples the ticket, and verifies the package with Gatekeeper.

```sh
./Scripts/build-app.sh
```

Set `NOTARY_PROFILE` to use another profile. To create a profile, run the following commands with your Developer Team ID. The first command prompts for your Apple Account and app-specific password.

```sh
xcrun notarytool store-credentials GestureWindow --team-id CNC5873L5X
NOTARY_PROFILE=GestureWindow ./Scripts/build-app.sh
```

The script writes `dist/Gesture Window.app` and `dist/GestureWindow.zip`. It replaces the previous release package after notarization and verification succeed. If you have multiple Developer ID Application certificates, use `SIGNING_IDENTITY` to select one.

## Project structure

- `Sources/GestureCore` defines gesture bindings and recognition. `Tests/GestureCoreTests` covers gesture behavior, recognition thresholds, trackpad recovery, and window sizing.
- `Sources/TrackpadBridge` loads the macOS interfaces for raw trackpad input and display brightness at runtime. It stores raw touch input in a fixed-capacity buffer. These interfaces are undocumented, so verify hardware behavior after macOS upgrades.
- `Sources/GestureWindow` implements the native UI, preferences, Accessibility-based window control, event filtering, system volume, and screenshots.

Run the diagnostics command to check trackpad registration, Accessibility access, and event filter availability. Test physical gestures and macOS actions on the target Mac as well.

```sh
"./dist/Gesture Window.app/Contents/MacOS/GestureWindow" --diagnostics
```

## Optional update and licensing services

**Settings → Updates** checks the latest public GitHub release. Automatic checks are on by default and run at most once a day. Choose **Check Now** to check immediately. When a newer version is available, choose **Install Update**; Gesture Window verifies the release checksum and Apple Developer signature, replaces its installed copy, and reopens.

To enable the optional license client, package the app with `GW_LICENSE_URL` set to your HTTPS endpoint. The client sends the license key and a SHA-256 hash of a locally generated installation ID in a POST request, such as `{"key":"…","installation":"…"}`. The server returns `{"valid":true}` or `{"valid":false}`. The app stores accepted keys in Keychain and rechecks them roughly weekly. Local features stay available when the network is unreachable. Payment processing, key issuance, and the server are supplied by the distributor.

Gesture Window sends no analytics or crash reports. Raw touch data is processed locally and discarded.

## Support

Optional PayPal tips help maintain releases, signing, and macOS compatibility. Support options are also available in **Settings → Support**.

<a href="https://paypal.me/laszlofarkas78/5USD">
  <img src="https://img.shields.io/badge/Buy%20me%20a%20coffee-$5-FF8406?style=for-the-badge&logo=buymeacoffee&logoColor=white" alt="Buy me a coffee ($5)">
</a>
&nbsp;
<a href="https://paypal.me/laszlofarkas78">
  <img src="https://img.shields.io/badge/Support%20this%20project-Any%20amount-168B75?style=for-the-badge&logo=paypal&logoColor=white" alt="Support this project (choose any amount)">
</a>

## License

Gesture Window's source code and GitHub release builds are distributed under the [BSD 3-Clause License](LICENSE).
