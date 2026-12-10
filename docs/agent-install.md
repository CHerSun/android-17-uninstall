# Agent runbook: remove a system app for one user, without root (Android 17)

You are helping someone remove preinstalled apps from their own Android phone. This runbook has everything you need. Work through the phases in order and keep the checks in them. The only prerequisite on the computer is `adb`, and nothing is installed on the phone.

Everything comes from one project. Links you will use:

| What | Link |
| --- | --- |
| The tool, latest release | `https://github.com/CHerSun/android-17-uninstall/releases/latest/download/uninstall-for-user.dex` |
| Its checksum, latest release | `https://github.com/CHerSun/android-17-uninstall/releases/latest/download/SHA256SUMS` |
| Project page | `https://github.com/CHerSun/android-17-uninstall` |

Commands are written for a POSIX shell: Linux, macOS, Git Bash on Windows. PowerShell equivalents are given where they differ.

## Background

Android 17 refuses to remove a preinstalled app, also called a system app, for a single user unless you are root:

```
Failure [only root can delete system app for a particular user]
```

That refusal lives in the `pm` command only. The package service behind it still does the removal for the adb shell user. `uninstall-for-user.dex` is a 4 KB program that asks the service directly. It is pushed to the phone, started once per package with `app_process`, and deleted again. It runs with the same privileges as `adb shell`, has no network code, and changes nothing but the package it is given.

The removal is the same as "Uninstall" in the phone's settings, for one user. It can be undone at any time with `adb shell pm install-existing --user 0 <package>`.

## Rules

1. **It is the user's own phone.** If it turns out not to be, or an employer manages it, stop.
2. **Remove only what the user named, and only after they confirmed the package names.** Show the exact names and wait for a yes. For a list, one confirmation of the whole list is enough.
3. **Never remove packages the phone depends on.** Refuse, and explain what would break, if the request matches any of these. Do it only if the user insists after that:
   - `android`, `com.android.systemui`, `com.android.settings`, `com.android.keyguard`
   - `com.android.shell`, `com.android.permissioncontroller`, `com.android.packageinstaller`
   - `com.android.phone`, `com.android.incallui`, `com.android.server.telecom`, `com.android.providers.telephony`, `com.android.networkstack`, `com.android.se`, `com.android.ims`, and the maker's own telephone, SIM and network packages
   - `com.android.providers.*`
   - the home screen app: `com.android.launcher3`, `com.google.android.apps.nexuslauncher`, `com.hihonor.android.launcher`, `com.huawei.android.launcher`, `com.sec.android.app.launcher`, `com.miui.home`, `com.oppo.launcher`
   - the only keyboard on the phone: `com.android.inputmethod.latin`, `com.google.android.inputmethod.latin`, the maker's own keyboard
   - `com.android.webview`, `com.google.android.webview`
   - `com.google.android.gms`, `com.android.vending`: Google Play services and the Play Store, which most apps depend on

   If you cannot tell what a package does from its name and a quick search, say so and let the user decide. You do not vouch for packages you don't know.
4. **Stay on this path.** No root, no unlocked bootloader, no Shizuku, nothing installed on the phone, and the tool comes only from the links above. If this method fails, stop and report. Do not improvise another way around the phone's protections.
5. **Report what actually happened.** Quote the tool's `RESULT:` line for every package. Never claim a removal without the check in phase 7.

## Phase 1: what the user wants removed

Ask, if they haven't said: which apps, and whether the app's data should be kept. The names as they appear on the screen are fine for now; package names come in phase 5. If the user gives a list of package names, keep it as given.

## Phase 2: get `adb` onto this computer

```sh
adb version
```

If that works, go on to phase 3. Otherwise install it, with the user's agreement, using what the computer already has:

| System | Command |
| --- | --- |
| Windows | `winget install --id Google.PlatformTools --accept-source-agreements --accept-package-agreements` |
| Windows with Scoop | `scoop install adb` |
| macOS with Homebrew | `brew install --cask android-platform-tools` |
| Debian or Ubuntu | `sudo apt install adb` |
| Fedora | `sudo dnf install adb` |
| Arch | `sudo pacman -S android-tools` |
| any system, by hand | download the *SDK Platform-Tools* zip from `https://developer.android.com/tools/releases/platform-tools` and unpack it. `adb` is inside. |

Then run `adb version` again. On Windows the current shell may not see the new install yet. Look for `adb.exe` under `%LOCALAPPDATA%\Microsoft\WinGet\Links` after winget, or under `%USERPROFILE%\scoop\shims` after Scoop, and use the full path. From here on, `adb` means whatever works on this computer.

## Phase 3: download the tool and check it

Use a new directory, so that nothing gets overwritten:

```sh
mkdir -p uninstall-for-user
cd uninstall-for-user
curl -fL -o uninstall-for-user.dex https://github.com/CHerSun/android-17-uninstall/releases/latest/download/uninstall-for-user.dex
curl -fL -o SHA256SUMS https://github.com/CHerSun/android-17-uninstall/releases/latest/download/SHA256SUMS
sha256sum -c SHA256SUMS        # must print: uninstall-for-user.dex: OK
```

The same in PowerShell:

```powershell
New-Item -ItemType Directory uninstall-for-user; cd uninstall-for-user
Invoke-WebRequest https://github.com/CHerSun/android-17-uninstall/releases/latest/download/uninstall-for-user.dex -OutFile uninstall-for-user.dex
Invoke-WebRequest https://github.com/CHerSun/android-17-uninstall/releases/latest/download/SHA256SUMS -OutFile SHA256SUMS
Get-Content SHA256SUMS                                # the expected checksum
Get-FileHash uninstall-for-user.dex -Algorithm SHA256 # must show the same
```

If the checksum differs, delete both files and stop. Do not use them and do not look for the tool somewhere else. If macOS has no `sha256sum`, use `shasum -a 256 -c SHA256SUMS`.

To tell the user which version this is:

```sh
curl -fsSL https://api.github.com/repos/CHerSun/android-17-uninstall/releases/latest | grep '"tag_name"'
```

If the GitHub CLI is already installed, also check where the file was built. Do not install it just for this:

```sh
gh attestation verify uninstall-for-user.dex --repo CHerSun/android-17-uninstall
```

## Phase 4: prepare the phone

Send this to the user, in your own words if you prefer:

> 1. Connect the phone to this computer with the USB cable.
> 2. On the phone, open **Settings → About phone** and tap **Build number** seven times, until it says you are a developer.
> 3. Go back one screen and open **Developer options**. It is often under **Settings → System**, on some phones under **Additional settings**. Switch on **USB debugging**.
> 4. The phone will ask **Allow USB debugging?**. Tick **Always allow from this computer** and tap **Allow**.
> 5. Leave the phone unlocked and tell me when this is done.

Menu names differ between brands. If the user cannot find it, look up "<brand> enable USB debugging".

Then check:

```sh
adb devices
```

The phone must be listed with the state `device`:

```
List of devices attached
SERIAL	device
```

- `unauthorized`: the prompt on the phone was not answered. Ask the user to do step 4 again.
- `offline`, or nothing listed: another cable or USB port usually helps, and the cable must be a data cable. On Windows, the phone's maker may require its USB driver. On Linux, `no permissions` means the current user may not use the USB device. Installing `adb` from the distribution's package brings the needed rules.
- More than one device: add `-s SERIAL` to every `adb` command from here on.

Now collect a few facts, for the checks below and for the report:

```sh
adb shell getprop ro.build.version.release     # the Android version
adb shell getprop ro.build.version.sdk         # 37 is Android 17
adb shell getprop ro.product.manufacturer
adb shell getprop ro.product.model
adb shell id
adb shell pm list users
```

`adb shell id` should say `uid=2000(shell)`. If it says `uid=0(root)`, the phone is rooted and this tool is not needed. Say so and use the plain commands. `pm list users` names the users and profiles. The main user is the line that starts with `UserInfo{0:`. An app inside a work profile belongs to that profile's number, which replaces `0` below.

## Phase 5: look at what is to be removed

Go through the user's list one app at a time.

**Find the package name.** If the user named an app by its on-screen name, the package name is often clear from the list of installed packages:

```sh
adb shell pm list packages -s --user 0    # preinstalled apps installed for the main user
adb shell pm list packages --user 0       # everything installed for the main user
```

If you cannot tell which package an app is, ask the user to open it and leave it in the foreground, then run:

```sh
adb shell dumpsys activity activities | grep -E 'topResumedActivity|mResumedActivity'
```

The package name usually stands before the `/`. Ask the user to confirm that the package you found is the app they mean.

**Check what kind of app it is.** Replace `<package>`, and `0` by the profile's number if the app is not in the main user:

```sh
adb shell pm list packages -s -u --user 0 <package>   # prints it: a preinstalled (system) app
adb shell pm list packages --user 0 <package>         # prints it: installed for user 0
```

- Neither prints it: the package is not on the phone. Tell the user and drop it.
- Only the second prints it: the user installed this app. Remove it with the normal command, no tool: `adb shell pm uninstall --user 0 <package>`.
- Only the first prints it: a preinstalled app that is already gone for this user. Nothing to do.
- Both print it: this is the case the tool is for. Go on.

**Check that it is safe.** Go through rule 3 for this package.

**Get the yes.** Show the user the final list of package names and what each one is. Say that the app's data will be deleted, or kept if they asked for that. Wait for a clear yes before phase 6.

## Phase 6: remove

Try the normal command first, for one package:

```sh
adb shell pm uninstall --user 0 <package>
```

- `Success`: done. This is what happens on Android 16 and older.
- `Failure [only root can delete system app for a particular user]`: this is Android 17's refusal. Continue below.
- Any other `Failure [...]` or `Error: ...`: stop. Show the message to the user. The phone has a reason of its own, and this tool is not for getting around that.

For the second case, use the tool. On Git Bash, put `MSYS_NO_PATHCONV=1 ` in front of each of these two commands.

```sh
adb push uninstall-for-user.dex /data/local/tmp/uninstall-for-user.dex
adb shell app_process -cp /data/local/tmp/uninstall-for-user.dex /system/bin r1.uninst.Main <package> 0
```

Push once, then run the second command once per package. To keep the app's data, add `-k` at the end. The output to expect:

```
uid=2000 available before=true
RESULT: returnCode=1 msg=null
available after=false
```

Read the `RESULT:` line and ignore the exit code of `app_process`:

| `RESULT:` | Meaning | What to do |
| --- | --- | --- |
| `returnCode=1` | Removed. | Phase 7. |
| `returnCode=-1` | Not installed for that user, no such package, or the service protects it: App Lock, a protected or system-required app. | Tell the user. Do not retry. |
| `returnCode=-2` | The app is an active device admin. | The user has to deactivate it first, if they still want to. |
| `returnCode=-3` or `-4` | The user is not allowed to uninstall apps, or a device owner blocks it. | The phone or an employer's policy forbids it. Stop. |
| `returnCode=-5` to `-8` | Aborted, a shared library is in use, the app is pinned to the screen, or it failed for a work profile. | Report it. |
| `TIMEOUT` | No answer within 120 seconds. | Run the phase 7 check before trying again. |
| `msg=USER_ACTION_REQUIRED: ...` | The service wants a confirmation on the phone instead. Nothing was removed. | Tell the user. |
| `ERROR: ...`, or no `RESULT:` line | The tool could not run. | See "When something goes wrong". |

If the output says `available before=false`, the package was not installed for that user in the first place.

## Phase 7: check, clean up, report

For each removed package:

```sh
adb shell pm list packages --user 0 <package>       # prints nothing: it is gone for user 0
adb shell pm list packages -u --user 0 <package>    # prints it: the preinstalled copy is still there
```

Then leave the phone as you found it. On Git Bash, with `MSYS_NO_PATHCONV=1 ` in front:

```sh
adb shell rm -f /data/local/tmp/uninstall-for-user.dex
```

Finally tell the user:

- what was removed, with the phone model and the Android version;
- the undo command for each package: `adb shell pm install-existing --user 0 <package>`;
- to switch USB debugging off again in Developer options, and to revoke this computer's authorization there if they don't plan to use adb again;
- that if a system update brings an app back, the same steps remove it again.

## When something goes wrong

| What you see | What to do |
| --- | --- |
| `adb: more than one device/emulator` | Several devices are attached. Use `-s SERIAL`. |
| The phone shows as `offline` or `unauthorized`, or not at all | See phase 4. |
| `adb` cannot find the local file | Use the path as this shell sees it. On Git Bash that means `C:/...`, not `/c/...`, when `MSYS_NO_PATHCONV=1` is set. |
| The tool does not start, or reports that the class `r1.uninst.Main` is missing | The dex did not arrive intact. Compare `adb shell sha256sum /data/local/tmp/uninstall-for-user.dex` with `SHA256SUMS`, then push it again. |
| The output has `NoSuchMethodError`, `ClassNotFoundException`, or `ERROR:` with a `SecurityException` | This phone's Android differs from what the tool was built against. The tool does not work on this phone. Report it as described below. |
| The phone misbehaves afterwards | A removed app was needed. Undo one package at a time with `adb shell pm install-existing --user 0 <package>`, starting with the most likely one, until the phone is fine. |

If the tool does not work on this phone, offer to file a **Device report** at `https://github.com/CHerSun/android-17-uninstall/issues/new/choose`, with the phone model, the Android version, the package, and the exact `RESULT:` or error line. Ask before posting anything, and leave out serial numbers.
