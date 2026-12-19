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

## Boot an arm64 kernel from a temporary ext4 disk

From this repository, give [run.sh](arm64-boot/run.sh) a raw Linux Image
and the exact release string you expect from `uname -r`. For example,
for a kernel built in `out/` with the same configuration and local version
used to write `kernel.release`, run

```sh
arm64-boot/run.sh out/arch/arm64/boot/Image "$(cat out/include/config/kernel.release)"
```

If the kernel needs an initial ramdisk, pass its path as the third argument.
Use a trusted ramdisk that honours `root=/dev/vda` and `init=/sbin/init`.
Keep the serial log private if the ramdisk contains device-specific data.

On Linux the script needs Bash, GNU coreutils, GNU grep, e2fsprogs, QEMU for aarch64
and an aarch64 GNU C toolchain with static libc. On native arm64 set
`CROSS_COMPILE=` to use gcc. The kernel needs QEMU virt with GICv3, a PL011
console, devtmpfs, virtio MMIO block storage and ext4 available at boot.
Without an initial ramdisk, build those drivers into the kernel.

The script creates a 64 MiB ext4 disk in a temporary directory. The [test program](arm64-boot/init.c)
checks that it is PID 1, the root filesystem has the expected magic number
and `/test-root-only` exists. A pass requires the expected release in the
`VERIFIED EXT4 PID1` line and a kernel power-down message within two minutes.
This runs Linux directly in QEMU. It skips the phone bootloader and uses
virtual storage. It cannot establish that the phone will boot.

AI tools helped write and test this boot check.
