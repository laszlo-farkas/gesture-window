# Design

## Context

The macOS 26 Settings window already uses a translucent sidebar and a solid detail column. The detail column uses a general window color that appears lighter than the desired darker native Settings surface.

## Goals / Non-Goals

**Goals:** Use a darker adaptive system background in the detail column and show app identity/build information in General.

**Non-Goals:** Change sidebar materials, settings navigation, or gesture behavior.

## Decisions

- Use AppKit's adaptive `underPageBackgroundColor` for the solid detail panel. It remains consistent with the system appearance while providing the darker document surface requested.
- Read marketing version and build number from the app bundle, and use the app's registered application icon. Keep copyright and license text aligned with the repository license.
- Keep the About card in General alongside the health and startup settings, using the existing grouped-card style.

## Risks / Trade-offs

- **System background color can vary by appearance and macOS release** → Use the native adaptive color rather than fixed RGB values, and retain the translucent sidebar as a separate material surface.

## Migration Plan

No preference migration is required. Increment the bundle version, produce a signed and notarized release through the existing tag workflow, then archive this change after the release succeeds.
