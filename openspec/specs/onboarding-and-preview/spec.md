# Onboarding and Preview Specification

## Purpose

Guides a new user through essential permissions and initial use, and provides a live view of local trackpad contacts for diagnosis and gesture learning.

## Requirements

### Requirement: Guide the first launch
The system SHALL present a short first-run welcome flow for required access, a first gesture, and the optional launch-at-login setting, and SHALL remember when setup is completed.

#### Scenario: First launch
- **WHEN** Gesture Window starts before setup has been completed
- **THEN** the welcome flow SHALL guide the user through access, a first swipe, and launch-at-login choice

#### Scenario: Skip or complete setup
- **WHEN** the user skips setup or finishes its final step
- **THEN** the welcome flow SHALL close and SHALL NOT appear again unless the user reopens it

### Requirement: Preview local trackpad contacts without running actions
The system SHALL show active local contacts as visible points and recognized gestures, and SHALL pause assigned actions while the preview is active.

#### Scenario: Contacts are present
- **WHEN** fingers touch a local trackpad while preview is visible
- **THEN** Settings SHALL show their current contact points and count

#### Scenario: Gesture is performed in preview
- **WHEN** the user makes a supported gesture while preview is active
- **THEN** the recognized gesture SHALL be shown and its assigned system action SHALL NOT run

#### Scenario: No local contacts are available
- **WHEN** the preview is open without a connected local trackpad
- **THEN** it SHALL show a waiting state and offer a reconnect action

### Requirement: Configure launch at login
The system SHALL let the user enable or disable launching Gesture Window at login and SHALL explain when macOS requires explicit approval.

#### Scenario: Enable launch at login
- **WHEN** the user enables the login item
- **THEN** Gesture Window SHALL register its launch service or direct the user to approve it in System Settings

#### Scenario: Disable launch at login
- **WHEN** the user disables the login item
- **THEN** the system SHALL unregister the launch service where permitted
