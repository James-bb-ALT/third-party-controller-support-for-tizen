# Third Party Controller Support for Tizen

Lightweight, persistent tooling to make popular third-party XInput USB gamepads (GameSir, 8BitDo incl. Wireless Adapters, Flydigi, Machenike, Beitong, PXN, PowerA, Nacon, and more) and Sony DualSense Edge work on **rooted Samsung Tizen TVs** — surviving cold reboots without recompiling kernel modules or modifying `manifest.json`.

## Why This Works

Many Samsung Tizen TVs (including Tizen 5.5 on Linux `4.1.10`) ship with `xpad`, `hid_sony`, and `hid_playstation` already built in, yet their older USB/HID ID tables do not recognize newer third-party controllers.

Linux exposes dynamic ID registration through sysfs:

- **XInput controllers (USB interface class `0xFF`):** write `<vid> <pid> ff` to `/sys/bus/usb/drivers/xpad/new_id`.
- **DualSense Edge:** write `0003 054c 0df2` (USB) and `0005 054c 0df2` (Bluetooth) to `/sys/bus/hid/drivers/playstation/new_id`.

Because `new_id` entries live in RAM, they vanish on reboot. This tooling installs a small POSIX `sh` script (`xpad-gamepads.sh`) and hooks it into the TV's existing persistent root boot script (`/opt/usr/share/tvroot/boot`) so all IDs are registered automatically on every cold boot.

Using class `0xFF` ensures `xpad` never steals standard HID (`0x03`) devices such as keyboards, mice, or DInput receivers.

## Verified Hardware & Cold-Boot Evidence

Tested on:
- **TV:** Samsung `UN58TU7020GXZD` (`20_KANTSU2_UHD_BASIC`)
- **OS / Kernel:** Tizen `5.5` / Linux `4.1.10 #1 SMP PREEMPT armv7l` (`T-KTSU2UABC-2743.0`)
- **Root setup:** Persistent root layout under `/opt/usr/share/tvroot/` (`boot` + `agent` + `manifest.json`)

Observed results:
- **Live controller detection (GameSir T4 Lite in XInput mode):**
  - USB: `3537:1040` (`2.4G | XBOX 360 For Windows`)
  - Input device created: `Generic X-Box pad` (`/dev/input/js1` and `event13`)
- **Cold-boot persistence verified after full restart:**
  - `/opt/usr/share/tvroot/boot.log`: `1970-01-01T00:00:06Z xpad-gamepads start requested`
  - `/opt/usr/share/tvroot/xpad-gamepads.log`: `tries=12 xpad_done=1 added=47 skipped=0 failed=0 ps_done=1 ps=applied`
  - `/sys/bus/usb/drivers/xpad/new_id`: `47` entries registered automatically
- **Why the 60 s retry loop matters:** On cold boot, `xpad-gamepads.sh` needed `tries=12` (~24 seconds after `boot` launched it) before both driver `new_id` sysfs nodes became available and writable. A one-shot script without retry would miss them.

> Compatibility note: other Tizen versions/models with different kernels or root layouts may have different driver paths or built-in modules.

## Prerequisites

- A **rooted Samsung Tizen TV** with a persistent boot hook at `/opt/usr/share/tvroot/boot` (e.g., `tiz0wn`). This repository does **not** include any rooting exploit.
- A way to run commands as `root` on your TV (your existing root agent queue or root shell).
- **Important (UEP):** On Tizen 5.5, UEP blocks direct execution of unsigned script files by path — and even `sh -n /path/to/file`. Always execute and syntax-check scripts **by content**:
  ```sh
  sh -c "$(cat /path/to/script.sh)"
  sh -n -c "$(cat /path/to/script.sh)"
  ```

## Repository Contents

| File | Purpose |
| --- | --- |
| [`scripts/xpad-gamepads.sh`](scripts/xpad-gamepads.sh) | Registers 47 XInput VID:PIDs into `xpad/new_id` and DualSense Edge into `playstation/new_id`. Waits up to 60 s at boot for drivers, avoids duplicates, and writes a single-line bounded log (`xpad-gamepads.log`). |
| [`scripts/install-persistence.sh`](scripts/install-persistence.sh) | Backs up `boot` to `boot.orig` (once), installs `xpad-gamepads.sh` (`0755`), validates both scripts via `sh -n -c`, adds 4 non-blocking lines before `exit 0` in `boot`, and runs registration immediately. |
| [`scripts/uninstall-persistence.sh`](scripts/uninstall-persistence.sh) | Restores `boot` from `boot.orig` (optionally pass `purge` to delete `xpad-gamepads.sh` and its log). |
| [`scripts/check-status.sh`](scripts/check-status.sh) | Read-only diagnostic script: `boot.log` tail, `xpad-gamepads.log`, hook check, `xpad/new_id` count, USB devices, `/dev/input/js*`, and controller input entries. |
| [`docs/SUPPORTED_CONTROLLERS.md`](docs/SUPPORTED_CONTROLLERS.md) | Full table of registered VID:PIDs plus native Tizen 5.5 built-in drivers. |

## Does `manifest.json` Need to Be Changed?

**No.** On the tested `tiz0wn` layout:
- `/etc/profile.d/bash_prompt_custom.sh` launches `boot` directly without checking `hook_sha256`.
- `/opt/usr/share/tvroot/rollback` only references `manifest.json` for carrier rollback data on the raw partition, never `hook_sha256`.

Leaving `manifest.json` untouched preserves the original installation's audit metadata. `install-persistence.sh` also creates `/opt/usr/share/tvroot/boot.orig` as a byte-exact backup before making any edit.

## Installation (Step by Step)

1. Copy `scripts/xpad-gamepads.sh` and `scripts/install-persistence.sh` to a temporary directory on the TV (keeping **LF line endings** — `.gitattributes` enforces this).

2. Run `install-persistence.sh` **as `root`** by content:
   ```sh
   sh -c "$(cat /path/to/install-persistence.sh)" sh /path/to/xpad-gamepads.sh
   ```
   What it does:
   - Creates `/opt/usr/share/tvroot/boot.orig` if it does not already exist.
   - Installs `/opt/usr/share/tvroot/xpad-gamepads.sh` with mode `0755` after syntax checking with `sh -n -c`.
   - Inserts these exact 4 lines right before the final `exit 0` of `/opt/usr/share/tvroot/boot`:
     ```sh
     if [ -f "$D/xpad-gamepads.sh" ]; then
         sh -c "$(cat "$D/xpad-gamepads.sh")" </dev/null >/dev/null 2>&1 &
         log "xpad-gamepads start requested"
     fi
     ```
   - Runs `xpad-gamepads.sh` immediately so controllers work right away without rebooting.
   - Never blocks boot (`</dev/null >/dev/null 2>&1 &`).
   - Safe to re-run (idempotent — will not double-patch `boot` or overwrite `boot.orig`).

3. If you use a non-default root directory, set `TIZ0WN_DIR` before running:
   ```sh
   TIZ0WN_DIR=/custom/tvroot sh -c "$(cat /path/to/install-persistence.sh)" sh /path/to/xpad-gamepads.sh
   ```

4. Reboot the TV once to confirm cold-boot persistence.

### Executing Manually (Without Persistence)

If you only want to test temporarily (until next reboot):
```sh
sh -c "$(cat /path/to/xpad-gamepads.sh)"
```

## Verification

Run [`scripts/check-status.sh`](scripts/check-status.sh) as `root` (by content):
```sh
sh -c "$(cat /path/to/check-status.sh)"
```

Expected healthy output after a cold reboot:
- `boot.log` ends with `xpad-gamepads start requested`.
- `xpad-gamepads.log` shows `xpad_done=1 added=47 skipped=0 failed=0 ps_done=1 ps=applied` (with `tries` > 0 if kernel modules loaded after `boot`).
- `xpad/new_id count` is `47`.
- When your controller is connected and paired in XInput mode, `/dev/input/js1` (or similar) appears alongside the TV's `Virtual Gamepad` (`js0`), and `/proc/bus/input/devices` lists `Generic X-Box pad`.

## Supported Controllers

See [`docs/SUPPORTED_CONTROLLERS.md`](docs/SUPPORTED_CONTROLLERS.md) for the full table covering GameSir, 8BitDo (controllers + Wireless Adapters v1/v2), Flydigi, Machenike, Beitong/BETOP, PXN, PowerA, Nacon, OneXPlayer/ShanWan, Black Shark, Turtle Beach, ASUS ROG, Corsair, Snakebyte, Sony DualSense Edge, and native Tizen 5.5 built-in drivers (`hid_sony` PS4 v1/v2/dongle, `hid_playstation` DualSense, etc.).

## Adding a New Controller

1. Plug the controller (or dongle) into the TV in **XInput mode** and run `check-status.sh` to find its `VID:PID` under `=== USB devices ===` (lowercase hex, e.g. `3537:1040`).
2. Confirm its USB interface uses class `ff` (XInput) — check `/sys/bus/usb/devices/*/bInterfaceClass`.
   - Note: on Linux `4.1.10`, the 5-argument `xpad/new_id` syntax (`<vid> <pid> ff 045e 028e`) can return `No such device`. Always use the **3-argument** format `<vid> <pid> ff`.
3. Add `add_xpad <vid> <pid>` to `register_xpad()` in `/opt/usr/share/tvroot/xpad-gamepads.sh`.
4. Re-run `sh -c "$(cat /opt/usr/share/tvroot/xpad-gamepads.sh)"` and check `xpad-gamepads.log`.

## Troubleshooting

### GameSir 2.4 GHz dongle shows `3537:2106` (`Zikway | HID zk`)
That is the dongle's **idle/unpaired state** (vendor HID usage page `0xFF7A`, no gamepad events). Power on and pair the controller in **XInput mode** so the dongle switches to its active XInput USB ID (e.g., `3537:1040` `2.4G | XBOX 360 For Windows`), which `xpad` immediately claims.

### `sh -n` fails with `[uep][bash] the file is NOT signed!!`
Do not pass script paths directly to `sh` or `sh -n`. Use:
```sh
sh -n -c "$(cat /path/to/script.sh)"
```

### `cat /sys/bus/hid/drivers/playstation/new_id` says `Permission denied`
That sysfs file is write-only (`--w-------`) on Tizen 5.5, even for `root`. That is normal — `xpad-gamepads.sh` tracks it per boot with `/tmp/xpad-gamepads-ps.applied`.

### After a reboot, `/tmp/...` helper directories disappeared
`/tmp` is a `tmpfs` cleared on every boot. Always store persistent scripts under `/opt/usr/share/tvroot/` (and drop jobs directly into `/opt/usr/share/tvroot/cmd/in/` if using the `tiz0wn` agent queue).

## Rollback / Uninstall

Restore the original `boot` script (keeping `xpad-gamepads.sh` around):
```sh
sh -c "$(cat /path/to/uninstall-persistence.sh)"
```

Restore `boot` **and** delete `xpad-gamepads.sh`, `xpad-gamepads.log`, and the tmp marker:
```sh
sh -c "$(cat /path/to/uninstall-persistence.sh)" sh purge
```

Or revert manually in one line:
```sh
cp -p /opt/usr/share/tvroot/boot.orig /opt/usr/share/tvroot/boot
```

Dynamic `new_id` entries in kernel memory clear automatically on the next reboot.

## License

[MIT](LICENSE)
