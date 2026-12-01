# Spec Delta

## ADDED Requirements

### Requirement: Default actions for three-finger vertical swipes
The system SHALL maximize the window under the pointer for a three-finger swipe up and minimize it for a three-finger swipe down in default bindings. On upgrade, the system SHALL replace the previous shipped volume defaults for these triggers while preserving other saved gesture assignments.

#### Scenario: New default preferences
- **WHEN** Gesture Window creates default gesture bindings
- **THEN** three-finger swipe up SHALL maximize the window under the pointer and three-finger swipe down SHALL minimize it

#### Scenario: Upgrade previous default preferences
- **WHEN** Gesture Window loads preferences containing its previous default actions for these two triggers
- **THEN** it SHALL migrate those defaults to maximize and minimize while retaining other saved gesture assignments
