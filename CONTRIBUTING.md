# Contributing

Questions, bug reports and pull requests are welcome in [issues](https://github.com/CHerSun/android-17-uninstall/issues) and pull requests. Two kinds of change are treated differently:

- **Everything that does not alter the dex**: documentation, workflows, scripts. Ordinary pull requests.
- **Changes to the program or to how it is built**: anything under `src/` or `stubs/`, and the compiler settings in `build.sh`. These have to be tested on a real phone before they can be merged. See below.

## Build

You need a JDK and bash. CI uses JDK 21 and 25, and 17 and 27 are known to give the same dex. No Android SDK, Gradle or emulator.

```console
$ ./build.sh
built build/uninstall-for-user.dex: 4020 bytes, sha256 10103864383fa4d2324abc82ee4e62c1a1fca1c0496e0d67819e75e4df79f84d
OK: identical to the known-good build in uninstall-for-user.dex.sha256
```

The script downloads the pinned R8 jar to `~/.cache/android-17-uninstall/` the first time and verifies its checksum. To use a copy you already have, set `R8_JAR=/path/to/r8-9.6.1.jar`. A different R8 version is a change to how the dex is built, so change the version and checksum in `build.sh` if you need one.

`./build.sh --no-check` builds without the checksum check, for experiments.

## Test

CI runs on every pull request:

- a build on Linux, macOS and Windows with JDK 21 and with JDK 25, each of which has to produce the dex with the committed checksum;
- `shellcheck` on the shell scripts;
- a check that the newest `CHANGELOG.md` entry yields release notes.

There are no unit tests: the program is one binder call, and nothing short of a phone can exercise it.

## Changing the program

`uninstall-for-user.dex.sha256` is the checksum of the build that was last tested on a phone. That is what makes a released file trustworthy, so the rule is strict. Any change to a `.java` file alters the dex, because the dex records line numbers: moving a line or adding a comment is a change too.

1. Make the change and build it with `./build.sh --no-check`.
2. Test the result on a real phone. Remove a package you can get back, check that it is gone, bring it back with `pm install-existing`, and check that it is back. If your change touches anything beyond that path, test that as well.
3. Run `./build.sh --pin`, and commit the new checksum together with the change it belongs to.
4. In the pull request, describe the test: the phone, the Android build, the package, and the output you got.

If you cannot test on a phone, open the pull request as a draft and say so. Do not run `--pin` to make CI pass. Someone with a phone can finish the test, and CI will tell them if the build they tested is the build you wrote.

`docs/agent-research.md` describes how to find this kind of workaround, which is where a change to the program usually starts.

## Changing documentation

- `README.md`, `docs/agent-install.md` and `.github/release-notes-footer.md` repeat some commands. Change them together.
- Add user-visible changes to `CHANGELOG.md` under a `## [Unreleased]` heading.

## Making a release

1. In `CHANGELOG.md`, turn the `## [Unreleased]` section into `## [x.y.z] - YYYY-MM-DD`.
2. Wait for CI on `main` to pass. CI checks that the changelog entry produces release notes.
3. Tag and push:

   ```console
   git tag -a vx.y.z -m "vx.y.z"
   git push origin vx.y.z
   ```

The release workflow builds the dex, refuses it unless it matches the committed checksum, signs a provenance attestation, and publishes a GitHub release with `uninstall-for-user.dex` and `SHA256SUMS`. The release notes are the changelog section. Nothing is built or uploaded from a developer's machine.

The release is started by pushing the tag, and that matters: the provenance attestation records the tag and its commit as the source of the file. Do not publish by hand from a developer's machine, and do not start the workflow in another way for a tag.

If a run fails for a passing reason, re-run it from the Actions page or with `gh run rerun <run id> --failed`. If the workflow itself is broken, fix it on `main`. As long as no release was published, the tag can be replaced, so that the release is built from a commit whose workflow works:

```console
$ git push origin :refs/tags/vx.y.z
$ git tag -d vx.y.z
$ git tag -a vx.y.z -m "vx.y.z"
$ git push origin vx.y.z
```

Versions follow [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
