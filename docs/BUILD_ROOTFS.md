# Building the Rootfs Image

The rootfs is Ubuntu 24.04 (`arm64`), based on the upstream project's userspace layer plus fixes. This document describes the structure and the key patches; the exact build happened incrementally on a VM, so the scripts in [`scripts/build/`](../scripts/build/) capture the important transformations.

## Base

- `ubuntu-base-24.04.5-base-arm64.tar.gz` extracted (or the upstream project's prepared rootfs).
- Kernel deb: `linux-image-7.4.0-rc3-fuxi-upstream74rc3_..._arm64.deb` from the upstream release.

## Essential fixes applied to the rootfs

These are the things that made the system actually boot and be usable. Most came from debugging real failures.

1. **`/bin` and `/lib` are usrmerge symlinks.** The base had `/bin` as a real (nearly empty) directory, which broke systemd services using `/bin/sh`, `/bin/mkdir`. Fixed by `rm /bin/static-sh; rmdir /bin; ln -s usr/bin /bin`. Critical for SSH to start.

2. **init soft link:** `/sbin/init → ../lib/systemd/systemd`.

3. **fstab:** `UUID=20261f81-56fa-4625-9461-55aada873732 / ext4 defaults,noatime 0 1` (the linux partition's UUID).

4. **SSH:** install `openssh-server`, generate host keys, set `PermitRootLogin yes`, restore setuid bits (`unix_chkpwd`, `passwd`, `su`, ...), and ensure the `sshd` system user exists. Run `ldconfig` so dynamically added libs are found.

5. **WiFi firmware:** real filenames (not `.zst`) + rewritten board-2.bin (see [WIFI_ROOT_CAUSE.md](WIFI_ROOT_CAUSE.md)).

6. **ADSP firmware:** 64 files from the Android `modem_a` partition into `/lib/firmware/qcom/sm8550/xiaomi/fuxi/` (see [ADSP_BATTERY.md](ADSP_BATTERY.md)).

7. **Services for day-to-day use:** resize, time/DNS, WiFi auto-connect (see [`scripts/services/`](../scripts/services/)).

8. **Boot files:** `/boot/extlinux/extlinux.conf` + `/boot/fuxi/<kernel>/{Image,dtb,initrd}` + `/boot/fuxi/default`.

## Image packaging

```bash
# raw ext4 image with the rootfs content
mke2fs -F -t ext4 -L fuxi-linux -U 20261f81-56fa-4625-9461-55aada873732 \
       -d rootfs/ fuxi.img 1200M
# sparse image for flashing
img2simg fuxi.img fuxi.simg
```

> Keep the block layout stable when re-packing: prefer **in-place** edits (mount the existing `.img`, change files, unmount) over re-running `mke2fs -d`, because U-Boot's bootcount file stores a physical block offset. Rebuilding the filesystem can move it and cause boot loops.

## Building a display-enabled kernel (experimental)

See `scripts/build/` for the recipe. Key gotchas:

- Start from the upstream source bundle (`fuxi-v0.9.0-rc1-source.tar.gz`), which contains the rc3 tree and the 14 fuxi patches.
- `make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- fuxi_defconfig`
- `make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- olddefconfig` — **must** pass `ARCH=arm64` here too, or it drops arm64 options.
- `make ARCH=arm64 CROSS_COMPILE=aarch64-linux-gnu- -j$(nproc)`
- Confirm `CONFIG_DRM_MSM`, `CONFIG_DRM_PANEL_XIAOMI_FUXI`, `CONFIG_DRM_SIMPLEDRM`, `CONFIG_BACKLIGHT_CLASS_DEVICE` are `=y` after `olddefconfig`.

Physical display still does not work; see [DISPLAY_STATUS.md](DISPLAY_STATUS.md).

## Known-good fallback

Keep a minimal known-good image (root shell + SSH, no extras) as a recovery image. If an experiment fails to boot, flash the fallback instead of debugging blind.
