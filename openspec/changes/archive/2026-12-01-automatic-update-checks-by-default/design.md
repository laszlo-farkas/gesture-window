# Design

## Context

The update preference is part of the persisted preferences model. The change affects its initial value, while saved user values remain the source of truth.

## Goals / Non-Goals

**Goals:** Make automatic checking useful on first launch without removing user control or the daily request limit.

**Non-Goals:** Change the release feed, check cadence, installer, or manual check behavior.

## Decisions

- Change only the fresh-install default to enabled. Existing persisted values are not migrated, so an explicit prior choice remains respected.
- Keep the daily throttle and manual Check Now path unchanged. A higher frequency would create unnecessary network requests; removing manual checks would reduce user control.

## Risks / Trade-offs

- Users may prefer no automatic network requests → Keep the preference visible and reversible; requests remain limited to once per day.

## Migration Plan

No migration. New preference stores receive the enabled default; existing stores keep their current value.
