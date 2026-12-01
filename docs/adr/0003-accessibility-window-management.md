# ADR-0003: Accessibility-based window management

- **Status:** Accepted
- **Date:** 2026-11-30
- **Decision area:** Window control

## Context

Window snapping and gesture-driven placement must target the window under the pointer across applications, preserve its prior geometry, and respect application size constraints.

## Decision

Use macOS Accessibility APIs to identify, move, resize, minimize, and toggle full screen for the target window. Verify requested geometry after changes, retry delayed or replaced frames, and retain the original frame for restoration after a snapped window is dragged away.

## Alternatives considered

- App-specific integrations would require separate code and maintenance for every supported application.
- Private WindowServer APIs would couple behavior to unsupported interfaces and complicate distribution.
- Reporting a resize request as successful without reading back the resulting frame would hide apps that clamp dimensions.

## Consequences

- Users must grant Accessibility permission for window actions.
- Some applications constrain their own size; the app reports when only edge alignment is possible.
- Geometry changes can be verified and tested independently of trackpad recognition.
