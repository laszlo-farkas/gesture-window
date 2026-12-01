# Design

## Context

See `proposal.md` for the motivation. The two apps have different data flows and permissions, but their security guides can share section names, disclosure wording, and credential-handling advice.

## Goals / Non-Goals

**Goals:**
- Keep both guides easy to compare and maintain using the same structure.
- Describe each app's actual local data handling, network requests, and macOS permissions.
- Set the new gesture defaults for new installs and migrate the prior shipped values for existing installs without changing unrelated bindings.

**Non-Goals:**
- Change either app's networking, permission use, or release credential setup.
- Migrate user-selected gestures other than the two old shipped defaults.

## Decisions

- Use the same headings and shared text in both security guides, with app-specific details only in the data, network, and permissions sections. This keeps future maintenance parallel without claiming the two apps have identical behavior.
- Track the gesture binding default version in UserDefaults. On the first load after this change, replace enabled three-finger up/down bindings only when they still equal the previous shipped volume-up/volume-down defaults; leave other assignments and disabled bindings alone.

## Risks / Trade-offs

- A user who deliberately chose the exact previous default actions cannot be distinguished from an untouched installation. The migration is limited to those two enabled bindings and runs once.
- Security disclosures can drift if one guide is later edited alone. Keep the section order and shared credential guidance aligned, and review both guides together.
