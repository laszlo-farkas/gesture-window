# Settings and Health Specification

## Purpose

Provides one native settings window for configuring Gesture Window and checking the macOS permissions and local devices required by its system-level features.

## Requirements

### Requirement: Configure application features in one settings window
The system SHALL provide a unified settings window for gestures, edge sliders, window snapping, screenshots, updates, support, and general startup options, and SHALL persist user preferences.

#### Scenario: Change a feature setting
- **WHEN** a user changes a settings control
- **THEN** the preference SHALL be saved and applied to subsequent behavior

#### Scenario: Pause all features
- **WHEN** a user pauses Gesture Window from its settings or menu bar menu
- **THEN** system actions and touch-driven features SHALL stop until resumed

### Requirement: Show health for required access and devices
The system SHALL show whether Accessibility access, required input filtering, and a supported local trackpad are available.

#### Scenario: Accessibility permission is missing
- **WHEN** window actions require Accessibility access and it is not granted
- **THEN** Settings SHALL show the missing state and provide a control to open the relevant macOS settings

#### Scenario: Trackpad is unavailable
- **WHEN** no supported local trackpad is connected while touch features are enabled
- **THEN** Settings SHALL show the unavailable state and offer reconnection or preview guidance

#### Scenario: Input Monitoring is unavailable
- **WHEN** the event filter required for scroll suppression is not available
- **THEN** Settings SHALL explain the permission dependency and provide a repair action

### Requirement: Adapt settings appearance to macOS
The settings interface SHALL use native macOS materials and system accent styling where available, while retaining a readable opaque fallback when reduced transparency is enabled or the operating system lacks the newer material APIs.

#### Scenario: Current macOS supports the modern material
- **WHEN** Settings is displayed on a supported newer macOS release
- **THEN** system glass/material effects and the current system accent color SHALL be used

#### Scenario: Reduced transparency is enabled
- **WHEN** the user enables Reduce Transparency
- **THEN** settings surfaces SHALL use a readable opaque fallback

### Requirement: Keep the Settings detail surface visually consistent
The Settings detail surface SHALL use a solid native background that maintains readable contrast with the translucent sidebar.

#### Scenario: Settings opens with the modern split layout
- **WHEN** a user opens Settings on a macOS version that supports the modern material layout
- **THEN** the detail panel SHALL use the darker native document background and the sidebar SHALL retain its translucent material

### Requirement: Show app identity and version in Settings
The General page SHALL show the application icon, display name, marketing version, build number, copyright, and source license.

#### Scenario: User views About information
- **WHEN** a user opens the General page
- **THEN** the About card SHALL show the current app identity, version, build, copyright, and license details
