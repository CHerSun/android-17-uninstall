# Security policy

`uninstall-for-user.dex` runs on a phone with the privileges of the adb shell user, so run only a copy you know is genuine. Releases are built by this project's release workflow on GitHub and carry a signed provenance attestation:

```console
$ gh attestation verify uninstall-for-user.dex --repo CHerSun/android-17-uninstall
```

The program is one file, [src/r1/uninst/Main.java](src/r1/uninst/Main.java), with no network code and no file access. It does not root the phone, change the system partition, or install anything on it.

To report a vulnerability, open the repository's **Security** tab and choose **Report a vulnerability**. Usage questions and "the phone refused my package" reports are better as ordinary issues.
