# ADSP Firmware and Battery/Charging State

## Symptom

After boot, `/sys/class/power_supply/` had `qcom-battmgr-bat`, `qcom-battmgr-usb`, `qcom-battmgr-wls` nodes, but all properties were empty and `journalctl -u fuxi-firmware-devices` showed:

```
fuxi-firmware-devices: start adsp
fuxi-firmware-devices: start adsp failed
```

`adsp` remoteproc state was `offline`.

## Cause

Battery data on this SoC flows: PMIC → PMIC glink → ADSP → QMI → `qcom_battmgr`. If ADSP does not boot, the power supply nodes are registered but never receive data.

The `fuxi-firmware-devices` service tries to start ADSP by writing `start` to its remoteproc `state`, but the firmware files were missing:

```
/lib/firmware/qcom/sm8550/xiaomi/fuxi/   ← directory did not exist
```

The driver requested `qcom/sm8550/xiaomi/fuxi/adsp.mdt`.

## Fix

The ADSP firmware ships in the Android `modem` partition (read-only mount is safe):

```bash
mkdir -p /tmp/modem
mount -o ro /dev/disk/by-partlabel/modem_a /tmp/modem
ls /tmp/modem/image/adsp*       # adsp.mdt, adsp.b00..b58, adsp_dtb.*, adspr.jsn, ...
```

Copy all 64 `adsp*` files into the Linux firmware path:

```bash
mkdir -p /lib/firmware/qcom/sm8550/xiaomi/fuxi
cp /tmp/modem/image/adsp*.mdt /tmp/modem/image/adsp*.b?? /tmp/modem/image/adsp*.jsn \
   /lib/firmware/qcom/sm8550/xiaomi/fuxi/
umount /tmp/modem
```

Then start ADSP (or simply reboot — `fuxi-firmware-devices` does it automatically once firmware is present):

```bash
echo start > /sys/class/remoteproc/remoteproc1/state
# (remoteproc1 is adsp on this device; confirm via /sys/class/remoteproc/remoteproc*/name)
```

## Verification

```bash
cat /sys/class/remoteproc/remoteproc1/state
# running

cat /sys/class/power_supply/qcom-battmgr-bat/status
# Charging / Discharging / Full

cat /sys/class/power_supply/qcom-battmgr-bat/capacity
# e.g. 83
```

The final image ships these firmware files, so ADSP starts automatically on boot.

## Charging reality (important)

Even with ADSP running, fast charging does **not** work on the public mainline stack:

```
input_current_limit = 100000 µA   (100 mA — USB SDP default)
USB voltage         = 5.05 V
USB current         = 356 mA
battery current     = -34 mA       (net discharge)
```

The device reports `Charging` and USB is online, but the input limit (100 mA) is lower than system power draw, so the battery slowly drains. High-voltage PD/PPS negotiation is unresolved upstream — see the upstream project's `docs/快充开源实现调研-20261107.md` (Armbian sheng MiPPS auth is the leading reference, but it requires kernel driver changes and a userspace auth program).
