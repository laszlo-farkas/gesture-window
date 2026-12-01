# ADR-0001: Native menu bar application architecture

- **Status:** Accepted
- **Date:** 2026-11-30
- **Decision area:** Application architecture

## Context

Gesture Window is a persistent macOS utility. It needs a low-friction menu bar entry point, a native settings window, system-level input and window access, and a packaging path that supports direct distribution.

## Decision

Implement the application in Swift as a menu bar app. Use SwiftUI for settings and onboarding, AppKit for menu bar and window integration, and Swift Package Manager to build the app and its focused modules.

## Alternatives considered

- A browser-based or cross-platform shell would add a runtime and make macOS input, accessibility, and display controls less direct.
- A full Dock application would add persistent Dock presence that is not needed for the utility's primary use.

## Consequences

- The app uses native macOS APIs and ships as a signed `.app` bundle.
- AppKit and SwiftUI boundaries must be maintained where system behavior is only exposed through AppKit.
- macOS permissions and compatibility behavior remain part of the product's support surface.
