#!/usr/bin/env bash
# Show the power profile beside the load: status prints one line of waybar JSON (empty text on balanced, so the module hides); next cycles power-saver, balanced, performance.
set -Eeuo pipefail

dest=org.freedesktop.UPower.PowerProfiles
path=/org/freedesktop/UPower/PowerProfiles

# The icons are the JSON escapes of U+F06C and U+F135, built so no escape is typed whole.
bs='\'
saver_icon="${bs}uf06c"
perf_icon="${bs}uf135"

active() {
    local reply
    reply="$(busctl --system get-property "$dest" "$path" "$dest" ActiveProfile)"
    reply="${reply#s \"}"
    printf '%s' "${reply%\"}"
}

status() {
    local profile text=""
    profile="$(active)" || exit 0
    case "$profile" in
        power-saver) text="$saver_icon" ;;
        performance) text="$perf_icon" ;;
    esac
    printf '{"text": "%s", "tooltip": "power profile: %s (click: next)", "class": "%s"}\n' "$text" "$profile" "$profile"
}

next() {
    local profile target
    profile="$(active)" || exit 0
    case "$profile" in
        power-saver) target=balanced ;;
        balanced) target=performance ;;
        *) target=power-saver ;;
    esac
    busctl --system set-property "$dest" "$path" "$dest" ActiveProfile s "$target" || exit 0
    pkill -RTMIN+11 -xu "$USER" waybar 2>/dev/null || true
}

case "${1:-status}" in
    next) next ;;
    status) status ;;
    *) echo "usage: ${0##*/} next|status" >&2; exit 2 ;;
esac
