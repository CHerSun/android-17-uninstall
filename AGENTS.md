# For agents working on this repository

This file is about changing the project. If a user asked you to remove an app from a phone, use [docs/agent-install.md](docs/agent-install.md) instead. How the workaround was found is in [docs/agent-research.md](docs/agent-research.md).

- Build with `./build.sh`. It needs a JDK and bash, and nothing else: no Android SDK, no Gradle. The result is `build/uninstall-for-user.dex`.
- The program is one file, `src/r1/uninst/Main.java`, plus `stubs/`: signature-only declarations of the hidden Android classes it calls. Keep both small. A stub has to match the phone's real method exactly, or the call fails on the phone.
- The dex runs with the privileges of `adb shell` on other people's phones. Test any change to `src/`, `stubs/` or `build.sh` on a real phone before it is released.
- A release is made by pushing a version tag. `.github/workflows/release.yml` builds and publishes it; nothing is built or uploaded from a developer's machine.
- Keep the documentation short and aimed at who reads it: the README at end users, the runbooks at agents.
