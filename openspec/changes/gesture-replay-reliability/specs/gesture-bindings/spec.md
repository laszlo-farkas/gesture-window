## ADDED Requirements

### Requirement: Cancel inconsistent or interrupted contact sequences
The recognizer SHALL avoid firing a gesture inferred from malformed, interrupted or replaced contact cohorts and preserve current Balanced distance thresholds for ordinary supported gestures.

#### Scenario: Invalid frame or interrupted unresolved stream
- **WHEN** an input is malformed or an unresolved cohort sees a backwards timestamp, gap greater than 0.5 seconds, or host stall
- **THEN** the recognizer SHALL cancel and require a valid empty frame before recognizing a new gesture.

#### Scenario: Sequential contacts
- **WHEN** a new contact replaces an already lifted participant during cohort formation, or a late contact changes the fixed cohort
- **THEN** the recognizer SHALL NOT infer a supported gesture from accumulated non-concurrent participants.

#### Scenario: Interrupted bridge restart
- **WHEN** the controller restarts the trackpad bridge with unresolved contact
- **THEN** it SHALL suppress recognition for the new generation's streams until valid empty frames establish their respective boundaries, without matching opaque device IDs between generations.

#### Scenario: Idle restart
- **WHEN** contact has fully lifted and a clean restart occurs
- **THEN** the current supported gesture recognition behavior SHALL remain available without requiring an extra gesture.
