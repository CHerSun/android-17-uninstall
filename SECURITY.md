# Security policy

## What you are trusting

`uninstall-for-user.dex` runs on your phone with the privileges of the adb shell user. A different file in its place could do anything an `adb shell` prompt can: remove, install and inspect apps, reach data that adb can read, and simulate input. So the question is whether your copy is the file this project built from its source.

Three things make that checkable:

1. **The build is reproducible.** The same source gives the same file, on every machine. CI builds it on Linux, macOS and Windows on every change, and fails when the result changes. You can build it yourself with `./build.sh`, which needs only a JDK.
2. **The tested build is on record.** [uninstall-for-user.dex.sha256](uninstall-for-user.dex.sha256) is the checksum of the build that was last tested on a real phone. A release is refused when its build differs from it, so a source change cannot reach users without someone having run it on a phone and committed its new checksum.
3. **Releases are built on GitHub.** Only `.github/workflows/release.yml` publishes the file. It builds from the tagged commit on a GitHub-hosted runner and signs a build provenance attestation, which you can check with `gh attestation verify uninstall-for-user.dex --repo CHerSun/android-17-uninstall`.

The program is one file, [src/r1/uninst/Main.java](src/r1/uninst/Main.java), with no network code and no file access. The dex contains nothing from third parties: R8 is the compiler that builds it and is not part of it.

## What the tool does on a phone

- It makes two calls to the phone's package service: `isPackageAvailable` to report the state before and after, and `deletePackageVersioned` for the package and user you pass. Nothing else.
- It does not root, unlock, or modify the system partition. It installs nothing and stays running for nothing. It is started once per package and exits.
- It is pushed to `/data/local/tmp/` and should be deleted after use. The agent runbook does that.

## The main risk is not a vulnerability

It is removing a package the phone needs. The package service refuses some packages, not all of them. This project does not keep a list of what is safe, and cannot know what a particular phone requires. Every removal can be undone with `adb shell pm install-existing --user 0 <package>`, as long as the phone still runs.

## Reporting a vulnerability

Please report it privately through GitHub: open the repository's **Security** tab and choose **Report a vulnerability**. You are also welcome to use it for a question that you would rather not discuss in public.

Things that count:

- a way to make a released file differ from what the source builds;
- a flaw in the workflows, the build script or the checksum pin that would let an untested build be published;
- a way to make the agent runbook remove something the user did not agree to;
- anything else that puts a phone or a computer at risk through this project.

Simple usage questions and "the phone refused my package" reports are better as ordinary issues.
