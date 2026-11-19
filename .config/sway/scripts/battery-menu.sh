#!/usr/bin/env bash
# Battery menu: pick when charging starts and stops; the waybar battery click runs it.
#
# The ThinkPad EC holds the thresholds (thinkpad_acpi); writing them needs
# root, so pkexec asks for the password through the session's polkit agent.
set -Eeuo pipefail

readonly BAT=/sys/class/power_supply/BAT0
readonly START_FILE="$BAT/charge_control_start_threshold"
readonly END_FILE="$BAT/charge_control_end_threshold"

if [[ ! -e "$START_FILE" ]]; then
    rofi -e "No charge thresholds on this battery ($START_FILE)."
    exit 0
fi

start="$(<"$START_FILE")"
end="$(<"$END_FILE")"

choice="$(printf '%s\n' \
    "Protect   75 -> 80   (mostly plugged in)" \
    "Balanced  60 -> 90" \
    "Full       0 -> 100  (before travel)" \
    "Custom..." |
    rofi -dmenu -i -p "charging now $start -> $end")" || exit 0

case "$choice" in
    Protect*)  set -- 75 80 ;;
    Balanced*) set -- 60 90 ;;
    Full*)     set -- 0 100 ;;
    Custom*)
        reply="$(rofi -dmenu -p "start stop (e.g. 40 80)" </dev/null)" || exit 0
        # shellcheck disable=SC2086 # split the reply into two numbers
        set -- $reply
        ;;
    *) exit 0 ;;
esac

if ! [[ "${1:-}" =~ ^[0-9]+$ && "${2:-}" =~ ^[0-9]+$ ]] || (($1 >= $2 || $2 > 100)); then
    rofi -e "Thresholds must be two numbers, 0 <= start < stop <= 100; got: $*"
    exit 0
fi

# The EC refuses a start above the current stop, so write in the order that
# keeps start < stop at every step.
if (($1 >= end)); then
    order='echo "$2" >"$4" && echo "$1" >"$3"'
else
    order='echo "$1" >"$3" && echo "$2" >"$4"'
fi
pkexec bash -c "$order" _ "$1" "$2" "$START_FILE" "$END_FILE" || exit 0

rofi -e "Charging now starts below $(<"$START_FILE")% and stops at $(<"$END_FILE")%."
