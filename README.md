# android-17-uninstall

On Android 17, `adb shell pm uninstall --user 0 <package>` refuses to remove a system app: `Failure [only root can delete system app for a particular user]`. This tool does the same uninstall without root. Use it when you want to remove a preinstalled app from your own phone, for example to debloat it.

USB debugging gives a computer wide control over your phone, so switch it on only for this and off again afterwards. The tool runs with that access, so make sure your copy is genuine: every release is built on GitHub, and `gh attestation verify uninstall-for-user.dex --repo CHerSun/android-17-uninstall` proves that a file came from there.

To get an app back: `adb shell pm install-existing --user 0 <package>`.

## How to use

**With an AI agent.** Copy [docs/agent-install.md](docs/agent-install.md) into any agent that can run shell commands. It installs `adb` if needed and tells you what to do on the phone.

**By hand.**

1. Install [`adb`](https://developer.android.com/tools/releases/platform-tools) and switch on USB debugging in the phone's Developer options.
2. Download `uninstall-for-user.dex` from the [latest release](https://github.com/CHerSun/android-17-uninstall/releases/latest).
3. Replace `<package>` and run:

   ```console
   adb push uninstall-for-user.dex /data/local/tmp/
   adb shell app_process -cp /data/local/tmp/uninstall-for-user.dex /system/bin r1.uninst.Main <package> 0
   ```

   `0` is the user to remove the app for. Add `-k` at the end to keep the app's data. On Git Bash in Windows, put `MSYS_NO_PATHCONV=1 ` in front of each command.

## Reading the result

Go by the `RESULT:` line, not by the exit code of `app_process`. `returnCode=1` means the app was removed.

| `RESULT:` | Meaning |
| --- | --- |
| `returnCode=-1` | Not installed for that user, unknown package, or one the service protects |
| `returnCode=-2` | The app is an active device admin |
| `returnCode=-3` | The user is not allowed to uninstall apps |
| `returnCode=-4` | Blocked by a device owner |
| `returnCode=-5` to `-8` | Aborted, a shared library is in use, the app is pinned to the screen, or it failed for a work profile |
| `TIMEOUT` | No answer within 120 seconds. Check whether the app is gone before you retry |
