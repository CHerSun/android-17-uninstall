
---

## Install

The short way is to hand it to an AI agent: copy [docs/agent-install.md](https://github.com/CHerSun/android-17-uninstall/blob/main/docs/agent-install.md) into any agent that can run shell commands. It installs `adb` if needed, downloads and checks the tool, and walks you through the rest.

To do the same by hand, follow the [README](https://github.com/CHerSun/android-17-uninstall#how-to-use-it).

## Verify what you downloaded

```console
$ sha256sum -c SHA256SUMS
uninstall-for-user.dex: OK

$ gh attestation verify uninstall-for-user.dex --repo CHerSun/android-17-uninstall
```

The first command checks that the file is complete and unmodified. The second checks that it was built by this project's release workflow on GitHub, from the commit this tag points to.
