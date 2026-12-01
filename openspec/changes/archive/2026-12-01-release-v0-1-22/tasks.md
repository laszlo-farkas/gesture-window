# Tasks

## 1. Prepare release version

- [x] 1.1 Bump `Scripts/Info.plist` to version 0.1.22 and verify the tag will match it.
- [x] 1.2 Update the defaults reference test to expect three-finger swipe up to maximize and swipe down to minimize.

## 2. Publish and verify

- [x] 2.1 Merge the version bump through the protected main branch and publish tag `v0.1.22`.
- [x] 2.2 Verify CI tests, signing, notarization, release assets, and the published ZIP checksum.

Release `v0.1.22` was published successfully. CI tests, Developer ID signing, notarization, Gatekeeper assessment, and ZIP checksum verification all passed.
