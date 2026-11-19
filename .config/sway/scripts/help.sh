#!/usr/bin/env bash
# The sway key sheet (Win+?): keyhelp over the config and every config.d file sway includes, in less.
#
# Usage: help.sh [--print|--lint]   (--print writes the sheet to stdout instead of less;
#        --lint lists the undocumented bindings over the same files, then "N undocumented")
# keyhelp-system.txt gives the text of the keys Fedora's config.d binds.
#
# The config.d files are resolved as the include at the end of the config
# resolves them, so a user file that shadows a Fedora one of the same name
# replaces it here too.
set -Eeuo pipefail

readonly CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/sway"
readonly KEYHELP="$HOME/.dpopchev/bin/keyhelp"

# layered-include writes the include lines to a file and prints its path.
includes="$(/usr/libexec/sway/layered-include \
    "/usr/share/sway/config.d/*.conf" "/etc/sway/config.d/*.conf" "$CONFIG_DIR/config.d/*.conf")"
mapfile -t layered < <(sed -n "s/^include '\(.*\)'\$/\1/p" "$includes")

args=(--table "$CONFIG_DIR/keyhelp-system.txt")
case "${1:-}" in
    --print) exec "$KEYHELP" "${args[@]}" "$CONFIG_DIR/config" "${layered[@]}" ;;
    --lint) exec "$KEYHELP" --lint "${args[@]}" "$CONFIG_DIR/config" "${layered[@]}" ;;
esac
"$KEYHELP" "${args[@]}" "$CONFIG_DIR/config" "${layered[@]}" | less
