# Gesture Bindings Specification

## Purpose

Maps recognized trackpad taps and swipes to configurable macOS actions, with defaults that provide quick access to volume, window placement, and screenshots.

## Requirements

### Requirement: Recognize supported multi-finger gestures
The system SHALL recognize directional three-finger swipes and three-, four-, and five-finger taps while rejecting incomplete or ambiguous contact sequences.

#### Scenario: Three-finger directional swipe
- **WHEN** three fingers move clearly up, down, left, or right and then lift
- **THEN** the matching directional swipe trigger SHALL be emitted once

#### Scenario: Three-, four-, or five-finger tap
- **WHEN** the configured number of fingers touch and lift within the tap duration without a swipe
- **THEN** the matching tap trigger SHALL be emitted once

#### Scenario: Resting thumb or palm contact
- **WHEN** a thumb rests near the lower edge or a palm contact remains still
- **THEN** that resting contact SHALL NOT turn an otherwise valid gesture into a higher-finger-count gesture

### Requirement: Configure actions per trigger
The system SHALL let users assign a supported action or Nothing to each gesture trigger, and SHALL persist each trigger's enabled state and action.

#### Scenario: Change a trigger action
- **WHEN** a user assigns an action to a trigger in Settings
- **THEN** the new action SHALL be used for subsequent matching gestures

#### Scenario: Disable a trigger
- **WHEN** a user switches a trigger off
- **THEN** that trigger SHALL produce no system action

#### Scenario: Select a system action
- **WHEN** a user assigns a supported action
- **THEN** the system SHALL support volume, mute, media playback, window placement, Mission Control, App Exposé, Show Desktop, minimize, full screen, brightness, and screenshot actions where applicable

### Requirement: Default actions for three-finger vertical swipes
The system SHALL maximize the window under the pointer for a three-finger swipe up and minimize it for a three-finger swipe down in default bindings. On upgrade, the system SHALL replace the previous shipped volume defaults for these two triggers while preserving other saved gesture assignments.

#### Scenario: New default preferences
- **WHEN** Gesture Window creates default gesture bindings
- **THEN** three-finger swipe up SHALL maximize the window under the pointer and three-finger swipe down SHALL minimize it

#### Scenario: Upgrade previous default preferences
- **WHEN** Gesture Window loads preferences containing its previous default actions for these two triggers
- **THEN** it SHALL migrate those defaults to maximize and minimize while retaining other saved gesture assignments

### Requirement: Prevent accidental scrolling during multi-finger gestures
When gesture processing is enabled, the system SHALL suppress scroll events while three or more active fingers participate in a gesture, when macOS event filtering is available.

#### Scenario: Three or more active fingers are down
- **WHEN** three or more active fingers are recognized on the trackpad
- **THEN** generated scroll events SHALL be suppressed until the gesture contacts lift

#### Scenario: Event filtering is unavailable
- **WHEN** macOS does not grant the required event filtering access
- **THEN** Gesture Window SHALL report the limitation and SHALL continue to recognize gestures without claiming that scrolling is suppressed
