# Security

## Reporting a vulnerability

Please do not report security vulnerabilities in public issues or discussions. Use GitHub's **Report a vulnerability** option on this repository to send a private report to the maintainers.

Include the affected version, macOS version, steps to reproduce, and any relevant logs with personal information removed. Please allow time for a fix before publicly disclosing a vulnerability.

## Privacy and permissions

Gesture Window processes raw trackpad contacts locally and discards them. It does not send touch data, analytics, or crash reports.

The app may request Accessibility access to control windows and send media keys, Input Monitoring to observe input needed for gesture handling, and Screen & System Audio Recording to capture screenshots. Review these permissions in System Settings and grant only the access needed for the features you use.

## Signing and release credentials

Never commit Apple app-specific passwords, Developer ID private keys or certificate exports, provisioning profiles, GitHub tokens, or local environment files. Release credentials belong in the repository's GitHub Actions `release` environment secrets. The workflow imports the signing certificate into a temporary Keychain and removes that Keychain when the job finishes.

The app's public Developer ID signing certificate identifies the publisher and is not a private key.

## If a credential is exposed

Revoke or rotate it immediately. Replace the affected GitHub Actions secret and review recent workflow runs. If a Developer ID private key was exposed, revoke the certificate with Apple and issue a replacement.
