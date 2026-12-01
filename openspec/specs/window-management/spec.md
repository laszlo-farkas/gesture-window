# Window Management Specification

## Purpose

Lets users arrange the window under the pointer into screen regions and restore its previous geometry, using either trackpad actions or a direct drag.

## Requirements

### Requirement: Place a window into a screen region
The system SHALL move and resize the window under the pointer to the selected screen region while keeping the menu bar and Dock available for maximize placement.

#### Scenario: Gesture selects a half or quarter
- **WHEN** a configured gesture requests a left half, right half, or corner placement
- **THEN** the target window SHALL be positioned and resized to that region of the display containing it

#### Scenario: Gesture maximizes a window
- **WHEN** a configured gesture requests maximize
- **THEN** the target window SHALL fill the display's usable area without entering full screen

#### Scenario: Window constrains its size
- **WHEN** an application clamps the requested dimensions
- **THEN** Gesture Window SHALL keep the window aligned to the requested edge where possible and report that the application limited its size

### Requirement: Snap dragged windows with a placement preview
When window snapping is enabled, the system SHALL preview and apply half, quarter, or maximize placement as a window is dragged to a screen edge or corner.

#### Scenario: Drag reaches a snap zone
- **WHEN** a window is dragged to a side, top, or corner snap zone
- **THEN** a preview SHALL show the target region and releasing the window SHALL apply that placement

#### Scenario: Drag ends outside a snap zone
- **WHEN** a previously snapped window is dragged away and released outside every snap zone
- **THEN** the window SHALL return to its saved pre-snap size and a natural position near the pointer

### Requirement: Preserve and verify window geometry
The system SHALL read back the resulting window frame and SHALL NOT report a requested size as successful unless both position and dimensions match within system tolerance.

#### Scenario: Window accepts requested geometry
- **WHEN** macOS and the target application accept the requested position and size
- **THEN** the placement SHALL be reported as successful

#### Scenario: Window is missing or refuses placement
- **WHEN** the target window disappears or cannot be moved to the requested geometry
- **THEN** the operation SHALL stop and report failure without claiming successful placement
