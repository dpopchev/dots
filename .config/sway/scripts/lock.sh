#!/usr/bin/env bash
# Lock the screen behind a blurred screenshot of each active output.
#
# The one lock command: $mod+BackSpace runs it, and config.d/90-swayidle.conf
# on idle, before sleep and on `loginctl lock-session`. -f returns once the
# screen is locked, as swayidle -w waits for it.
set -Eeuo pipefail

pgrep -xu "$USER" swaylock >/dev/null && exit 0

dir="$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/lock.XXXXXX")"
trap 'rm -rf "$dir"' EXIT

# Black, not swaylock's default white, on every output without a screenshot:
# one plugged in while locked, or all of them if grim failed.
args=(--color 000000)
while read -r output; do
    shot="$dir/$output.png"
    # grim writes uncompressed, magick blurs a tenth-size copy, swaylock scales
    # it up. A failure only costs this output its image; under set -e it would
    # skip the lock.
    if grim -l 0 -o "$output" "$shot" && magick "$shot" -scale 10% -blur 0x2 "$shot"; then
        args+=(--image "$output:$shot")
    fi
done < <(swaymsg -t get_outputs | jq -r '.[] | select(.active) | .name')

# Not exec: the EXIT trap must still remove the screenshots. -f returns once
# swaylock has loaded them and locked.
swaylock -f --scaling fill "${args[@]}"
