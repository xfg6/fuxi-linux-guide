#!/usr/bin/env python3
"""Rewrite a WCN7850 board-2.bin calibration entry to match the Xiaomi 13 PCI IDs.

The fuxi WCN7850 reports board_id 0xff (255) and PCI subsystem-device 0x1107.
Upstream linux-firmware board-2.bin files often only have 3378/82 entries.
This script takes one calibration blob and renames it to the 1107/255 name the
driver looks up, keeping the regdb TLV entries intact.

Usage:
    python3 make_board1107.py <board-2.bin.zst> <out-board-2.bin> [src-name] [dst-name]

The source file may be zstd-compressed (.zst) or plain.
"""
import struct, sys, subprocess

MAGIC = b"QCA-ATH12K-BOARD\0"
DEFAULT_SRC = "bus=pci,vendor=17cb,device=1107,subsystem-vendor=17cb,subsystem-device=3378,qmi-chip-id=2,qmi-board-id=260"
DEFAULT_DST = "bus=pci,vendor=17cb,device=1107,subsystem-vendor=17cb,subsystem-device=1107,qmi-chip-id=2,qmi-board-id=255"

def read_file(path):
    with open(path, "rb") as f:
        data = f.read()
    if data[:4] == b"\x28\xb5\x2f\xfd":  # zstd magic
        return subprocess.run(["zstd", "-dcq", path], capture_output=True, check=True).stdout
    return data

def pad(b):
    return b + b"\0" * (-len(b) % 4)

def ie(i, b):
    return struct.pack("<II", i, len(b)) + pad(b)

def ies(buf):
    o = 0
    while o + 8 <= len(buf):
        i, l = struct.unpack_from("<II", buf, o)
        yield i, buf[o + 8:o + 8 + l]
        o += 8 + ((l + 3) & ~3)

def main():
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(2)
    src_path, out_path = sys.argv[1], sys.argv[2]
    name_src = sys.argv[3] if len(sys.argv) > 3 else DEFAULT_SRC
    name_dst = sys.argv[4] if len(sys.argv) > 4 else DEFAULT_DST

    d = read_file(src_path)
    assert d.startswith(MAGIC), "Not a QCA-ATH12K-BOARD file"
    top = list(ies(d[len(pad(MAGIC)):]))
    bd = None
    regdb = []
    for i, x in top:
        sub = dict(ies(x))
        if i == 0 and sub.get(0, b"").decode() == name_src:
            bd = sub.get(1)
        if i == 1:
            regdb.append(x)
    assert bd is not None, "source calibration entry not found; list entries and pick another src-name"
    assert regdb, "no regdb entries found"

    blob = pad(MAGIC) + ie(0, ie(0, name_dst.encode()) + ie(1, bd))
    for r in regdb:
        blob += ie(1, r)
    with open(out_path, "wb") as f:
        f.write(blob)
    print(f"wrote {out_path} ({len(blob)} bytes), {name_src} -> {name_dst}, regdb entries: {len(regdb)}")

if __name__ == "__main__":
    main()
