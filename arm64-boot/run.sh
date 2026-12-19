#!/usr/bin/env bash
# Boot a raw arm64 Image on a temporary filesystem. Requires Bash and GNU tools.
set -euo pipefail
umask 077
if (( $# < 2 || $# > 3 )); then
    echo "Usage: $0 Image expected-kernel-release [initrd]" >&2
    exit 2
fi
kernel=$1
release=$2
extra=()
if (( $# == 3 )); then
    extra=(-initrd "$3")
fi
dir=$(mktemp -d)
trap 'rm -rf -- "$dir"' EXIT
root=$dir/root
mkdir -p "$root"/{sbin,bin,usr/lib,dev,sys,proc,etc,run,tmp,var}
"${CROSS_COMPILE-aarch64-linux-gnu-}gcc" -Wall -Werror -Os -static -s \
    -o "$root/sbin/init" "$(dirname "$0")/init.c"
echo ID=ext4-test >"$root/usr/lib/os-release"
ln -s ../usr/lib/os-release "$root/etc/os-release"
touch "$root/test-root-only"
truncate -s 64M "$dir/root.img"
mkfs.ext4 -q -F -O ^orphan_file -d "$root" "$dir/root.img"

# Keep the raw drive path constant even when TMPDIR contains commas.
(
    kernel=$(realpath -- "$kernel")
    if (( ${#extra[@]} )); then
        extra[1]=$(realpath -- "${extra[1]}")
    fi
    cd "$dir"
    timeout -k 3 120 qemu-system-aarch64 \
        -machine virt,gic-version=3 -smp 2 -m 1200M -cpu max \
        -nographic -monitor none -nic none -no-reboot \
        -kernel "$kernel" "${extra[@]}" \
        -drive if=none,file=root.img,format=raw,id=disk,snapshot=on \
        -device virtio-blk-device,drive=disk \
        -append 'console=ttyAMA0 earlycon root=/dev/vda rootfstype=ext4 ro init=/sbin/init panic=1 systemd.log_target=console rd.systemd.default_device_timeout_sec=10s'
) | tee "$dir/serial.log"

# Some systemd releases leave terminal controls before the PID 1 message.
tr -d '\r' <"$dir/serial.log" | grep -aF "VERIFIED EXT4 PID1: $release aarch64" >/dev/null
grep -aF 'reboot: Power down' "$dir/serial.log" >/dev/null
