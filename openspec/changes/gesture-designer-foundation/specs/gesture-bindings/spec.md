## ADDED Requirements

### Requirement: Resolve only a unique supported binding
The system SHALL resolve a recognized trigger only if it belongs to the existing 3–5 finger tap/swipe inventory, its diagonal setting permits it, and exactly one matching rule exists and that rule is enabled with a non-Nothing action.

#### Scenario: Ambiguous or unsupported trigger
- **WHEN** a recognized trigger is unsupported, disabled, or has duplicate matching rules
- **THEN** no system action SHALL be selected.

#### Scenario: Existing supported binding
- **WHEN** the recognized trigger has exactly one supported enabled rule
- **THEN** the existing action SHALL remain selected without changing recognition thresholds or storage.
