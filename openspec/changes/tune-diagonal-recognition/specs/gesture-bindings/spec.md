## ADDED Requirements

### Requirement: Coordinated diagonal motion tolerance
When diagonals are enabled, a coordinated short diagonal SHALL be recognized.
A broader final angle SHALL qualify only if the early movement agreed with
the same diagonal and the participating fingers still support it. An axial
gesture SHALL keep its cardinal classification where there is no such
early diagonal evidence. Diagonal actions SHALL still wait for lift.

#### Scenario: An off-angle finish after a clear diagonal launch
- **WHEN** three to five fingers start in the same diagonal direction and finish slightly off-axis
- **THEN** the matching configured diagonal is recognized on lift

#### Scenario: An axis-led motion with the same endpoint
- **WHEN** the fingers start axially without early diagonal evidence and reach that endpoint
- **THEN** the existing cardinal thresholds apply
