#!/usr/bin/env bash
# Step the ThinkPad keyboard backlight one level, wrapping to off: 0 -> 1 -> 2 -> 0.
set -Eeuo pipefail

device="${KBD_BACKLIGHT_DEVICE:-tpacpi::kbd_backlight}"

now="$(brightnessctl -d "$device" get)"
max="$(brightnessctl -d "$device" max)"
brightnessctl -q -d "$device" set "$(((now + 1) % (max + 1)))"
