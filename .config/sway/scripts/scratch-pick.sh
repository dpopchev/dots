#!/usr/bin/env bash
# Pick a parked scratchpad window by name with rofi and show it; $mod+equal runs it.
#
# Lists only the hidden ones (still in __i3_scratch); a shown one is on the
# current workspace already, and $mod+minus hides it again.
set -Eeuo pipefail

# One row per parked window: con id, then "app  title" for rofi to show.
mapfile -t rows < <(swaymsg -t get_tree | jq -r '
    .. | objects | select(.name? == "__i3_scratch") | .floating_nodes[]
    | "\(.id)\t\(.app_id // .window_properties.class // "?")  \(.name // "")"')

if ((${#rows[@]} == 0)); then
    rofi -e "Scratchpad is empty: Win+Shift+- parks the focused window."
    exit 0
fi

# -format i returns the picked row's index; Esc returns nothing.
pick="$(printf '%s\n' "${rows[@]#*$'\t'}" | rofi -dmenu -i -p scratchpad -format i)" || exit 0
[[ -n "$pick" ]] || exit 0

swaymsg "[con_id=${rows[$pick]%%$'\t'*}] scratchpad show" >/dev/null
