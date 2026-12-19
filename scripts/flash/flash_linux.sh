#!/bin/bash
# Flash a rootfs image to the linux partition and boot into it.
# Usage: flash_linux.sh <fuxi.simg>
set -euo pipefail
IMG=${1:?usage: flash_linux.sh <fuxi.simg>}

echo "Devices in fastboot:"
fastboot devices

echo "Erasing linux..."
fastboot erase linux
echo "Flashing $IMG ..."
fastboot flash linux "$IMG"
echo "Clearing BCB and rebooting to recovery (U-Boot)..."
fastboot erase misc
fastboot reboot-recovery
echo "Done. Wait ~90-120s, then set up host networking (see host_usbnet.sh)."
