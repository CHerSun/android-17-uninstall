# android-17-uninstall

[![Release](https://img.shields.io/github/v/release/CHerSun/android-17-uninstall)](https://github.com/CHerSun/android-17-uninstall/releases/latest)
[![CI](https://github.com/CHerSun/android-17-uninstall/actions/workflows/ci.yml/badge.svg)](https://github.com/CHerSun/android-17-uninstall/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

Remove a preinstalled app from your own Android phone over USB, without root. On Android 17 the usual command for that stopped working:

```console
$ adb shell pm uninstall --user 0 com.example.preinstalled
Failure [only root can delete system app for a particular user]
```

This project is a 4 KB program that gets the same result by asking the phone's package service directly. It is not installed on the phone, and it changes nothing there except the one package you name.

## Why it exists

`pm uninstall --user 0 <package>` was the standard way to debloat a phone without root for years. Android 17 added a check to the `pm` command: removing a *system* app for a *single* user now requires root.

The check is in the command only. In the [Android 17 source](https://android.googlesource.com/platform/frameworks/base/+/94b4c163b7dfe5ce3607f7bb8456f9573f7de57d/services/core/java/com/android/server/pm/PackageManagerShellCommand.java#2286), `PackageManagerShellCommand.runUninstall()` prints that failure and gives up. The package service behind it has no such rule. It removes the app for any caller that holds the `DELETE_PACKAGES` permission, and the adb shell user has it. On the [Android 16 branch](https://android.googlesource.com/platform/frameworks/base/+/99b01a65cc4c104933788b3143285ab6bae65827/services/core/java/com/android/server/pm/PackageManagerShellCommand.java#2254) the same spot has no check, which is why the plain command still works there.

So the tool makes the call `pm` would have made, from a small program that runs with the same privileges as `adb shell`. It can do nothing you couldn't already do by typing commands. Shizuku and Canta reach the same service with more machinery in between; here nothing is installed on the phone.

## When to use it

| Your situation | What to use |
| --- | --- |
| Android 17 or newer, a preinstalled app, remove it for the main user | this tool |
| Android 16 or older | `adb shell pm uninstall --user 0 <package>`, no tool needed |
| An app you installed yourself | `adb shell pm uninstall <package>` |
| An app you only want hidden or stopped | `adb shell pm disable-user --user 0 <package>` (still works on Android 17) |
| You want more free storage | not this: the app's file stays in the system partition |
| A phone that isn't yours, or one managed by an employer | don't |

## What happens

- The same as "Uninstall" in the phone's settings, but for one user only. The app is marked as not installed for that user and its data is deleted, unless you pass `-k`. It disappears from the launcher, the share sheet and `pm list packages`. Other users and profiles keep their copy.
- Nothing on the phone's storage is changed and the app's file stays where it was. The removal survives a reboot.
- You can undo it at any time: `adb shell pm install-existing --user 0 <package>`.

## Before you start: what can go wrong

**The tool removes what you name.** The package service refuses some things on its own, among them an active device admin, the lock screen, apps under App Lock or screen pinning, and packages the phone's maker marked as not user-disableable. Everything else goes, including apps the phone needs in order to boot or to show its home screen. Removing one of those can leave a phone that only a factory reset fixes, which is also the realistic worst case on a phone with a locked bootloader.

So:

- Know what the package does before you remove it. [Universal Android Debloater](https://github.com/Universal-Debloater-Alliance/universal-android-debloater-next-generation) keeps lists of what is safe to remove on many phones.
- Remove one app at a time, and start with the obvious bloat.
- Keep the undo command at hand.

**USB debugging gives a computer broad control over the phone.** Authorize only your own computer, and switch USB debugging off when you are done.

There is no warranty. See [LICENSE](LICENSE).

## How to use it

You need a computer (Windows, macOS or Linux), a USB cable, `adb` from Google's SDK Platform-Tools, and the phone. No Android SDK, no root, no unlocked bootloader, no account.

### Let an AI agent do it

1. Open [docs/agent-install.md](docs/agent-install.md) and copy its whole contents. GitHub's **Raw** view gives you the plain text.
2. Paste it into any agent that can run shell commands on your computer, such as Claude Code, Codex, Gemini CLI, Cursor or ZCode.
3. Answer its questions. It installs `adb` if the computer lacks it, downloads and checks the tool, tells you how to switch on USB debugging, shows you the exact package names and waits for your yes before removing anything. It then checks the result and gives you the undo commands.

### By hand

1. **Install `adb`.** Download [SDK Platform-Tools](https://developer.android.com/tools/releases/platform-tools) for your system and unpack it, or use your package manager: `adb` on Debian, Ubuntu and Fedora, `android-tools` on Arch, `brew install --cask android-platform-tools` on macOS, `winget install Google.PlatformTools` on Windows.
2. **Switch on USB debugging on the phone.** Open *Settings → About phone* and tap *Build number* seven times. Then open *Developer options*, usually under *Settings → System*, and switch on *USB debugging*.
3. **Connect.** Plug the phone in and, on the phone, allow the *Allow USB debugging?* prompt. `adb devices` should now list it with the state `device`.
4. **Download the tool.** From the [latest release](https://github.com/CHerSun/android-17-uninstall/releases/latest), take `uninstall-for-user.dex` and `SHA256SUMS`, then check the download:

   ```console
   $ sha256sum -c SHA256SUMS
   uninstall-for-user.dex: OK
   ```

5. **Try the normal command first.** Run `adb shell pm uninstall --user 0 <package>`. If it prints `Success`, you are done. If it prints `Failure [only root can delete system app for a particular user]`, go on.
6. **Run the tool.**

   ```console
   adb push uninstall-for-user.dex /data/local/tmp/
   adb shell app_process -cp /data/local/tmp/uninstall-for-user.dex /system/bin r1.uninst.Main <package> <userId> [-k]
   ```

   | Argument | Meaning |
   | --- | --- |
   | `<package>` | the package name, for example `com.example.preinstalled` |
   | `<userId>` | `0` for the main user |
   | `-k` | optional: keep the app's data |

   Git Bash on Windows rewrites arguments that start with `/` into Windows paths. Put `MSYS_NO_PATHCONV=1 ` in front of each of the two commands.

7. **Check, and clean up.**

   ```console
   $ adb shell pm list packages --user 0 <package>     # prints nothing: removed for user 0
   $ adb shell pm list packages -u --user 0 <package>  # still prints it: the system copy is intact
   $ adb shell rm /data/local/tmp/uninstall-for-user.dex
   ```

### Reading the tool's output

```console
uid=2000 available before=true
RESULT: returnCode=1 msg=null
available after=false
```

Go by the `RESULT:` line, not by the exit code of `app_process`. `returnCode=1` means the app was removed. Any other value is a `PackageManager.DELETE_FAILED_*` code:

| `RESULT:` | Meaning |
| --- | --- |
| `returnCode=1` | Removed. |
| `returnCode=-1` | Not installed for that user, no such package, or a package the service protects, such as an app under App Lock. |
| `returnCode=-2` | The app is an active device admin. |
| `returnCode=-3` | The user is not allowed to uninstall apps. |
| `returnCode=-4` | Uninstalling it is blocked by a device owner or profile owner. |
| `returnCode=-5` | Aborted. |
| `returnCode=-6` | Other apps depend on a shared library hosted by this package. |
| `returnCode=-7` | The app is pinned to the screen, as in screen pinning or kiosk mode. |
| `returnCode=-8` | Removed for the user, but failed for the work profile that follows it. |
| `TIMEOUT` | No answer within 120 seconds. Check the state with the commands from step 7 before you retry. |

`msg=USER_ACTION_REQUIRED: ...` means the service wanted a confirmation dialog on the phone instead of removing the app silently. Nothing was removed. The adb shell user should not get this.

## Undo

```console
adb shell pm install-existing --user 0 <package>
```

The app comes back for that user. Its data is gone unless you used `-k`.

## Checking that a download is genuine

The tool runs with the privileges of `adb shell`, so you should know where your copy came from. Three things help:

1. **The checksum.** `sha256sum -c SHA256SUMS` shows that the file is complete and unmodified.
2. **The build is reproducible.** The same source gives the same file on every machine. The expected checksum is committed in the repository as [uninstall-for-user.dex.sha256](uninstall-for-user.dex.sha256), and it is the checksum of the build that was tested on a phone. CI rebuilds on every change, on Linux, macOS and Windows, and fails if the result differs. You can do the same yourself with `./build.sh`, which needs only a JDK.
3. **The release is built on GitHub.** Pushing a version tag makes GitHub Actions build the file, compare it with the committed checksum, and publish it with a signed *build provenance attestation*. With the [GitHub CLI](https://cli.github.com) you can check that your copy came from that workflow:

   ```console
   $ gh attestation verify uninstall-for-user.dex --repo CHerSun/android-17-uninstall
   ```

   GitHub also lists every attestation the workflow has created on the repository's [Attestations](https://github.com/CHerSun/android-17-uninstall/attestations) page. Each names the workflow run and the tag it was built from.

What you are trusting, and how to report a problem, is in [SECURITY.md](SECURITY.md).

## Tested on

| Date | Phone | Software | Build | Result |
| --- | --- | --- | --- | --- |
| 2026-12-09 and 2026-12-10 | Honor Magic 7 | MagicOS 11.0.0.141, Android 17 (SDK 37) | user build, locked bootloader | `com.hihonor.android.instantshare` removed for user 0, restored with `pm install-existing`, removed again |

That is one phone. Whether it works on yours depends on the maker's build of Android 17. Please add yours with the **Device report** issue template, whether it works or not.

## Limitations

- Removing a single component of an app (`pm disable <package>/<component>`) is not possible over adb on Android 17, because that check is in the service itself. Whole-app `pm disable-user` still works.
- Hiding apps (`pm hide`) and removing them for all users need root.
- It is not verified whether a system update or a factory reset brings a removed app back. If one does, run the tool again.
- For an app that has been updated, the update stays and the app is only marked uninstalled for the user. This was not tested on an updated system app.
- Only user 0, the main user, has been tested. For an app inside a work profile, find the profile's id with `adb shell pm list users` and pass it as `<userId>`.

## How it works

`adb shell` runs as the user `shell` (uid 2000). `app_process` starts a Java program as that same user, and such a program can call the framework's internal interfaces. The tool calls one of them, `IPackageManager.deletePackageVersioned`, with the flags `DELETE_SYSTEM_APP`, which makes the service mark a system app as uninstalled for a user instead of reverting its update, and `DELETE_KEEP_DATA` if you asked for `-k`. It waits for the service's callback and prints the result. The hidden classes it needs exist only as signatures at compile time. At run time the real ones come from the phone.

[docs/agent-research.md](docs/agent-research.md) explains how the workaround was found, and how to repeat the process if a later Android version closes it.

## Project layout

| Path | What |
| --- | --- |
| `src/r1/uninst/Main.java` | the whole program |
| `stubs/` | signatures of the hidden Android classes, for the compiler only |
| `build.sh` | compiles the sources into `build/uninstall-for-user.dex` |
| `uninstall-for-user.dex.sha256` | checksum of the build that was last tested on a phone |
| `.github/workflows/` | CI, and the release that builds and attests each version |
| `docs/agent-install.md` | runbook to paste into an agent: install and remove, end to end |
| `docs/agent-research.md` | runbook for re-deriving the workaround from scratch |

## Contributing, security, license

[CONTRIBUTING.md](CONTRIBUTING.md) explains how to build, test and change the tool. Questions and problems go to [issues](https://github.com/CHerSun/android-17-uninstall/issues), security problems to [SECURITY.md](SECURITY.md). The code is under the [MIT License](LICENSE). The stub signatures follow AOSP's interfaces, which are under the Apache License 2.0, and the build uses Google's R8 compiler, which is not part of the release file.
