# Screenshots Specification

## Purpose

Provides trackpad-triggered screenshots with user-selectable capture destination and sound, using the native macOS capture interaction.

## Requirements

### Requirement: Capture a selected region or window
The system SHALL start a native selection capture from the configured four-finger tap and SHALL support window selection and cancellation.

#### Scenario: Select a screen region
- **WHEN** the user drags a selection box and confirms it
- **THEN** the selected area SHALL be captured

#### Scenario: Select a window
- **WHEN** the user presses Space during selection mode and chooses a window
- **THEN** that window SHALL be captured

#### Scenario: Cancel a selection
- **WHEN** the user presses Esc during selection mode
- **THEN** capture SHALL be cancelled and no screenshot output SHALL be produced

### Requirement: Capture the primary display
The system SHALL capture the whole primary display from the configured five-finger tap.

#### Scenario: Whole-display capture
- **WHEN** the five-finger capture trigger runs
- **THEN** the primary display SHALL be captured without requiring a selection

### Requirement: Configure screenshot output
The system SHALL let the user choose between copying captures to the clipboard and saving PNG files to the Desktop, and SHALL let the user enable or disable the shutter sound.

#### Scenario: Save PNG to Desktop
- **WHEN** the destination is Desktop and capture succeeds
- **THEN** a timestamped PNG SHALL be written to the Desktop

#### Scenario: Copy to clipboard
- **WHEN** the destination is Clipboard and capture succeeds
- **THEN** the screenshot SHALL be available on the clipboard

#### Scenario: Shutter sound disabled
- **WHEN** shutter sound is disabled
- **THEN** capture SHALL run without the shutter sound

### Requirement: Report missing screen capture permission
The system SHALL request or explain the macOS screen capture permission when a screenshot action cannot proceed without it.

#### Scenario: Permission has not been granted
- **WHEN** a capture action runs without Screen Recording access
- **THEN** Gesture Window SHALL direct the user to grant the required macOS permission
