# Flashing Guide

## Prerequisites

- Xiaomi 13 (`fuxi`) with unlocked bootloader
- A mainline U-Boot in `recovery_b` (see the [upstream project](https://github.com/ilovecnxx/xiaomi13-fuxi-linux-ubuntu26.10-kernel7.3) — asset `abl-fuxi-uboot7.img`)
- `fastboot` on the host (older versions work best for large sparse flashes)
- A built rootfs image (see [BUILD_ROOTFS.md](BUILD_ROOTFS.md)) — here called `fuxi-final.simg`
- LineageOS 24.0 in the other slot (for dual boot)

## Layout

- Android: slot `b` (`system_b`, etc.)
- Linux rootfs: `/dev/sda33` (partition label `linux`), 99 GB
- Linux boot: `/boot/extlinux/extlinux.conf` on the rootfs, loaded by U-Boot from `recovery_b`

## Steps

### 1. Boot to fastboot

Power off, then hold `Volume Down + Power`. Verify:

```bash
fastboot devices
# 197c60a5  fastboot
```

### 2. Erase and flash the Linux partition

```bash
fastboot erase linux
fastboot flash linux fuxi-final.simg
# wait for "OKAY" on both sparse chunks; do NOT interrupt
```

### 3. Boot into Linux

```bash
fastboot erase misc
fastboot reboot-recovery
```

`erase misc` clears the BCB so U-Boot does not loop back to recovery.

### 4. Set up host-side USB networking

The device configures `usb0 = 10.42.0.2`. On the host, after the device boots (~90–120 s):

```bash
ip addr add 10.42.0.1/24 dev <USB_ETHERNET_IFACE>
ip link set <USB_ETHERNET_IFACE> up
ping 10.42.0.2
```

> **Important:** the host IP is **not persistent**. If the device reboots and the USB interface re-enumerates, re-add `10.42.0.1`. Forgetting this makes SSH fail with "Connection timed out" even though the device is healthy.

### 5. SSH in

```bash
ssh root@10.42.0.2     # password: 1234 (change it!)
```

## Automatic first-boot services

The final image includes oneshot services that run automatically:

| Service | Effect |
|---|---|
| `fuxi-resize.service` | Expands rootfs from 1.4 GB to the full 99 GB partition |
| `fuxi-timefix.service` | Sets DNS, then syncs real time via HTTP Date header (fallback if offline) |
| `fuxi-wifi-connect.service` | Connects WiFi, disables power save, obtains DHCP IP |
| `fuxi-firmware-devices.service` | Starts ADSP, binds ath12k and Bluetooth (from upstream) |
| `fuxi-usbnet.service` | Configures `usb0 = 10.42.0.2` (from upstream) |

Verify:

```bash
systemctl --failed
systemctl is-active fuxi-resize fuxi-timefix fuxi-wifi-connect fuxi-firmware-devices
df -h /
iw dev wlp1s0 link
cat /sys/class/power_supply/qcom-battmgr-bat/status
```

## Recovery / fallback

- Keep the original `fuxi-rc3-direct.simg` (known-good minimal image) as a fallback.
- The built image keeps a second extlinux entry (`fuxi-rc3-fuxi-upstream74rc3`) so you can select a known-good kernel from the U-Boot menu if the default fails.
- Backups: `extlinux.conf.bak`, `default.bak` on the device.

## Troubleshooting

- **SSH times out but ping works** → re-add the host IP `10.42.0.1` (see step 4).
- **No WiFi** → check `board-2.bin` size (should be the rewritten ~113 KB file, not 1.9 MB), and that `amss.bin`/`m3.bin` exist without `.zst`.
- **Battery status empty** → ADSP firmware missing; see [ADSP_BATTERY.md](ADSP_BATTERY.md).
- **Mounting the `.img` fails with "wrong fs type"** → run `losetup -D` first to clear stale loop devices.
