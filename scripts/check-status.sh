#!/bin/sh
# Read-only status check for Third Party Controller Support for Tizen.
set -u
D="${TIZ0WN_DIR:-/opt/usr/share/tvroot}"

echo "=== boot.log (tail 10) ==="
tail -n 10 "$D/boot.log" 2>&1

echo "=== xpad-gamepads.log ==="
cat "$D/xpad-gamepads.log" 2>&1

echo "=== boot hook present? ==="
grep -n 'xpad-gamepads' "$D/boot" 2>&1 || echo "NOT FOUND"

echo "=== xpad/new_id count ==="
wc -l < /sys/bus/usb/drivers/xpad/new_id 2>&1

echo "=== USB devices ==="
for dev in /sys/bus/usb/devices/*; do
    [ -f "$dev/idVendor" ] || continue
    echo "$(basename "$dev"): $(cat "$dev/idVendor"):$(cat "$dev/idProduct") $(cat "$dev/manufacturer" 2>/dev/null) | $(cat "$dev/product" 2>/dev/null)"
done

echo "=== /dev/input/js* ==="
ls -la /dev/input/js* 2>&1

echo "=== /proc/bus/input/devices (controllers) ==="
grep -B1 -A3 -iE 'xbox|gamepad|playstation|sony|gamesir|8bitdo' /proc/bus/input/devices 2>&1
