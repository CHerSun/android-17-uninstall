# Changelog

Changes follow [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and [Semantic Versioning](https://semver.org/spec/v2.0.0.html). The notes of each GitHub release are taken from this file.

## [0.1.0] - 2026-12-10

First release.

### Added

- `uninstall-for-user.dex`: removes a system app for one user on Android 17 without root. It calls the package service directly (`IPackageManager.deletePackageVersioned`), where `adb shell pm uninstall --user 0` now answers `Failure [only root can delete system app for a particular user]`.
- A reproducible build in `build.sh`, with the checksum of the tested build committed in `uninstall-for-user.dex.sha256`. CI rebuilds on Linux, macOS and Windows and fails on any difference.
- A release workflow: pushing a version tag builds the dex on GitHub, checks it against the tested checksum, and publishes it with a signed build provenance attestation.
- An agent runbook for the end-to-end install, `docs/agent-install.md`, and one for re-deriving the workaround, `docs/agent-research.md`.

### Tested

- Honor Magic 7, MagicOS 11.0.0.141, Android 17 (SDK 37), user build, locked bootloader. `com.hihonor.android.instantshare` was removed for user 0 with the exact dex in this release, restored with `pm install-existing`, and removed again.

### Known limitations

- Tested on one device only.
- Whether a system update or a factory reset brings a removed package back is not verified. If it does, run the tool again.
- An updated system app is marked uninstalled for the user; its update is not reverted. Not tested on an updated system app.
- Removing single components (`pm disable <package>/<component>`) is not possible over adb on Android 17; that check lives in the service itself.
