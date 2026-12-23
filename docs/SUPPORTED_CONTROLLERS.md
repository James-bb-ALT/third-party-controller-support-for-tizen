# Supported Controllers

This list covers the dynamic IDs registered by [`scripts/xpad-gamepads.sh`](../scripts/xpad-gamepads.sh) plus the native drivers already shipped on Samsung Tizen 5.5 (`UN58TU7020GXZD`, Linux `4.1.10`).

## Dynamically Registered `xpad` IDs (47 XInput entries, USB class `0xFF`)

IDs are sourced from upstream [`paroj/xpad`](https://github.com/paroj/xpad) and registered using the 3-argument format `<vendor> <product> ff`. Using class `0xFF` ensures `xpad` only binds XInput vendor-specific interfaces and never steals standard HID (`0x03`) keyboards, mice, or DInput controllers.

| Brand | Vendor ID | Product IDs | Notes |
| --- | --- | --- | --- |
| **GameSir** | `3537` | `1004`, `100e`, `100f`, `1010`, `1040`, `1041`, `1098`, `109c` | Includes T4 Lite / 2.4 GHz dongle active XInput mode (`3537:1040`, verified live). |
| **8BitDo** | `2dc8` | `2000`, `200a`, `200f`, `201e`, `3100`, `3104`, `3105`, `3106`, `3109`, `310a`, `310b`, `6001` | Includes controllers and USB Wireless Adapters v1/v2 (XInput mode, e.g. for PS4/DualShock 4). |
| **Flydigi** | `37d7` | `2501` | XInput mode. |
| **Machenike** | `2345` | `e00b` | XInput mode. |
| **Beitong / BETOP** | `20bc` | `5134`, `514a` | XInput mode. |
| **PXN** | `11ff` | `0511` | XInput mode. |
| **PowerA** | `20d6` | `2001`, `2009`, `2064`, `281f`, `400b`, `890b` | Newer VID absent from Linux `4.1.10` `xpad`. |
| **Nacon** | `3285` | `0603`, `0607`, `0614`, `0646`, `0662`, `0663` | XInput mode. |
| **OneXPlayer / ShanWan** | `2563` | `058d` | XInput mode. |
| **Black Shark** | `413d` | `2104` | XInput mode. |
| **Turtle Beach** | `10f5` | `7008`, `7073` | XInput mode. |
| **ASUS ROG** | `0b05` | `1c92`, `1d04` | XInput mode. |
| **Corsair** | `1b1c` | `2b1f`, `2b2b` | XInput mode. |
| **Snakebyte** | `294b` | `3303`, `3404` | XInput mode. |

## Dynamically Registered `hid_playstation` IDs

| Controller | Bus | Vendor ID | Product ID |
| --- | --- | --- | --- |
| **Sony DualSense Edge** | USB (`0003`) & Bluetooth (`0005`) | `054c` | `0df2` |

> **Note:** `/sys/bus/hid/drivers/playstation/new_id` is write-only (`--w-------`) on Tizen 5.5, so `xpad-gamepads.sh` tracks completion per boot with `/tmp/xpad-gamepads-ps.applied`.

## Already Supported Natively on Tizen 5.5 (Reference)

On the tested `UN58TU7020GXZD` (Linux `4.1.10`), these kernel drivers were already present and loaded:

- `xpad` (standard Xbox 360 / older XInput devices)
- `hid_microsoft`, `hid_xpadneo`
- `hid_sony` (DualShock 4 v1 `054c:05c4`, v2 `054c:09cc`, official Sony USB Wireless Adaptor `054c:0ba0`, DualShock 3 `054c:0268`)
- `hid_playstation` (DualSense `054c:0ce6`)
- `hid_logitech`, `hid_nvidia`, `hid_amazon`, `hid_samsung`
- `ff_memless` (force feedback helper)

`hid_nintendo` is not included in the tested TV's `4.1.10` kernel.
