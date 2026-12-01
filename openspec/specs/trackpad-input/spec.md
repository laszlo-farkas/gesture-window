# Trackpad Input Specification

## Purpose

Provides local multi-touch input to Gesture Window so gestures and edge controls can respond to a built-in trackpad or Magic Trackpad without sending touch data off the Mac.

## Requirements

### Requirement: Read local trackpad contacts
The system SHALL read contact positions and finger state from connected local trackpads for gesture recognition.

#### Scenario: Trackpad is connected
- **WHEN** Gesture Window is running with trackpad features enabled
- **THEN** local contact frames are made available to gesture recognition

#### Scenario: Universal Control is active
- **WHEN** the pointer and keyboard are shared from another Mac but no local raw touch contacts are available
- **THEN** Gesture Window SHALL report that local trackpad input is unavailable and SHALL NOT infer gestures from the shared pointer

### Requirement: Recover from trackpad interruption
The system SHALL detect a missing or stalled trackpad stream and retry device discovery with bounded backoff.

#### Scenario: Trackpad is disconnected or its stream stalls
- **WHEN** the device becomes unavailable while trackpad features are enabled
- **THEN** Gesture Window SHALL expose the unavailable state and retry connection automatically

#### Scenario: Device reconnects
- **WHEN** the trackpad becomes available again
- **THEN** the system SHALL resume contact processing and reset the retry delay

### Requirement: Limit touch processing to enabled features
The system SHALL process touch frames only while a feature requiring trackpad contacts is enabled and SHALL keep raw touch data local to the Mac.

#### Scenario: All trackpad features are off
- **WHEN** gestures and both edge sliders are disabled
- **THEN** the touch stream SHALL stop and raw contacts SHALL NOT be retained or transmitted

#### Scenario: A contact frame is processed
- **WHEN** a trackpad frame is handled
- **THEN** contact data SHALL be consumed locally without per-frame heap allocation or blocking locks
