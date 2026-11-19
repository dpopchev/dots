#!/usr/bin/env bash
# Keyboard layout per window, as Windows' "a different input method for each app window"; and a picker.
#
# Usage: kblayout.sh track   follow sway's focus and layout events (sway exec)
#        kblayout.sh menu    pick a layout in rofi (waybar sway/language click)
#
# track remembers the layout each window was left in and brings it back when
# the window is focused again; a new window starts in the first layout
# (English). An empty workspace belongs to no window, so a switch there is
# not remembered. Events go to $XDG_RUNTIME_DIR/kblayout.log, to see why a
# layout came back wrong. sway's input block lists the layouts; Alt+Shift
# cycles them.
set -Eeuo pipefail

readonly LOG="${XDG_RUNTIME_DIR:-/tmp}/kblayout.log"

# Index of the active layout and the names, from the first keyboard.
keyboard() {
    swaymsg -t get_inputs | jq -c '[.[] | select(.type == "keyboard")][0]
        | {active: .xkb_active_layout_index, names: .xkb_layout_names}'
}

switch_to() {
    swaymsg -q input type:keyboard xkb_switch_layout "$1"
}

track() {
    local -A layout_of=()
    local win active
    : >"$LOG"
    active="$(keyboard | jq -r .active)"
    # The window focused before the first focus event, so its layout counts too.
    win="$(swaymsg -t get_tree | jq -r 'first(.. | objects | select(.focused == true)
        | select(.type == "con" or .type == "floating_con")) | .id')"
    # One line per event: "focus <id> <app>", "close <id> <app>", "workspace - -"
    # or "layout <index> -"; the app only names the window in the log.
    swaymsg -t subscribe -m '["window", "workspace", "input"]' |
        jq --unbuffered -r '
            if .container then
                select(.change == "focus" or .change == "close")
                | "\(.change) \(.container.id) \(.container.app_id // .container.window_properties.class // "unknown")"
            elif .current then
                select(.change == "focus") | "workspace - -"
            elif .change == "xkb_layout" then
                "layout \(.input.xkb_active_layout_index) -"
            else empty end' |
        while read -r event value name; do
            case "$event" in
                layout)
                    active="$value"
                    [[ -z "$win" ]] || layout_of[$win]="$value"
                    ;;
                # A window focus follows when the workspace has one.
                workspace) win="" ;;
                focus)
                    win="$value"
                    local want="${layout_of[$value]:-0}"
                    [[ "$want" == "$active" ]] || switch_to "$want"
                    ;;
                close) unset "layout_of[$value]" ;;
            esac
            echo "$(date +%T) $event $value $name -> win=${win:--} active=$active" >>"$LOG"
        done
}

menu() {
    local kb active pick
    kb="$(keyboard)"
    active="$(jq -r .active <<<"$kb")"
    pick="$(jq -r '.names[]' <<<"$kb" |
        rofi -dmenu -i -format i -selected-row "$active" -p layout \
            -mesg "Alt+Shift cycles; each window keeps its own")" || return 0
    switch_to "$pick"
}

case "${1:-}" in
    track) track ;;
    menu) menu ;;
    *)
        echo "usage: $0 track|menu" >&2
        exit 2
        ;;
esac
