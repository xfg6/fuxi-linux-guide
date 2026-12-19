# Charging Status

## Current behavior (measured)

With AC/USB connected and ADSP running (see [ADSP_BATTERY.md](ADSP_BATTERY.md)):

```
status               = Charging
capacity             = 83%
USB online           = 1
USB voltage          = 5.05 V
USB current          = 356 mA
input_current_limit  = 100000 µA  (100 mA)  ← bottleneck
battery current      = -34 mA                ← net discharge
```

The device reports "Charging" and USB is online, but the input current limit (ICL) is stuck at the USB SDP default of 100 mA. System power draw exceeds that, so the battery slowly drains rather than charges.

## Why

Fast charging on this device requires Xiaomi's MiPPS authentication:
1. Battery-gauge authentication (HMAC-SHA256 digest over a challenge)
2. Charger authentication via UVDM vendor-defined messages
3. Setting `pd_verified` / `fastchg_mode` flags via PMIC GLINK

The public mainline `qcom_battmgr` driver exposes only a limited `diag` interface and a single-u32 `xm_set`; it lacks the digest/UVDM multi-word message interfaces needed by the auth program. Flags read `AUTHENTIC=0`, `PD_VERIFED=0`, `FASTCHGMODE=0`.

## Upstream research

The upstream project has a detailed write-up: `docs/快充开源实现调研-20261107.md`. Key references:

- Armbian `xiaomi-sheng` BSP — Python MiPPS auth + systemd/udev + a matching `qcom_battmgr` extension (GPL-2.0)
- `ianchb/sm8550-mainline` — qcom_battmgr Xiaomi extension with digest/UVDM messages
- `MiCode/Xiaomi_Kernel_OpenSource` (`fuxi-t-oss`) — stock fuxi charging driver (message structure reference)
- `Seyud/FreePPS` — Android module writing auth flags to vendor sysfs

Note: sheng is a tablet with different battery topology; properties must be re-verified against the fuxi 309 firmware (the upstream doc found old IDs 8/20 vs running 12/24).

## Porting outline (if pursuing)

1. Verify digest/UVDM message structure, property IDs, lengths and error codes against the stock 309 module; confirm single vs dual fuel gauge.
2. Extend `qcom_battmgr` with the needed messages and a restricted interface, preserving locking and response matching.
3. Adapt the auth program to fuxi's battery config and plug/unplug lifecycle, keeping real digest verification.
4. Validate: gauge auth → charger auth → measure VBUS, net battery current and temperature. Only sustained high-voltage/high-power samples count as solved.

This is a substantial kernel + userspace task. Do not fake the auth flags; that does not produce real fast charging and may be unsafe.
