#!/usr/bin/env bash
# Keep the laptop running with the lid closed: toggle holds or releases a handle-lid-switch inhibitor; status prints one line of waybar JSON.
set -Eeuo pipefail

state_dir="${LID_STATE_DIR:-${XDG_RUNTIME_DIR:-/tmp}}"
pidfile="$state_dir/lid-inhibit.pid"

held_pid() {
    local pid
    [[ -r "$pidfile" ]] || return 1
    pid="$(cat "$pidfile")"
    [[ -n "$pid" ]] && kill -0 "$pid" 2>/dev/null || return 1
    echo "$pid"
}

toggle() {
    local pid
    if pid="$(held_pid)"; then
        pkill -P "$pid" 2>/dev/null || true
        kill "$pid" 2>/dev/null || true
        rm -f "$pidfile"
    else
        setsid systemd-inhibit --what=handle-lid-switch --who=waybar --why=keep-running sleep infinity >/dev/null 2>&1 &
        echo "$!" >"$pidfile"
        disown
        sleep 0.3
    fi
    pkill -RTMIN+9 waybar 2>/dev/null || true
}

status() {
    if held_pid >/dev/null; then
        printf '{"text": "\\uf023", "tooltip": "lid closed: keep running (click: suspend)", "class": "keep"}\n'
    else
        printf '{"text": "\\uf186", "tooltip": "lid closed: suspend (click: keep running)", "class": "suspend"}\n'
    fi
}

alert() {
    if held_pid >/dev/null; then
        status
    else
        printf '{"text": "", "tooltip": "", "class": "suspend"}\n'
    fi
}

# Lock on a lid close, only while the inhibitor is held: logind then takes no action, so swayidle's before-sleep lock never runs.
lid_closed() {
    held_pid >/dev/null || return 0
    # Foreground: sway's exec already forks, so the bindswitch returns at once.
    "${LOCK_CMD:-$HOME/.config/sway/scripts/lock.sh}" >/dev/null 2>&1 || true
}

case "${1:-status}" in
    toggle) toggle ;;
    status) status ;;
    alert) alert ;;
    lid-closed) lid_closed ;;
    *) echo "usage: ${0##*/} toggle|status|alert|lid-closed" >&2; exit 2 ;;
esac
