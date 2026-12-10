# Agent runbook: re-derive the workaround from scratch

Use this when the tool stops working on a phone or an Android version, or when you need the same kind of workaround for another `adb shell` command that started to refuse. It records what the current workaround is made of, and the procedure that leads to such a workaround, so that the work can be repeated from nothing.

It has three parts: what the workaround is made of, the procedure, and its limits.

## Part 1: what the current workaround is made of

### The three pieces

| Piece | What it is | Where |
| --- | --- | --- |
| `pm` | The code behind the `pm` and `cmd package` commands, `PackageManagerShellCommand`. It parses the arguments and applies rules of its own before it asks the service for anything. The caller is the `shell` user. | AOSP, `services/core/java/com/android/server/pm/PackageManagerShellCommand.java` |
| `IPackageManager` | The Binder interface of the package service. `pm` and every app go through it. | AOSP, `core/java/android/content/pm/IPackageManager.aidl`. Most of the removal logic is in `services/core/java/com/android/server/pm/DeletePackageHelper.java`. |
| `app_process` | The program on the phone that starts a Java main class outside an app. Started from `adb shell`, it runs as the user `shell` (uid 2000) and can call the framework's non-public interfaces. Shizuku is built on the same fact. | On every phone: `/system/bin/app_process` |

### What Android 17 changed

Line links point at `android17-release`, commit `94b4c163`.

In [`runUninstall()`](https://android.googlesource.com/platform/frameworks/base/+/94b4c163b7dfe5ce3607f7bb8456f9573f7de57d/services/core/java/com/android/server/pm/PackageManagerShellCommand.java#2281), for a system app and a single user:

```java
final boolean isSystem =
        (info.applicationInfo.flags & ApplicationInfo.FLAG_SYSTEM) != 0;
if (isSystem) {
    if (Binder.getCallingUid() != Process.ROOT_UID) {
        pw.println("Failure [only root can delete system app for a "
                + "particular user]");
        return 1;
    }
    flags |= PackageManager.DELETE_SYSTEM_APP;
}
mInterface.getPackageInstaller().uninstall(new VersionedPackage(packageName,
                versionCode), null /*callerPackageName*/, flags,
        receiver.getIntentSender(), translatedUserId);
```

On [`android16-release`](https://android.googlesource.com/platform/frameworks/base/+/99b01a65cc4c104933788b3143285ab6bae65827/services/core/java/com/android/server/pm/PackageManagerShellCommand.java#2254) the same place has the `isSystem` block without the `ROOT_UID` test. The check is new in 17, and it sits in the command.

### Why calling the service still works

The tool calls [`IPackageManager.deletePackageVersioned`](https://android.googlesource.com/platform/frameworks/base/+/94b4c163b7dfe5ce3607f7bb8456f9573f7de57d/core/java/android/content/pm/IPackageManager.aidl#251), one level below where `pm` enters. It ends up in [`DeletePackageHelper.deletePackageVersionedInternal`](https://android.googlesource.com/platform/frameworks/base/+/94b4c163b7dfe5ce3607f7bb8456f9573f7de57d/services/core/java/com/android/server/pm/DeletePackageHelper.java#721), which asks for a permission, not for root:

- `enforceCallingOrSelfPermission(DELETE_PACKAGES)` at line 724. The `shell` user holds that permission. It is how `pm` itself is allowed to uninstall anything.
- [`isCallerAllowedToSilentlyUninstall`](https://android.googlesource.com/platform/frameworks/base/+/94b4c163b7dfe5ce3607f7bb8456f9573f7de57d/services/core/java/com/android/server/pm/DeletePackageHelper.java#977) returns `true` for root and shell, so no confirmation dialog is requested.
- There is no test of the caller's uid for system apps.
- `DELETE_SYSTEM_APP` (`0x4`) tells [`deletePackageX`](https://android.googlesource.com/platform/frameworks/base/+/94b4c163b7dfe5ce3607f7bb8456f9573f7de57d/services/core/java/com/android/server/pm/DeletePackageHelper.java#485) to mark the app uninstalled for that user and delete its data, instead of treating the call as "revert to the factory version".

The same method does refuse some things, and those refusals are real protections:

| Refused | Code | Where in `deletePackageVersionedInternal` |
| --- | --- | --- |
| A package under App Lock | `-1` | line 737 |
| The base app of a locked task, as in screen pinning | `-7` | line 757 |
| An active device admin | `-2` | line 809 |
| A protected package | `-1` | line 822 |
| A system-required package the caller may not control | `-1` | line 835 |
| A user with `DISALLOW_UNINSTALL_APPS` | `-3` | line 855 |
| A package with uninstall blocked for the user | `-4` | line 866 |
| Failure in a child profile that follows the user | `-8` | line 903 |

Further down, in [`deletePackageLIF`](https://android.googlesource.com/platform/frameworks/base/+/94b4c163b7dfe5ce3607f7bb8456f9573f7de57d/services/core/java/com/android/server/pm/DeletePackageHelper.java#389), a system app that holds `CONTROL_KEYGUARD` is never deleted, and [`deletePackageX`](https://android.googlesource.com/platform/frameworks/base/+/94b4c163b7dfe5ce3607f7bb8456f9573f7de57d/services/core/java/com/android/server/pm/DeletePackageHelper.java#122) refuses a package that does not exist (`-1`) and one that hosts a shared library in use (`-6`).

These lists are what AOSP does at that commit. A maker's build can differ, and so can the next Android version.

### The toolchain

| Tool | Used for | Pinned how |
| --- | --- | --- |
| A JDK | `javac --release 8` compiles `stubs/` and then `src/` into class files | Not pinned. CI builds with JDK 21 and 25 on three systems and checks that the result is the same |
| The R8 jar | Contains D8, which turns the class files into one dex | Version and SHA-256 are in `build.sh`, which downloads it and verifies it |
| `app_process` | Runs the dex on the phone | Whatever the phone has |
| `adb` | Pushes the dex and starts `app_process` | Whatever the computer has |

No Android SDK is needed. `stubs/` takes the place of `android.jar` for the few methods the tool calls.

## Part 2: the procedure

Follow the steps in order. Each one ends with something you can check.

### 1. Reproduce the refusal and copy it exactly

Run the built-in command and keep the complete output. The text of the refusal is the key for step 2. Also record the environment:

```sh
adb shell id                                      # expected: uid=2000(shell)
adb shell getprop ro.build.version.release
adb shell getprop ro.build.version.sdk
adb shell getprop ro.build.fingerprint
adb shell getprop ro.build.type                   # user, userdebug or eng
```

### 2. Find the code that prints it

The source of the phone's Android version is on `android.googlesource.com/platform/frameworks/base`, in the branch `android<N>-release`, where `N` is the Android version: `37` for the SDK level means 17. `cs.android.com` searches it, and `github.com/aosp-mirror/platform_frameworks_base` mirrors it.

Search for the message. It may be split across string literals, so search for a short piece of it, such as `only root can delete system app`. Write down the file, the method and the line, for every place the text occurs.

### 3. Decide which kind of check it is

| The code that refuses | Kind of check | Does calling the service directly help? |
| --- | --- | --- |
| Returns before it calls the service, after testing `Binder.getCallingUid()`, the user id, or an argument | A rule in the command | Yes |
| Is in the service and tests the caller's uid | A rule in the service | No. The service is what you would be calling |
| Is `enforceCallingPermission` for a permission the `shell` user lacks | A permission | No |
| Is nowhere in the Java code, while `adb logcat` shows `avc: denied` | SELinux | No |

Only the first kind can be bypassed from `adb shell`. For every other kind, stop here and report that it cannot be done over adb.

### 4. Read what the command would have done

Keep reading below the check. Which service method would it have called, with which arguments and flags, and where does each of them come from? Follow that method down through the service until you reach a call that carries no rule of its own. That call is the candidate.

Here the command calls `IPackageInstaller.uninstall(...)`, which goes through an installer session and ends in `IPackageManager.deletePackageVersioned`. That last call is the candidate, and it is what the tool calls.

### 5. Read the candidate's own checks

Starting from the candidate's Binder entry, list every check against the caller: permissions, tests of the uid, cross-user checks, user restrictions. For each, find out whether the `shell` user passes it. A permission test is answered by the permissions of the package `com.android.shell`, which `adb shell dumpsys package com.android.shell` lists. A uid test is answered by the code. If the `shell` user fails any check, stop.

### 6. Write the smallest caller

1. For every hidden class the call touches, add a signature-only stub under `stubs/`: the same package, the same name, the same method signatures including `throws`, with empty bodies. Copy the signatures from the `.aidl` or `.java` file of the same Android version.
2. Use them in `src/r1/uninst/Main.java`: get the service with `ServiceManager.getService("package")`, wrap it with `IPackageManager.Stub.asInterface(...)`, make the call, and wait for the callback.
3. Build with `./build.sh --no-check`. The result is `build/uninstall-for-user.dex`.

What was learned writing the stubs for this tool:

- A stub whose signature differs from the phone's real method compiles fine and fails only on the phone, with `NoSuchMethodError`.
- The Binder transaction codes come from the phone's own generated `Stub` class, so the order of the methods in the interface does not matter.
- For a callback, subclass the interface's `Stub` and implement every method of the interface. The callback is `oneway`, so block on a latch, with a timeout.
- Copy flag values from `PackageManager.java` of the same version. Do not take them from memory.
- The stubs are compiled only to compile against. They are never put into the dex, because the real classes are on the phone.

### 7. Run it on the phone

Start with a package that is easy to get back.

```sh
adb push build/uninstall-for-user.dex /data/local/tmp/uninstall-for-user.dex
adb shell app_process -cp /data/local/tmp/uninstall-for-user.dex /system/bin r1.uninst.Main <package> 0
```

Expected: `RESULT: returnCode=1`. On Git Bash, put `MSYS_NO_PATHCONV=1 ` in front of both commands.

What helps while investigating:

| Command | Shows |
| --- | --- |
| `adb shell service list` | The Binder services and the names of their interfaces |
| `adb shell cmd package help` | What `pm` accepts on this phone |
| `adb shell dumpsys package <package>` | The package's flags and its installed state for every user |
| `adb shell pm list packages -u --user 0 <package>` | The package even when it is uninstalled for the user |
| `adb logcat` | Exceptions from `app_process`, with stack traces |

### 8. Confirm, undo, confirm again

```sh
adb shell pm list packages --user 0 <package>        # prints nothing: removed
adb shell pm list packages -u --user 0 <package>     # still prints it: the system copy is intact
adb shell pm install-existing --user 0 <package>     # undo
adb shell pm list packages --user 0 <package>        # prints it again: restored
```

Remove it again, reboot the phone, and check that it is still gone.

### 9. Record what you learned

- Run `./build.sh --pin` for the build you tested, and commit the new checksum together with the change it belongs to.
- Add the phone to "Tested on" in `README.md`, add an entry to `CHANGELOG.md`, and update this file if the mechanism is not the one described here.
- In the pull request, name the phone, the build, and the output you got.

## Part 3: limits

**What would make this stop working.** The service could start refusing the `shell` user for system apps. Then it is over for adb without root, and the honest answer is "not possible over adb". A maker's framework can also differ from AOSP, and `app_process` could stop being able to use non-public interfaces. In each case, report it, update the status in `README.md`, and stop there.

**What this is not.** It stays inside what `adb shell` is already allowed to do. It is not a privilege escalation: when a permission check or SELinux says no, that is final. Do not move on to root, an unlocked bootloader, or exploits, and do not work on a phone whose owner did not ask for this.

**What it leaves the user responsible for.** The service removes any package it does not protect itself. The one who chooses the package is responsible for it, and the tool has no list of what is safe.
