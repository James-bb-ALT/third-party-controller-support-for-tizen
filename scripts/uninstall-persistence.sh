#!/bin/sh
# Restore original $TVROOT_DIR/boot from boot.orig and optionally remove helper files.
# Usage on a rooted Tizen TV (run by content due to UEP):
#   sh -c "$(cat /path/to/uninstall-persistence.sh)"
# Pass "purge" as argument to also delete xpad-gamepads.sh and its log.
set -u
PATH=${PATH:-/usr/sbin:/usr/bin:/sbin:/bin}
export PATH

D="${TIZ0WN_DIR:-/opt/usr/share/tvroot}"
MODE="${1:-keep}"

if [ "$(id -u)" -ne 0 ]; then
    echo "ERROR: must run as root."
    exit 1
fi

if [ ! -f "$D/boot.orig" ]; then
    echo "ERROR: $D/boot.orig not found; nothing to restore."
    exit 1
fi

sh -n -c "$(cat "$D/boot.orig")" || { echo "ERROR: boot.orig failed syntax check"; exit 1; }
BOOT_TMP="$D/.boot.restore.$$"
cp -p "$D/boot.orig" "$BOOT_TMP" || { echo "ERROR: copy failed"; rm -f "$BOOT_TMP"; exit 1; }
chmod 0755 "$BOOT_TMP"
mv -f "$BOOT_TMP" "$D/boot"
echo "Restored: $D/boot from $D/boot.orig"
echo "boot sha256: $(sha256sum "$D/boot" | cut -d ' ' -f 1)"

if [ "$MODE" = "purge" ]; then
    rm -f "$D/xpad-gamepads.sh" "$D/xpad-gamepads.log" /tmp/xpad-gamepads-ps.applied
    echo "Removed xpad-gamepads.sh, xpad-gamepads.log, and tmp marker."
fi

echo "Note: currently registered kernel new_id entries clear automatically on the next reboot."
