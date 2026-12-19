#!/bin/bash
# Host-side USB networking for the device (run on the PC/VM after device boots).
# The device configures usb0 = 10.42.0.2; the host side must be 10.42.0.1.
# This is NOT persistent — re-run after every device reboot.
IFACE=${1:-}
if [ -z "$IFACE" ]; then
    echo "USB network interfaces (enx*):"
    ip -br link | grep -E '^enx' || true
    echo "Usage: host_usbnet.sh <iface>   e.g. host_usbnet.sh enx02f0c5130001"
    exit 0
fi
ip addr add 10.42.0.1/24 dev "$IFACE" 2>/dev/null || true
ip link set "$IFACE" up
echo "Route:"
ip route get 10.42.0.2
echo "Ping:"
ping -c 2 10.42.0.2
echo "SSH: ssh root@10.42.0.2"
