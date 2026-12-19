#!/bin/sh
# fuxi: expand the root filesystem to fill the whole partition on first boot.
# Runs as a oneshot systemd service after local-fs.target.
[ -x /usr/sbin/resize2fs ] || exit 0
SIZE_KB=$(df -k / | tail -1 | awk '{print $2}')
# If the filesystem is smaller than ~10 GB, expand /dev/sda33.
if [ "$SIZE_KB" -lt 10000000 ]; then
    resize2fs /dev/sda33 >> /var/log/fuxi-resize.log 2>&1
    echo "resized at $(date)" >> /var/log/fuxi-resize.log
fi
exit 0
