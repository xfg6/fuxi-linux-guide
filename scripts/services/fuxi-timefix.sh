#!/bin/sh
# fuxi: set DNS, then sync real time from an HTTP Date header (no RTC on device).
# Retries a few times for network readiness, then falls back to a fixed date.
echo 'nameserver 114.114.114.114' > /etc/resolv.conf
echo 'nameserver 8.8.8.8' >> /etc/resolv.conf

FALLBACK='2026-12-19 06:00:00'
for i in 1 2 3; do
    HD=$(busybox wget -S -O /dev/null -T 8 http://www.baidu.com 2>&1 \
         | grep -i "Date:" | head -1 | sed 's/.*Date: //')
    if [ -n "$HD" ] && date -s "$HD" 2>/dev/null; then
        echo "time synced: $HD" > /var/log/fuxi-timefix.log
        exit 0
    fi
    sleep 10
done
date -s "$FALLBACK" 2>/dev/null
echo "time fallback: $FALLBACK" > /var/log/fuxi-timefix.log
exit 0
