# ADR-0008: Settings identity and detail surface

- **Status:** Accepted
- **Date:** 2026-12-01

## Context

The Settings window uses a translucent sidebar with a solid detail panel. Users asked for the detail panel to match the darker Settings appearance used elsewhere in their macOS workflow, and the General page had no compact place to confirm the installed app version and license.

## Decision

Use the adaptive native document background for the Settings detail panel while preserving the translucent sidebar. Show the app icon, display name, marketing version, build number, copyright, and source license in an About card on General.

## Consequences

- The detail panel adapts to the system appearance while keeping a distinct solid surface beside the sidebar.
- Users can identify the installed build and its license without leaving Settings.
- The panel's exact color may vary with macOS appearance, unlike a fixed RGB value.

## Alternatives considered

- **Hard-code a dark RGB background:** precise in one appearance, but does not adapt to light mode or future system color tuning.
- **Keep the existing general window background:** adapts automatically, but remains lighter than the requested appearance.
- **Put version details in a separate About window:** adds navigation and another window for information that fits the existing General page.
