# Design

## Context

The menu bar app owns a single application controller and persisted preferences. The settings window is built with SwiftUI and bridges to AppKit for menu bar, login item, permissions, and trackpad services.

## Goals / Non-Goals

**Goals:**
- Keep setup, feature settings, health, and live preview discoverable from one app surface.
- Ensure diagnostics do not accidentally execute assigned gestures.
- Follow system appearance and accessibility preferences.

**Non-Goals:**
- Replace macOS privacy permission dialogs or manage protected settings without user action.
- Add a separate background service solely for the settings window.

## Decisions

- **Keep settings in a single SwiftUI window with section navigation.** This preserves native controls and lets each page edit the same observable preference model. A separate configuration app or web UI was rejected because it would add another runtime and split the menu-bar workflow. See [ADR-0001](../../../../docs/adr/0001-native-menu-bar-application.md).
- **Persist user choices together and apply them through the controller.** The controller observes preference changes and updates input, event filtering, and system services. This keeps UI state and live feature state aligned.
- **Use system registration and permission status APIs.** Login Items use the macOS service API; health rows open the relevant System Settings pane and offer app-specific reconnect actions. The app cannot grant protected permissions itself.
- **Make preview a distinct observation mode.** It renders contacts and recognized triggers while suppressing assigned actions, avoiding accidental window changes or media commands during setup.
- **Use platform materials with an accessibility fallback.** On newer macOS, use system glass and accent styles; when Reduce Transparency is active or the APIs are unavailable, favor an opaque readable surface. Custom decoration must not override system contrast settings.

## Risks / Trade-offs

- [macOS can change permission prompts and registration behavior] → Use current system APIs and show the actual authorization state rather than relying only on a prior user choice.
- [A preview can expose confusing or stale contact data] → Show current contact count, waiting state, and an explicit reconnect control.
- [A translucent surface can reduce readability] → Respect Reduce Transparency and use system material/tint instead of fixed decorative colors.
