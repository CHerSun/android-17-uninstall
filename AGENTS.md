# For agents working on this repository

This file is about changing the project. If a user asked you to remove an app from a phone, you need [docs/agent-install.md](docs/agent-install.md) instead, and nothing here is required for that. To find this kind of workaround again from nothing, use [docs/agent-research.md](docs/agent-research.md).

## Build and verify

```console
./build.sh              # builds build/uninstall-for-user.dex, then checks it against the committed checksum
./build.sh --no-check   # builds without the check, for experiments
```

You need a JDK and bash. `build.sh` downloads the pinned R8 jar and verifies it. There is no Gradle and no Android SDK.

## The one rule that matters

`uninstall-for-user.dex.sha256` holds the checksum of the build that was last tested on a real phone. CI rebuilds on every change and fails when the result differs. The dex runs with adb shell privileges on other people's phones, so no source change reaches users before someone has run that exact build on a phone.

- A change under `src/` or `stubs/`, or to the compiler settings in `build.sh`, is finished only after a test on a phone and `./build.sh --pin`, with the new checksum committed in the same commit as the change. Any edit to a `.java` file changes the dex, including comments and moved lines.
- Never run `--pin` to make CI pass, and never edit the checksum file by hand.
- If you cannot test on a phone, leave the work as a draft pull request and say what is untested.
- Do not add files to the release by hand. Only `.github/workflows/release.yml` publishes.

## Conventions

- Keep the program small. One binder call, one callback, no dependencies. It is the reason people can read all of it before trusting it.
- `stubs/` holds signatures only. Each one must match the phone's real method exactly, taken from the AOSP source of the Android version in question.
- Match the existing style: short comments that say why, the same naming, no new structure without a reason.
- `README.md`, `docs/agent-install.md` and `.github/release-notes-footer.md` repeat commands. Keep them in agreement.
- User-visible changes get an entry in `CHANGELOG.md`.

## More

[CONTRIBUTING.md](CONTRIBUTING.md) has the full workflow, including how a release is made. [SECURITY.md](SECURITY.md) explains the trust model and how security problems are reported.
