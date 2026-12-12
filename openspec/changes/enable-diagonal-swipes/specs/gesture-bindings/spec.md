## ADDED Requirements

### Requirement: Optional diagonal swipe gestures
Gesture Window SHALL list all four diagonal swipe directions for three, four and five fingers. It SHALL NOT emit a diagonal when the diagonal setting is off, including on upgrade. When enabled, the default three-finger diagonal swipes SHALL place the window under the pointer into the corresponding quarter on the target display.

#### Scenario: An unambiguous three-finger diagonal
- **WHEN** diagonal swipes are enabled and three fingers move clearly up-right and lift
- **THEN** the window under the pointer SHALL be placed in the top-right quarter with the default binding

#### Scenario: Existing settings and cardinal swipes
- **WHEN** a user upgrades, or makes a slightly angled cardinal swipe with diagonals enabled
- **THEN** previously saved assignments SHALL be retained and cardinal swipes SHALL retain their original recognition thresholds

#### Scenario: Ambiguous diagonal
- **WHEN** the participating fingers disagree or the movement lies between the cardinal and diagonal sectors
- **THEN** the movement SHALL NOT emit a diagonal trigger
