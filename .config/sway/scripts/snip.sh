#!/usr/bin/env bash
# Snip, as Windows 11's Win+Shift+S: pick a region, copy it, keep a file, offer to annotate it.
#
# Usage: snip.sh [anything|area|window|output|active|screen]   (default anything)
#
# anything lets slurp take a dragged area, a clicked window or a clicked
# output; Esc cancels. The picture goes to the clipboard and to
# ~/Pictures/Screenshots; clicking the notification opens it in swappy, whose
# save writes back to the same file. $mod+Shift+s runs it.
set -Eeuo pipefail

readonly TARGET="${1:-anything}"
readonly DIR="${XDG_SCREENSHOTS_DIR:-$(xdg-user-dir PICTURES)/Screenshots}"

mkdir -p "$DIR"
file="$DIR/Screenshot_$(date +%F_%H-%M-%S).png"

# grimshot fails when the selection is cancelled; nothing was taken then.
grimshot savecopy "$TARGET" "$file" >/dev/null 2>&1 || exit 0
[[ -s "$file" ]] || exit 0

# notify-send -A waits for a click; the cap keeps it from waiting forever on a
# notification left in the panel. "default" is a click on the notification.
action="$(timeout 600 notify-send -a Snip -i "$file" -A default=Annotate -A annotate=Annotate \
    "Snip copied" "$(basename "$file"); click to annotate")" || exit 0
case "$action" in
    default | annotate) exec swappy -f "$file" -o "$file" ;;
esac
