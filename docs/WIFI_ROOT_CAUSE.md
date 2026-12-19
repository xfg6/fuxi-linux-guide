# WiFi Root Cause (WCN7850 / ath12k)

This documents why WiFi initially did not work and the exact fix. This was the single hardest issue in the whole port.

## Symptoms

- `iw dev` showed no interface
- `dmesg`:
  ```
  ath12k_wifi7_pci 0000:01:00.0: Direct firmware load for ath12k/WCN7850/hw2.0/amss.bin failed with error -2
  ath12k_wifi7_pci 0000:01:00.0: failed to fetch board data for bus=pci,vendor=17cb,device=1107,subsystem-vendor=17cb,subsystem-device=1107,qmi-chip-id=2,qmi-board-id=255 from ath12k/WCN7850/hw2.0/board-2.bin
  ```

## Cause 1 — firmware filenames

We had copied the compressed firmware files straight from an Android-derived tree:

```
/lib/firmware/ath12k/WCN7850/hw2.0/amss.bin.zst
/lib/firmware/ath12k/WCN7850/hw2.0/m3.bin.zst
/lib/firmware/ath12k/WCN7850/hw2.0/board-2.bin.zst
```

But the kernel requests `amss.bin` (no `.zst`). More importantly, the `fuxi-firmware-devices` service only binds ath12k if this file exists:

```sh
if [ -f /lib/firmware/ath12k/WCN7850/hw2.0/amss.bin ] && [ -d "$drv" ]; then
    echo "$(basename "$d")" > "$drv/bind"
fi
```

**Fix:** decompress to real filenames (`zstd -d amss.bin.zst -o amss.bin`, etc.).

## Cause 2 — board-2.bin board-id mismatch (the real killer)

The firmware reported `board_id 0xff` (= 255), and the driver looks up a board-2.bin entry named:

```
bus=pci,vendor=17cb,device=1107,subsystem-vendor=17cb,subsystem-device=1107,qmi-chip-id=2,qmi-board-id=255
```

The board-2.bin we had (from a newer linux-firmware) contained only `subsystem-device=3378` entries, none matching `1107`. So the driver could not find calibration data and never brought up the interface.

The upstream project's `scripts/fuxi-wcn7850-firmware.sh` handles this by taking an upstream reference-board calibration entry and rewriting its name to board-id 255. We applied the same idea with a script (see [`scripts/build/make_board1107.py`](../scripts/build/make_board1107.py)):

- Parse the `QCA-ATH12K-BOARD` binary format (TLV entries)
- Take one calibration blob (e.g. the `subsystem-device=3378, board-id=260` entry)
- Emit a new board-2.bin with that blob renamed to `subsystem-device=1107, board-id=255`, keeping the regdb entries
- Result: ~113 KB (vs the original 1.9 MB), named `board-2.bin`

> Note: do **not** put an Android `regdb.bin` in this directory — the upstream firmware crashes (RDDM) with it. The regdb TLV inside board-2.bin is used instead.

## Cause 3 — do not unbind/rebind a half-initialized ath12k

The upstream docs warn: manually unbinding/rebinding ath12k before it finishes initializing can hang the whole device (QMI `-5` errors). After fixing board-2.bin, do a **clean reboot** and let `fuxi-firmware-devices` bind it once — do not poke it manually.

## Verification

After a clean boot with both fixes:

```bash
iw dev
# phy#0
#     Interface wlp1s0
#         addr 00:03:7f:xx:xx:xx
#         type managed

iw dev wlp1s0 scan | grep SSID
# (lists networks)

wpa_supplicant -B -i wlp1s0 -c /etc/wpa_supplicant/wpa_supplicant.conf -D nl80211
wpa_cli -i wlp1s0 status
# wpa_state=COMPLETED
```

The final image includes `fuxi-wifi-connect.service` which automates all of this, including `iw dev wlp1s0 set power_save off` and DHCP via `busybox udhcpc`.

## Result on real hardware

```
SSID: <your network>, signal -47 dBm
RX ~206 Mbit/s, TX ~310 Mbit/s (HE-MCS)
IPv4 via DHCP, external HTTP works
```
