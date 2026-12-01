# Spec Delta

## ADDED Requirements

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
