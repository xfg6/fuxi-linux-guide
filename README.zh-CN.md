# 小米 13 (fuxi) 主线 Linux 指南

[English](README.md) | 简体中文

一份实用、可复现的指南：在小米 13（`fuxi`，SM8550）上运行 **主线 Linux（7.4.0-rc3）+ Ubuntu 24.04**，并与 LineageOS 24 组成双系统。

本仓库记录的是在真实硬件上跑通的**可用配置**：主线 Linux 能启动、WiFi 能连接、存储扩展到整个分区、时间/DNS 自动同步、电池/充电状态可读、USB 网络 SSH 可用。

> 基于优秀的开源项目 [`ilovecnxx/xiaomi13-fuxi-linux-ubuntu26.10-kernel7.3`](https://github.com/ilovecnxx/xiaomi13-fuxi-linux-ubuntu26.10-kernel7.3)。本仓库关注的是让已公开的内核包真正日常可用的 **rootfs / 启动 / 固件 / 服务** 这一层。

## 已实现功能

| 功能 | 状态 | 备注 |
|---|---|---|
| 主线 Linux 7.4.0-rc3 | ✅ | 稳定，通过 U-Boot + extlinux 启动 |
| Ubuntu 24.04 rootfs | ✅ | 位于 `/dev/sda33`（`linux` 分区） |
| WiFi（WCN7850 / ath12k） | ✅ | 可扫描并连接 WPA2；需要修复 board-2.bin（见下文） |
| USB 以太网（SSH） | ✅ | 设备端 `10.42.0.2`，主机端 `10.42.0.1` |
| 存储扩展 | ✅ | 1.4 GB → 整个 99 GB 分区，首次启动自动完成 |
| 时间 / DNS 自动同步 | ✅ | HTTP Date 响应头 + 兜底方案 |
| 电池 / 充电状态 | ✅ | 需要 ADSP 固件（见下文） |
| root shell | ✅ | `root` / 密码 `1234`（请尽快修改！） |
| 物理显示 | ❌ | simpledrm 注册了 `/dev/fb0`，但公开资源的原生面板驱动无法初始化（上游已知限制） |
| 快充 | ❌ | ICL 停在 100 mA；高压 PD 协商上游尚未解决 |

## 启动链

```
ABL (fastboot) → recovery_b = 主线 U-Boot (abl-fuxi-uboot7)
               → /boot/extlinux/extlinux.conf
               → Image + DTB + initrd
               → /dev/sda33 (Ubuntu rootfs)
```

内核包来自上游发布
`linux-image-7.4.0-rc3-fuxi-upstream74rc3_7.4.0-rc3-upstream74rc3_arm64.deb`
（SHA256 `2f95708f824ee66c89fb778b3d5f076887ccefa78eb4cfdfb20a3cf2645ba138`）。

## 关键发现（那些不那么显而易见的点）

这些细节花了最多时间，也是本指南存在的原因。

1. **U-Boot 从 `/boot/fuxi/default` 选择启动项，而不是 `extlinux.conf` 里的 `default`。** 只改 `extlinux.conf` 不生效。
2. **WiFi 固件必须使用真实文件名**（`amss.bin`、`m3.bin`、`board-2.bin`），而不是 `.zst` 压缩文件。`fuxi-firmware-devices` 服务会先检查 `/lib/firmware/ath12k/WCN7850/hw2.0/amss.bin`，然后才绑定 ath12k。
3. **board-2.bin 必须包含与 `subsystem-device=1107` 匹配的 board-id 255 条目。** 原版/较新的 board-2.bin 已有 3378 个条目；我们把其中一个校准条目改写为 `1107:255`（见 [`scripts/build/`](scripts/build/)）。
4. **电池/充电数据经由 ADSP → PMIC glink 传输。** 如果 `/lib/firmware/qcom/sm8550/xiaomi/fuxi/` 里没有 ADSP 固件，`qcom-battmgr-*` 电源节点虽然存在，但读出来是空的。
5. **设备每次重启后，主机侧的 USB IP 需要重新添加。** 主机 USB 以太网接口上的 `10.42.0.1` 地址不会持久化。

## 仓库结构

```
.
├── README.md                     # 英文版说明
├── README.zh-CN.md               # 本文件
├── docs/
│   ├── ROADMAP.md                # 已实现/未实现/下一步
│   ├── BUILD_ROOTFS.md           # rootfs 的构建与修补过程
│   ├── FLASH_GUIDE.md            # 一步步的刷机流程
│   ├── WIFI_ROOT_CAUSE.md        # WiFi 调试的详细过程
│   ├── ADSP_BATTERY.md           # ADSP 固件 + 电池状态
│   ├── DISPLAY_STATUS.md         # 显示尝试与已知阻碍
│   └── CHARGING_STATUS.md        # 充电 / 快充限制
├── scripts/
│   ├── build/                    # 镜像/rootfs 构建脚本
│   ├── flash/                    # 刷机 + 主机网络配置
│   ├── services/                 # systemd 单元及其脚本
│   └── diagnostics/              # 只读健康检查
├── firmware/                     # 固件来源/说明（不含专有二进制）
└── configs/                      # extlinux、cmdline、fstab 等
```

## 快速开始（给急性子）

详见 [`docs/FLASH_GUIDE.md`](docs/FLASH_GUIDE.md)。摘要：

1. 把兼容的主线 U-Boot 刷入 `recovery_b`（见上游项目）。
2. 构建/修补 rootfs 镜像（见 [`docs/BUILD_ROOTFS.md`](docs/BUILD_ROOTFS.md)）。
3. 在 fastboot 下执行：
   ```bash
   fastboot erase linux
   fastboot flash linux fuxi-final.simg
   fastboot reboot-recovery
   ```
4. 设备启动后，在主机上执行：
   ```bash
   ip addr add 10.42.0.1/24 dev <USB_ETHERNET_IFACE>
   ip link set <USB_ETHERNET_IFACE> up
   ssh root@10.42.0.2   # password: 1234
   ```
5. 其余一切（存储扩展、时间、DNS、WiFi、ADSP）都是自动的。

## 免责声明

这是一个业余项目。固件文件为专有文件，**不包含**在本仓库中——请从你自己的设备提取。刷机可能会丢失数据，备份由你自己负责。

## 致谢

- [`ilovecnxx/xiaomi13-fuxi-linux-ubuntu26.10-kernel7.3`](https://github.com/ilovecnxx/xiaomi13-fuxi-linux-ubuntu26.10-kernel7.3) —— 基础移植（内核、U-Boot、设备包、脚本）。
- 上游 Linux、U-Boot、linux-firmware、Ubuntu。
