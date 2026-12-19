#!/bin/bash
# Pack a rootfs directory into a sparse ext4 image for fastboot flashing.
# Usage: pack_image.sh <rootfs_dir> <out.simg> [size_mb]
set -euo pipefail
ROOTFS=${1:?usage: pack_image.sh <rootfs_dir> <out.simg> [size_mb]}
OUT=${2:?}
SIZE_MB=${3:-1200}
UUID=20261f81-56fa-4625-9461-55aada873732
LABEL=fuxi-linux
RAW="${OUT%.simg}.img"

# Clear stale loop devices before mounting later.
losetup -D 2>/dev/null || true

echo "Packing $ROOTFS -> $RAW (${SIZE_MB}MB)"
mke2fs -F -q -t ext4 -L "$LABEL" -U "$UUID" -d "$ROOTFS" "$RAW" "${SIZE_MB}M"
img2simg "$RAW" "$OUT"
ls -lh "$RAW" "$OUT"
echo "Done: $OUT"
