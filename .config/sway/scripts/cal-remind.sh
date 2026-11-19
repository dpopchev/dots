#!/usr/bin/env bash
# Google Calendar reminders as swaync popups, through gcalcli.
#
# Usage: cal-remind.sh loop            check every minute (sway exec)
#        cal-remind.sh check           ask gcalcli once for due reminders
#        cal-remind.sh notify MESSAGE  pop up each line of MESSAGE not yet shown today
#
# gcalcli remind runs its command with every event starting within the
# window whose reminder is due, on every run; notify keeps the lines it
# already showed in $XDG_STATE_HOME/cal-remind/sent, so each pops up once.
# gcalcli is installed and authorized by dots setup-sway.
set -Eeuo pipefail

readonly MINUTES="${CAL_REMIND_MINUTES:-10}"
readonly SENT="${XDG_STATE_HOME:-$HOME/.local/state}/cal-remind/sent"
readonly OAUTH="${XDG_DATA_HOME:-$HOME/.local/share}/gcalcli/oauth"

check() {
    if ! command -v gcalcli >/dev/null; then
        echo "cal-remind: gcalcli is not on PATH -- run: dots setup-sway" >&2
        return 1
    fi
    gcalcli remind --use-reminders "$MINUTES" "$(readlink -f -- "$0") notify %s"
}

notify() {
    local today line
    today="$(date +%F)"
    mkdir -p "$(dirname -- "$SENT")"
    touch "$SENT"
    # Keys of earlier days can never match again.
    grep -F "$today " "$SENT" >"$SENT.tmp" || true
    mv "$SENT.tmp" "$SENT"
    while IFS= read -r line; do
        [[ -n "${line// /}" ]] || continue
        grep -qxF "$today $line" "$SENT" && continue
        notify-send -a gcalcli -i appointment-soon Calendar "$line"
        printf '%s %s\n' "$today" "$line" >>"$SENT"
    done <<<"$1"
}

loop() {
    if [[ ! -f "$OAUTH" ]]; then
        notify-send -u critical -a gcalcli Calendar "gcalcli is not authorized, no reminders -- run: gcalcli --client-id ID --client-secret SECRET init"
        exit 1
    fi
    while true; do
        check || echo "cal-remind: check failed at $(date +%T)" >&2
        sleep 60
    done
}

case "${1:-}" in
    check) check ;;
    notify) notify "${2:-}" ;;
    loop) loop ;;
    *)
        echo "Usage: $(basename "$0") loop|check|notify MESSAGE" >&2
        exit 2
        ;;
esac
