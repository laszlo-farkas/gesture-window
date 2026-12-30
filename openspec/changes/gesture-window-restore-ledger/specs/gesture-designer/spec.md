## ADDED Requirements

### Requirement: One-use synthetic previous-frame proposal
The pure model SHALL preserve a previous-frame proposal only for an exact, uniquely scoped fictional window observation and a single ledger owner.

#### Scenario: Prepare an exact previous-frame proposal
- **WHEN** a strictly newer fictional placement witness matches its unique planned target, identity, display and topology, with prior and target fully contained in unique displays
- **THEN** the ledger SHALL offer one opaque owner-bound ticket without running an action.

#### Scenario: Reject ambiguous scope
- **WHEN** original or target members are duplicated/missing, either rectangle straddles displays or lies partly offscreen, or the witness mismatches
- **THEN** the ledger SHALL reject the proposal.

#### Scenario: New witness supersedes old authority
- **WHEN** a newer observation revision is submitted for the same owner identity
- **THEN** prior authority SHALL be invalidated even if the new witness is invalid; the same revision SHALL NOT issue another ticket.

#### Scenario: Exact one-use take
- **WHEN** the current ticket is taken with exact current identity, observation revision, frame, display and topology epoch/snapshot
- **THEN** the ledger SHALL return the previous frame/display as a pure proposal and consume the ticket.
- **WHEN** any current-witness field mismatches, the active attempt SHALL reject and consume that ticket.
- **WHEN** a foreign, older or consumed ticket is supplied, it SHALL NOT consume a newer active ticket.

#### Scenario: No live authority
- **WHEN** the ledger is exercised
- **THEN** no actual window/display discovery, movement, configuration, gesture, permission or action execution SHALL occur.
