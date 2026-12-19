#!/bin/bash
# Read-only health check of the running fuxi Linux system.
# Run over SSH on the device: bash health_check.sh
echo "=== kernel ==="; uname -a
echo "=== memory ==="; free -h | head -2
echo "=== storage ==="; df -h / | tail -1
echo "=== time ==="; date -u
echo "=== failed units ==="; systemctl --failed --no-pager 2>&1 | grep -E 'loaded|●' || true
echo "=== fuxi services ==="
for s in ssh fuxi-usbnet fuxi-firmware-devices fuxi-wifi-connect fuxi-wifi-regdom fuxi-resize fuxi-timefix; do
    echo "$s: $(systemctl is-active $s 2>&1)"
done
echo "=== USB network ==="; ip -4 addr show usb0 2>/dev/null | grep inet || true
echo "=== WiFi ==="; iw dev 2>&1 | grep Interface || echo "no wlan interface"
iw dev wlp1s0 link 2>&1 | grep -E 'SSID|signal' || true
echo "=== ADSP ==="; cat /sys/class/remoteproc/remoteproc1/state 2>&1 || true
echo "=== battery ==="
for f in status capacity current_now voltage_now; do
    echo "$f=$(cat /sys/class/power_supply/qcom-battmgr-bat/$f 2>/dev/null)"
done
echo "=== framebuffer ==="; ls -l /dev/fb0 2>&1 || true
