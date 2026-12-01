# Design

## Context

Update discovery already uses the public release feed and daily check throttling. This change adds a verified installation path. The current implementation is in `Updates.swift`, `UpdateInstaller.swift`, and the `GestureWindowUpdater` helper target.

## Goals / Non-Goals

**Goals:** Prevent incomplete, tampered, incompatible, or unexpectedly signed downloads from replacing the installed app; make replacement recoverable if relaunch fails.

**Non-Goals:** Silent installation, background replacement while the app is running, or installation from untrusted release feeds.

## Decisions

- Download from HTTPS release assets using an ephemeral session, bounded timeouts, and a maximum archive size. HTTPS alone does not provide an independent archive integrity check.
- Require a SHA-256 sidecar and compare it with the downloaded archive before extraction. A missing or malformed checksum aborts installation.
- Validate bundle identifier, exact release version, executable presence, code signature, and expected Developer Team identifier before staging. This rejects validly compressed but wrong or improperly signed app bundles.
- Stage the validated bundle beside the installed app so replacement happens on the same volume. A small bundled helper waits for the main process to exit before moving the old bundle aside and installing the staged bundle.
- Keep the previous bundle until the new app launches successfully; restore and reopen the previous bundle if launch fails. In-place overwrite was considered but makes recovery from partial replacement unreliable.
- Require a writable install parent. Explain that the app should be moved to Applications when the location cannot be updated safely.

## Risks / Trade-offs

- A crash or power loss during filesystem moves can interrupt replacement → Keep moves same-volume, use a distinct backup path, and retain explicit rollback handling.
- A legitimate update can be rejected if its release assets or signing identity are misconfigured → Show actionable errors and keep the installed app untouched.
- The SHA-256 sidecar is published alongside its archive and is not an independent signing authority → Also verify the macOS code signature and pinned Developer Team identifier.

## Migration Plan

The update feed must publish the app archive and matching `.sha256` asset. The app bundle includes the updater helper. Existing installations remain in place; users can move a non-writable installation to Applications before installing updates.
