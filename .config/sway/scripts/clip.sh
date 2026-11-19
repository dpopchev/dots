#!/usr/bin/env bash
# Clipboard history, as Windows 11's Win+V: pick an earlier copy to put back on the clipboard.
#
# cliphist keeps the history: sway runs `wl-paste --watch cliphist store`,
# which keeps text and images but not what a password manager marks
# sensitive. Enter copies the pick back, Shift+Delete forgets it,
# Ctrl+Shift+Delete forgets everything (asks first). $mod+Shift+v runs it.
set -Eeuo pipefail

while true; do
    history="$(cliphist list)"
    if [[ -z "$history" ]]; then
        rofi -e "The clipboard history is empty."
        exit 0
    fi
    rc=0
    pick="$(rofi -dmenu -i -p clipboard -display-columns 2 \
        -mesg "Enter copy | Shift+Delete forget | Ctrl+Shift+Delete forget all" \
        -kb-delete-entry "" -kb-custom-1 "Shift+Delete" -kb-custom-2 "Control+Shift+Delete" \
        <<<"$history")" || rc=$?
    case "$rc" in
        0)
            cliphist decode <<<"$pick" | wl-copy
            exit 0
            ;;
        # Forget the pick, then show the list again.
        10) cliphist delete <<<"$pick" ;;
        11)
            if [[ "$(printf '%s\n' No Yes | rofi -dmenu -i -p "forget the whole history?")" == Yes ]]; then
                cliphist wipe
            fi
            exit 0
            ;;
        *) exit 0 ;;
    esac
done
