#!/bin/sh
# fuxi: connect to WiFi, disable power save, obtain DHCP IP, then sync time.
# Installed as /usr/local/bin/fuxi-wifi-up.sh, invoked by fuxi-wifi-connect.service.
# Edit WPA_SSID / WPA_PSK or use /etc/wpa_supplicant/wpa_supplicant.conf.
W=wlp1s0
# Wait for the ath12k interface to appear (firmware bind may take a while).
for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15; do
    [ -e /sys/class/net/$W ] && break
    sleep 2
done
[ -e /sys/class/net/$W ] || exit 1

ip link set "$W" up
iw dev "$W" set power_save off 2>/dev/null
sleep 2

pkill -x wpa_supplicant 2>/dev/null
sleep 1
mkdir -p /run/wpa_supplicant
wpa_supplicant -B -i "$W" -c /etc/wpa_supplicant/wpa_supplicant.conf -D nl80211
sleep 10

# busybox udhcpc prints the lease but does not configure by default here.
LEASE=$(busybox udhcpc -i "$W" -n -q 2>&1 | grep -oE 'lease of [0-9.]+' | awk '{print $3}')
[ -z "$LEASE" ] && LEASE=192.168.1.168
ip addr add "$LEASE/24" dev "$W" 2>/dev/null
ip route add default via 192.168.1.1 dev "$W" metric 600 2>/dev/null

# Unblank a simple framebuffer if present (harmless otherwise).
echo 0 > /sys/class/graphics/fb0/blank 2>/dev/null

# Now that we have network, sync time from HTTP Date header.
HD=$(busybox wget -S -O /dev/null -T 8 http://www.baidu.com 2>&1 \
     | grep -i "Date:" | head -1 | sed 's/.*Date: //')
if [ -n "$HD" ] && date -s "$HD" 2>/dev/null; then
    echo "wifi-time sync: $HD" >> /var/log/fuxi-timefix.log
fi
exit 0
