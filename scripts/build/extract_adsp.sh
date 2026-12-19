#!/bin/bash
# Extract ADSP firmware from the Android modem partition (read-only).
# Run this ON THE DEVICE while booted into Linux.
set -euo pipefail
R=/run/fuxi-adsp
FW=/lib/firmware/qcom/sm8550/xiaomi/fuxi
cleanup() {
    mountpoint -q "$R" 2>/dev/null && umount "$R" || true
    rmdir "$R" 2>/dev/null || true
}
trap cleanup EXIT

mkdir -p "$R"
mount -o ro /dev/disk/by-partlabel/modem_a "$R"
mkdir -p "$FW"
cp -f "$R"/image/adsp*.mdt "$R"/image/adsp*.b?? "$R"/image/adsp*.jsn "$FW"/ 2>/dev/null || true

echo "ADSP firmware files: $(find "$FW" -maxdepth 1 -name 'adsp*' | wc -l)"
echo "adsp.mdt: $(stat -c%s "$FW/adsp.mdt" 2>/dev/null || echo MISSING) bytes"
echo "Now start ADSP (or reboot): echo start > /sys/class/remoteproc/remoteproc1/state"
