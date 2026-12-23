#!/bin/sh
# Install xpad-gamepads.sh and hook it into $TVROOT_DIR/boot persistently.
# Does NOT modify manifest.json or /etc/profile.d/bash_prompt_custom.sh.
#
# Usage on a rooted Tizen TV (run by content due to UEP):
#   sh -c "$(cat /path/to/install-persistence.sh)" sh /path/to/xpad-gamepads.sh
#
# Or if xpad-gamepads.sh is already copied to $TVROOT_DIR/xpad-gamepads.sh:
#   sh -c "$(cat /path/to/install-persistence.sh)"
set -u
PATH=${PATH:-/usr/sbin:/usr/bin:/sbin:/bin}
export PATH

D="${TIZ0WN_DIR:-/opt/usr/share/tvroot}"
SRC_SCRIPT="${1:-$D/xpad-gamepads.sh}"

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: must run as root."
    exit 1
fi

if [ ! -f "$D/boot" ]; then
    echo "ERROR: $D/boot not found. Ensure persistent root (e.g. tiz0wn) is installed."
    exit 1
fi

if [ ! -f "$SRC_SCRIPT" ]; then
    echo "ERROR: source script not found: $SRC_SCRIPT"
    exit 1
fi

# 1. Back up original boot script once (never overwrite an existing backup).
if [ ! -f "$D/boot.orig" ]; then
    cp -p "$D/boot" "$D/boot.orig" || { echo "ERROR: failed to create $D/boot.orig"; exit 1; }
    echo "Backup created: $D/boot.orig"
else
    echo "Backup already exists: $D/boot.orig"
fi
echo "boot.orig sha256: $(sha256sum "$D/boot.orig" | cut -d ' ' -f 1)"

# 2. Install xpad-gamepads.sh atomically (UEP-safe syntax check via -c).
XPAD_TMP="$D/.xpad-gamepads.sh.tmp.$$"
if [ "$SRC_SCRIPT" != "$D/xpad-gamepads.sh" ]; then
    cp "$SRC_SCRIPT" "$XPAD_TMP" || { echo "ERROR: copy failed"; rm -f "$XPAD_TMP"; exit 1; }
    sh -n -c "$(cat "$XPAD_TMP")" || { echo "ERROR: xpad-gamepads.sh syntax error"; rm -f "$XPAD_TMP"; exit 1; }
    chmod 0755 "$XPAD_TMP"
    mv -f "$XPAD_TMP" "$D/xpad-gamepads.sh"
    echo "Installed: $D/xpad-gamepads.sh"
else
    sh -n -c "$(cat "$D/xpad-gamepads.sh")" || { echo "ERROR: xpad-gamepads.sh syntax error"; exit 1; }
    chmod 0755 "$D/xpad-gamepads.sh"
    echo "Validated existing: $D/xpad-gamepads.sh"
fi

# 3. Patch boot idempotently (insert 4 non-blocking lines before final `exit 0`).
if grep -q 'xpad-gamepads\.sh' "$D/boot"; then
    echo "Boot hook already present in $D/boot (no change needed)."
else
    LAST_LINE=$(tail -n 1 "$D/boot")
    if [ "$LAST_LINE" != "exit 0" ]; then
        echo "ERROR: expected last line of $D/boot to be 'exit 0', got: [$LAST_LINE]"
        exit 1
    fi
    BOOT_TMP="$D/.boot.tmp.$$"
    awk '{ lines[NR] = $0 } END {
        for (i = 1; i < NR; i++) print lines[i]
        print "if [ -f \"$D/xpad-gamepads.sh\" ]; then"
        print "    sh -c \"$(cat \"$D/xpad-gamepads.sh\")\" </dev/null >/dev/null 2>&1 &"
        print "    log \"xpad-gamepads start requested\""
        print "fi"
        print lines[NR]
    }' "$D/boot" > "$BOOT_TMP" || { echo "ERROR: awk failed"; rm -f "$BOOT_TMP"; exit 1; }

    sh -n -c "$(cat "$BOOT_TMP")" || { echo "ERROR: patched boot syntax error"; rm -f "$BOOT_TMP"; exit 1; }
    chmod 0755 "$BOOT_TMP"
    mv -f "$BOOT_TMP" "$D/boot"
    echo "Patched: $D/boot"
fi

# 4. Run immediately so controllers work without waiting for a reboot.
sh -c "$(cat "$D/xpad-gamepads.sh")"
echo "boot sha256: $(sha256sum "$D/boot" | cut -d ' ' -f 1)"
echo "xpad-gamepads.log: $(cat "$D/xpad-gamepads.log" 2>/dev/null || echo missing)"
echo "xpad/new_id entries: $(wc -l < /sys/bus/usb/drivers/xpad/new_id 2>/dev/null || echo unavailable)"
echo "DONE"
