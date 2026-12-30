## ADDED Requirements

### Requirement: Action-free recognition lab
The designer SHALL offer deterministic generated samples for supported 3–5 finger taps/swipes and show recognizer results, cancellation and saved mapping status without executing actions or changing settings.

#### Scenario: Compare a short generated swipe
- **WHEN** a user compares Deliberate, Balanced and Responsive synthetic tuning
- **THEN** the recognizer SHALL use bounded deterministic preset thresholds for replay only and SHALL NOT modify live settings.

#### Scenario: Unavailable selection
- **WHEN** a planned gesture, context or unsupported finger count is supplied
- **THEN** no replay frames, persisted mapping or execution SHALL occur; two-finger choices SHALL NOT be available in the product.

#### Scenario: Conflicting binding
- **WHEN** more than one saved rule matches the selected or recognized trigger
- **THEN** the lab SHALL show conflict information and SHALL NOT choose an action.

#### Scenario: Hardware testing boundary
- **WHEN** the user uses the synthetic lab
- **THEN** no raw input capture, permission change, real system action or persisted frames SHALL be performed.
