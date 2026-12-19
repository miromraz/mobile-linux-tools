# Mobile Linux tools

[Device guides](https://github.com/miromraz/mobile-linux) · [OBS package inventory](https://github.com/miromraz/bengalos-device-packaging)

## Check the source behind a build

Use Python 3.9 or later with network access. No additional packages or credentials are required.

```sh
python3 obs-packages.py
python3 obs-packages.py linux-sm7125-mainline linux-sm7150-v728combined
```

This read-only tool queries the public openSUSE Build Service project `home:realni` for Debian 13 ARM64. It prints one JSON record per package. With no arguments it checks the five packages in the inventory.

`matches` compares the current OBS source identifier with the last build history entry. When they match, the tool also reports the Git commit if the source includes compatible SCM metadata. A mismatch or request failure produces a nonzero exit status.

A match alone cannot establish build success, identify what is installed on a phone or verify a binary. Compare the Git revision with the device guide and check the OBS build result and package hashes separately.
