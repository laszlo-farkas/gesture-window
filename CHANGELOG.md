# Changelog

## 0.1.26

- Added Gesture Designer for previewing and editing existing three-, four- and five-finger tap and swipe assignments, with explicit Apply and draft undo, redo, reset and reload.
- Added a Recognition lab, Profile rehearsal and Layout rehearsal for exploring generated gesture sequences, example profiles and simulated window layouts. These tools do not activate profiles, apply sensitivity presets or move real windows.
- Improved recognition cancellation for interrupted or invalid touch sequences while retaining existing default thresholds and diagonal opt-in behavior.

## 0.1.25

- Diagonal swipes now recognize shorter, less perfectly angled movements. The two lower corners are more forgiving when the fingers start together in that direction.
- Straight swipe thresholds and existing bindings are unchanged. Diagonal swipes remain opt-in.

## 0.1.23

- Added optional up-left, up-right, down-left and down-right swipes in **Settings → Gestures**. With **Enable diagonal swipes** on, a three-finger swipe moves the window under the pointer into the corresponding screen quarter.
- All eight directions are available in the three-, four- and five-finger binding lists. Four- and five-finger diagonals are unassigned by default.
- Straight swipes retain their original recognition and existing assignments. Diagonal swipes are off by default, including after an update.

[Earlier releases](https://github.com/laszlo-farkas/gesture-window/releases)
