# Edge Sliders Specification

## Purpose

Provides optional one-finger controls along the left and right trackpad edges for adjusting system volume or built-in display brightness.

## Requirements

### Requirement: Configure each edge independently
The system SHALL allow each trackpad edge to be assigned Brightness, Volume, or Off, with per-edge zone width, sensitivity, acceleration, and direction.

#### Scenario: Configure an edge slider
- **WHEN** a user assigns an action and adjusts its available controls
- **THEN** the selected edge SHALL use the persisted configuration independently of the opposite edge

#### Scenario: Edge slider is off
- **WHEN** an edge is assigned Off or edge sliders are globally disabled
- **THEN** that edge SHALL not change volume or brightness

### Requirement: Start edge adjustment only from a valid touch
An edge slider SHALL start only when one finger begins inside its edge zone and moves vertically; a finger drifting into the zone or additional resting contacts SHALL NOT start a slider.

#### Scenario: Single finger begins in the zone
- **WHEN** one finger touches down inside an enabled zone and moves vertically
- **THEN** the configured system level SHALL follow the finger movement

#### Scenario: Finger drifts into the zone or a second finger joins
- **WHEN** a finger begins outside the zone or an additional finger joins
- **THEN** edge adjustment SHALL not begin or SHALL end immediately

### Requirement: Scale edge adjustment to gesture speed
The system SHALL make slow vertical slides precise and quick flicks larger, with configurable sensitivity, acceleration, and direction inversion.

#### Scenario: Slow slide
- **WHEN** the user moves one finger slowly along the edge
- **THEN** the system level SHALL change in fine increments

#### Scenario: Quick flick or inverted direction
- **WHEN** the user makes a quick flick or has inverted the edge direction
- **THEN** the amount or direction of the level change SHALL reflect that configuration

### Requirement: Restrict edge controls to supported system targets
Volume adjustment SHALL target the current output device, including supported wireless audio devices, and brightness adjustment SHALL affect the built-in display only.

#### Scenario: Volume is muted
- **WHEN** the user slides upward while output is muted
- **THEN** the system SHALL unmute while increasing volume

#### Scenario: External display is connected
- **WHEN** the user adjusts brightness
- **THEN** only the built-in display brightness SHALL change and external monitor settings SHALL remain unchanged
