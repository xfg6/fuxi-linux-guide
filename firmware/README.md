# Firmware

Proprietary firmware blobs are **not** included in this repository. Extract them from your own device.

## WiFi (WCN7850 / ath12k)

Files needed in `/lib/firmware/ath12k/WCN7850/hw2.0/`:
- `amss.bin` — decompress `amss.bin.zst` from linux-firmware (`zstd -d`)
- `m3.bin` — decompress `m3.bin.zst`
- `board-2.bin` — rewrite a calibration entry to board-id 255 / subsystem-device 1107 using [`scripts/build/make_board1107.py`](../scripts/build/make_board1107.py)

Do **not** place an Android `regdb.bin` here — it crashes the upstream firmware. The regdb TLV inside board-2.bin is used.

## ADSP (battery / charging state)

Extract from the Android `modem_a` partition (read-only) — see [`scripts/build/extract_adsp.sh`](../scripts/build/extract_adsp.sh). 64 files (`adsp.mdt`, `adsp.b00`..`adsp.b58`, `adsp_dtb.*`, `adspr.jsn`, ...) go into `/lib/firmware/qcom/sm8550/xiaomi/fuxi/`.

## Why not bundled

These are Qualcomm/Xiaomi proprietary binaries. Redistribution is not permitted. The `.gitignore` excludes them.
