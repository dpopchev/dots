#!/usr/bin/env bash
# Power menu: lock, suspend, log out, reboot, shut down; the waybar power icon runs it.
#
# Lock and suspend act at once; the three that end the session ask first.
set -Eeuo pipefail

lock=~/.config/sway/scripts/lock.sh

choice="$(printf '%s\n' Lock Suspend "Log out" Reboot "Shut down" |
    rofi -dmenu -i -p power)" || exit 0

confirm() {
    [[ "$(printf '%s\n' No Yes | rofi -dmenu -i -p "$1?")" == Yes ]]
}

case "$choice" in
    Lock)        "$lock" ;;
    # Lock first, so the machine wakes up locked; lock.sh -f returns once locked.
    Suspend)     "$lock" && systemctl suspend ;;
    "Log out")   confirm "Log out" && swaymsg exit ;;
    Reboot)      confirm "Reboot" && systemctl reboot ;;
    "Shut down") confirm "Shut down" && systemctl poweroff ;;
esac
exit 0
