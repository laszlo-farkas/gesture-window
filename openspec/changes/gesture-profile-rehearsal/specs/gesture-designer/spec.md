## ADDED Requirements

### Requirement: Rehearse profile context precedence without activation
The designer SHALL offer a fictional 3–5 finger tap/swipe profile rehearsal with exact application/global precedence and deterministic context conflict outcomes, independent of live runtime activation and preferences.

#### Scenario: Application and context precedence
- **WHEN** an exact sample application has matching rules
- **THEN** it SHALL override matching global rules, and a title-bar rule SHALL dominate a whole-window rule in that scope.

#### Scenario: Incomparable and disabled rules
- **WHEN** multiple maximal contexts overlap or the single winning rule is disabled
- **THEN** the resolver SHALL return ambiguity or disabled respectively without choosing a runnable action or falling back.

#### Scenario: Strict synthetic transport
- **WHEN** a canonical version-1 profile is exported and imported in memory
- **THEN** it SHALL preserve rules exactly within the limits and reject malformed, unknown, duplicate or unsupported data.
 
#### Scenario: Documented native gesture overlap
- **WHEN** a selected supported trigger potentially overlaps a documented macOS gesture
- **THEN** the designer SHALL label the possibility, without claiming detection of system settings, actual gestures or conflict.

#### Scenario: Rehearsal boundary
- **WHEN** the user changes example app, region or edge
- **THEN** there SHALL be no real app/window discovery, file import, permission request, live gesture capture, preference activation or action execution.
