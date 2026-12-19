# Xiaomi 13 (fuxi) Mainline Linux Guide

English | [简体中文](README.zh-CN.md)

A practical, reproducible guide for running **mainline Linux (7.4.0-rc3) + Ubuntu 24.04** on the Xiaomi 13 (`fuxi`, SM8550), alongside LineageOS 24 in a dual-boot setup.

This repository documents a **working configuration** achieved on real hardware: mainline Linux boots, WiFi connects, storage is expanded to the full partition, time/DNS auto-sync, battery/charging state is readable, and SSH works over USB.

> Based on the excellent upstream project [`ilovecnxx/xiaomi13-fuxi-linux-ubuntu26.10-kernel7.3`](https://github.com/ilovecnxx/xiaomi13-fuxi-linux-ubuntu26.10-kernel7.3). This repo focuses on the **rootfs / boot / firmware / services** layer that makes the publicly released kernel package actually usable day-to-day.

## What works

| Feature | Status | Notes |
|---|---|---|
| Mainline Linux 7.4.0-rc3 | ✅ | Stable, boots via U-Boot + extlinux |
| Ubuntu 24.04 rootfs | ✅ | On `/dev/sda33` (the `linux` partition) |
| WiFi (WCN7850 / ath12k) | ✅ | Scans and connects WPA2; needs board-2.bin fix (see below) |
| Ethernet-over-USB (SSH) | ✅ | `10.42.0.2` on device, `10.42.0.1` on host |
| Storage expansion | ✅ | 1.4 GB → full 99 GB partition, automatic on first boot |
| Time / DNS auto-sync | ✅ | HTTP Date header + fallback |
| Battery / charging state | ✅ | Requires ADSP firmware (see below) |
| Root shell | ✅ | `root` / password `1234` (change it!) |
| Physical display | ❌ | simpledrm registers `/dev/fb0`, but native panel driver does not initialize on public assets (known upstream limitation) |
| Fast charging | ❌ | ICL stays at 100 mA; high-voltage PD negotiation unresolved upstream |

## Boot chain

```
ABL (fastboot) → recovery_b = mainline U-Boot (abl-fuxi-uboot7)
               → /boot/extlinux/extlinux.conf
               → Image + DTB + initrd
               → /dev/sda33 (Ubuntu rootfs)
```

The kernel package is the upstream release
`linux-image-7.4.0-rc3-fuxi-upstream74rc3_7.4.0-rc3-upstream74rc3_arm64.deb`
(SHA256 `2f95708f824ee66c89fb778b3d5f076887ccefa78eb4cfdfb20a3cf2645ba138`).

## Key findings (the non-obvious parts)

These are the details that took the most time and are the reason this guide exists.

1. **U-Boot selects the boot entry from `/boot/fuxi/default`, not from `extlinux.conf`'s `default`.** Changing only `extlinux.conf` has no effect.
2. **WiFi firmware must use real filenames** (`amss.bin`, `m3.bin`, `board-2.bin`), not the `.zst` compressed files. The `fuxi-firmware-devices` service checks for `/lib/firmware/ath12k/WCN7850/hw2.0/amss.bin` before binding ath12k.
3. **board-2.bin must contain a board-id 255 entry** matching `subsystem-device=1107`. The stock/newer board-2.bin has 3378 entries; we rewrite one calibration entry to `1107:255` (see [`scripts/build/`](scripts/build/)).
4. **Battery/charging data comes through ADSP → PMIC glink.** Without ADSP firmware in `/lib/firmware/qcom/sm8550/xiaomi/fuxi/`, the `qcom-battmgr-*` power supply nodes exist but read empty.
5. **Host-side USB IP must be re-added after every device reboot.** The `10.42.0.1` address on the host's USB Ethernet interface is not persistent.

## Repository structure

```
.
├── README.md                     # this file
├── docs/
│   ├── ROADMAP.md                # what works, what doesn't, next steps
│   ├── BUILD_ROOTFS.md           # how the rootfs was built and patched
│   ├── FLASH_GUIDE.md            # step-by-step flashing procedure
│   ├── WIFI_ROOT_CAUSE.md        # detailed WiFi debugging story
│   ├── ADSP_BATTERY.md           # ADSP firmware + battery state
│   ├── DISPLAY_STATUS.md         # display attempts and known blocker
│   └── CHARGING_STATUS.md        # charging / fast-charge limitations
├── scripts/
│   ├── build/                    # image/rootfs build scripts
│   ├── flash/                    # flashing + host network setup
│   ├── services/                 # systemd units and their scripts
│   └── diagnostics/              # read-only health checks
├── firmware/                     # sources/notes for firmware (no proprietary blobs)
└── configs/                      # extlinux, cmdline, fstab, etc.
```

## Quick start (for the impatient)

See [`docs/FLASH_GUIDE.md`](docs/FLASH_GUIDE.md). Summary:

1. Put a compatible mainline U-Boot in `recovery_b` (see upstream project).
2. Build/patch the rootfs image (see [`docs/BUILD_ROOTFS.md`](docs/BUILD_ROOTFS.md)).
3. From fastboot:
   ```bash
   fastboot erase linux
   fastboot flash linux fuxi-final.simg
   fastboot reboot-recovery
   ```
4. On the host, after the device boots:
   ```bash
   ip addr add 10.42.0.1/24 dev <USB_ETHERNET_IFACE>
   ip link set <USB_ETHERNET_IFACE> up
   ssh root@10.42.0.2   # password: 1234
   ```
5. Everything else (storage expansion, time, DNS, WiFi, ADSP) is automatic.

## Disclaimer

This is a hobby project. Firmware files are proprietary and are **not** included here — extract them from your own device. Flashing may risk your data. You are responsible for backups.

## Credits

- [`ilovecnxx/xiaomi13-fuxi-linux-ubuntu26.10-kernel7.3`](https://github.com/ilovecnxx/xiaomi13-fuxi-linux-ubuntu26.10-kernel7.3) — the foundational port (kernel, U-Boot, device packages, scripts).
- Upstream Linux, U-Boot, linux-firmware, Ubuntu.
