## ADDED Requirements

### Requirement: Rehearse bounded window grid geometry and group proposals
The designer SHALL offer pure illustrative custom grids and invented mixed-scale display layouts without accessing actual screens, windows, settings or activation.

#### Scenario: Weighted grid on a synthetic display
- **WHEN** a valid grid and cell or span are selected
- **THEN** the planner SHALL partition inward-aligned visible bounds in deterministic backing pixels, honoring weights and gaps.

#### Scenario: Ambiguous display or invalid geometry
- **WHEN** display topology overlaps, an example window has no unique positive maximum overlap, or grid/cell geometry is invalid
- **THEN** the planner SHALL fail without guessing a destination or emitting partial geometry.

#### Scenario: Whole group proposal
- **WHEN** all group members target distinct non-overlapping rectangles and satisfy supplied size constraints
- **THEN** the planner SHALL return the complete proposed group in deterministic order.
- **WHEN** a member conflicts or is invalid
- **THEN** no partial group SHALL be produced.

#### Scenario: Conditional restore rehearsal
- **WHEN** exact current proposed targets and display topology still match the original plan
- **THEN** the model MAY return the original rectangles as a pure restore proposal.
- **WHEN** either group or topology has changed
- **THEN** no restore proposal SHALL be returned.

#### Scenario: No activation authority
- **WHEN** the user changes illustrative grid, gap or sample constraints
- **THEN** no real windows, screen configuration, settings, actions, gestures, permission, or runtime placement SHALL be accessed or changed.
