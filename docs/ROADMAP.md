# Roadmap / Status

## Done ✅

- [x] LineageOS 24.0 in slot b (dual boot)
- [x] Mainline Linux 7.4.0-rc3 boots from U-Boot + extlinux
- [x] Ubuntu 24.04 rootfs on `/dev/sda33`
- [x] SSH over USB (`10.42.0.2`)
- [x] WiFi: ath12k/WCN7850 scans and connects WPA2 (board-2.bin fix)
- [x] Storage expanded to full 99 GB partition (automatic)
- [x] Time + DNS auto-sync (HTTP Date header)
- [x] ADSP firmware → battery/charging state readable
- [x] Root shell, 0 failed systemd units

## Open / not working ❌

- [ ] **Physical display** — simpledrm registers `/dev/fb0` but the panel driver does not initialize. See [DISPLAY_STATUS.md](DISPLAY_STATUS.md). Project-level known blocker.
- [ ] **Fast charging** — ICL stuck at 100 mA; high-voltage PD/PPS negotiation unresolved. See [ADSP_BATTERY.md](ADSP_BATTERY.md).
- [ ] **Cellular voice calls** — upstream lists "ADSP TX GRAPH_START -22, no call audio".
- [ ] GNSS fix, camera, A2DP, NFC, deep suspend — all upstream-listed limitations.

## Notes on priorities

The remaining items are not simple config fixes; they are open problems in the upstream port itself:

- Display needs a working native DPU/DSI/panel driver + GPU firmware + compositor modeset.
- Fast charge needs a MiPPS authentication implementation (kernel driver extension + userspace HMAC/UVDM flow), see upstream `docs/快充开源实现调研-20261107.md`.
- Voice calls need the ADSP audio graph issue resolved.

Contributions in these areas are welcome. Start with the corresponding upstream docs and keep changes patch-based.

## Version history of the integrated image (local)

| Version | Changes |
|---|---|
| v1 | board-2.bin fix, resize, time/DNS, WiFi auto-connect, ssh |
| v2 | HTTP time sync (sed fix) |
| v3 | double time sync (at boot + after WiFi) |
| v4 | ADSP firmware bundled → battery/charging readable |

The final image is the v4 configuration; see [BUILD_ROOTFS.md](BUILD_ROOTFS.md).
