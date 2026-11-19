#!/usr/bin/env bash
# Turn the Integrated Camera (USB 04f2:b6d9) off and on: toggle flips its authorized file through an elevator; status prints one line of waybar JSON.
set -Eeuo pipefail

usb_root="${CAMERA_USB_ROOT:-/sys/bus/usb/devices}"
elevate="${CAMERA_ELEVATE:-pkexec}"

authorized_file() {
    local dev
    for dev in "$usb_root"/*; do
        [[ -r "$dev/idVendor" && -r "$dev/idProduct" ]] || continue
        if [[ "$(cat "$dev/idVendor")" == "04f2" && "$(cat "$dev/idProduct")" == "b6d9" ]]; then
            echo "$dev/authorized"
            return 0
        fi
    done
    return 1
}

toggle() {
    local file now next
    file="$(authorized_file)" || exit 0
    now="$(cat "$file")"
    if [[ "$now" == "1" ]]; then next=0; else next=1; fi
    # A cancelled password prompt is not an error.
    printf '%s\n' "$next" | "$elevate" tee "$file" >/dev/null 2>&1 || exit 0
    pkill -RTMIN+10 waybar 2>/dev/null || true
}

status() {
    local file
    if ! file="$(authorized_file)"; then
        printf '{"text": "\\uf030", "tooltip": "camera: not found", "class": "missing"}\n'
    elif [[ "$(cat "$file")" == "1" ]]; then
        printf '{"text": "\\uf030", "tooltip": "camera: on (click: turn off)", "class": "on"}\n'
    else
        printf '{"text": "\\uf030", "tooltip": "camera: off (click: turn on)", "class": "off"}\n'
    fi
}

case "${1:-status}" in
    toggle) toggle ;;
    status) status ;;
    *) echo "usage: ${0##*/} toggle|status" >&2; exit 2 ;;
esac
