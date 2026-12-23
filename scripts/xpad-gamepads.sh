#!/bin/sh
# Dynamically register popular third-party XInput (USB class 0xFF) gamepads
# and DualSense Edge with the TV built-in Linux 4.1.10 drivers.
# Safe to run at boot (waits up to 60s for modules) and safe to re-run.
# Class 0xFF never steals standard HID (class 0x03) devices.
set -u
PATH=${PATH:-/usr/sbin:/usr/bin:/sbin:/bin}
export PATH

TVROOT_DIR="${TIZ0WN_DIR:-/opt/usr/share/tvroot}"
XPAD_NEW="/sys/bus/usb/drivers/xpad/new_id"
PS_NEW="/sys/bus/hid/drivers/playstation/new_id"
PS_MARK="/tmp/xpad-gamepads-ps.applied"
LOG="$TVROOT_DIR/xpad-gamepads.log"

ts() {
    date -u '+%Y-%m-%dT%H:%M:%SZ' 2>/dev/null || echo unknown
}

xpad_done=0
xpad_added=0
xpad_skipped=0
xpad_failed=0

ps_done=0
ps_status="pending"

if [ -f "$PS_MARK" ]; then
    ps_done=1
    ps_status="already-applied"
fi

register_xpad() {
    existing=$(cat "$XPAD_NEW" 2>/dev/null || true)
    add_xpad() {
        vid="$1"
        pid="$2"
        case "$existing" in
            *"$vid $pid "*)
                xpad_skipped=$((xpad_skipped + 1))
                return 0
                ;;
        esac
        if printf '%s %s ff\n' "$vid" "$pid" > "$XPAD_NEW" 2>/dev/null; then
            existing="$existing
$vid $pid ff"
            xpad_added=$((xpad_added + 1))
        else
            xpad_failed=$((xpad_failed + 1))
        fi
    }

    # GameSir (0x3537)
    for pid in 1004 100e 100f 1010 1040 1041 1098 109c; do
        add_xpad 3537 "$pid"
    done

    # 8BitDo (0x2dc8) - controllers and USB Wireless Adapters v1/v2
    for pid in 2000 200a 200f 201e 3100 3104 3105 3106 3109 310a 310b 6001; do
        add_xpad 2dc8 "$pid"
    done

    # Flydigi (0x37d7), Machenike (0x2345), Beitong/BETOP (0x20bc), PXN (0x11ff)
    add_xpad 37d7 2501
    add_xpad 2345 e00b
    add_xpad 20bc 5134
    add_xpad 20bc 514a
    add_xpad 11ff 0511

    # PowerA (0x20d6) - newer VID absent from 4.1.10 xpad
    for pid in 2001 2009 2064 281f 400b 890b; do
        add_xpad 20d6 "$pid"
    done

    # Nacon (0x3285), OneXPlayer/ShanWan (0x2563), Black Shark (0x413d)
    for pid in 0603 0607 0614 0646 0662 0663; do
        add_xpad 3285 "$pid"
    done
    add_xpad 2563 058d
    add_xpad 413d 2104

    # Turtle Beach (0x10f5), ASUS ROG (0x0b05), Corsair (0x1b1c), Snakebyte (0x294b)
    add_xpad 10f5 7008
    add_xpad 10f5 7073
    add_xpad 0b05 1c92
    add_xpad 0b05 1d04
    add_xpad 1b1c 2b1f
    add_xpad 1b1c 2b2b
    add_xpad 294b 3303
    add_xpad 294b 3404
}

register_ps() {
    ps_ok=1
    if ! printf '0003 054c 0df2\n' > "$PS_NEW" 2>/dev/null; then
        ps_ok=0
    fi
    if ! printf '0005 054c 0df2\n' > "$PS_NEW" 2>/dev/null; then
        ps_ok=0
    fi
    if [ "$ps_ok" -eq 1 ]; then
        : > "$PS_MARK" 2>/dev/null || true
        ps_status="applied"
    else
        ps_status="partial-or-failed"
    fi
}

i=0
while [ "$i" -lt 30 ]; do
    if [ "$xpad_done" -eq 0 ] && [ -w "$XPAD_NEW" ]; then
        register_xpad
        xpad_done=1
    fi
    if [ "$ps_done" -eq 0 ] && [ -w "$PS_NEW" ]; then
        register_ps
        ps_done=1
    fi
    if [ "$xpad_done" -eq 1 ] && [ "$ps_done" -eq 1 ]; then
        break
    fi
    i=$((i + 1))
    sleep 2
done

printf '%s tries=%d xpad_done=%d added=%d skipped=%d failed=%d ps_done=%d ps=%s\n' \
    "$(ts)" "$i" "$xpad_done" "$xpad_added" "$xpad_skipped" "$xpad_failed" "$ps_done" "$ps_status" \
    > "$LOG" 2>/dev/null || true
