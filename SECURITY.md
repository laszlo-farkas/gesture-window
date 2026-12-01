# Security

## Reporting a vulnerability

Please do not report security vulnerabilities in public issues or discussions. Use [private vulnerability reporting](https://github.com/laszlo-farkas/gesture-window/security/advisories/new) to contact the maintainers.

Include the affected app version, macOS version, steps to reproduce, and relevant logs with personal information removed. Please allow time for a fix before publicly disclosing the issue.

## Data handled by the app

Gesture Window processes raw trackpad contacts locally and discards them. It does not send touch data, analytics, or crash reports.

## Network connections

Update checks contact GitHub Releases. If an optional license endpoint is configured and a license key is entered, license validation sends the key and a SHA-256 hash of a locally generated installation ID to that HTTPS endpoint. License checks are repeated about once a week; offline use remains available.

## macOS permissions

Gesture Window may request Accessibility access to control windows and send media keys, Input Monitoring to observe input needed for gesture handling, and Screen & System Audio Recording to capture screenshots. Review these permissions in System Settings and grant only access needed for the features you use.

## Release credentials

Never commit `.env` files, Apple app-specific passwords, Apple ID passwords, Developer ID private keys or certificate exports, provisioning profiles, GitHub tokens, or notary credentials. Keep local release credentials in ignored local configuration. Store CI release credentials in the repository's GitHub Actions `release` environment, using Secrets for sensitive values and Variables only for non-sensitive values.

Release workflows should expose credentials only to the steps that need them and remove temporary signing material when the job finishes. Public signing metadata identifies the publisher; it is not a substitute for protecting the certificate's private key.

## If a credential is exposed

Revoke or rotate it immediately, replace the affected GitHub Actions environment value, and review recent workflow runs. If a Developer ID private key or certificate export was exposed, revoke the certificate with Apple and issue a replacement.
