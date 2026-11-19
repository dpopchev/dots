#!/usr/bin/env bash
# Monitors, as Windows' Win+P: arrange them in wdisplays, save the arrangement as a kanshi profile, re-apply it.
#
# Usage: displays.sh [menu|save|apply]   (default menu; $mod+p runs it)
#
# kanshi applies the profile whose outputs are exactly the screens connected,
# each time a screen comes or goes. save writes that profile for the screens
# connected now, as sway has them (after arranging them in wdisplays): one
# file per set of screens in ~/.config/kanshi/profiles, replacing an earlier
# save of the same set. The built-in panel is matched by name (eDP-1), other
# screens by make, model and serial, so a monitor is known on any port.
set -Eeuo pipefail

readonly PROFILES="${XDG_CONFIG_HOME:-$HOME/.config}/kanshi/profiles"

# The profile name on the first line, then the kanshi profile for sway's outputs now.
profile() {
    swaymsg -t get_outputs | jq -r '
        def crit: if (.name | test("^(eDP|LVDS)")) then .name else "\(.make) \(.model) \(.serial)" end;
        def ident: crit | ascii_downcase | gsub("[^a-z0-9]+"; "-") | ltrimstr("-") | rtrimstr("-");
        # mHz as an exact decimal (60020 -> @60.020Hz): a float could miss the
        # mode. A screen with no rate (a virtual one) gets none.
        def hz: if . > 0 then "@\(. / 1000 | floor).\(. % 1000 | tostring | "00\(.)" | .[-3:])Hz" else "" end;
        sort_by(.name) as $outs
        | ($outs | map(ident) | join("_")) as $name
        | $name,
          "# Written by displays.sh save; kanshi applies it when exactly these screens are connected.",
          "profile \($name) {",
          ($outs[] | if .active then
              "    output \"\(crit)\" enable mode \(.current_mode.width)x\(.current_mode.height)\(.current_mode.refresh | hz) position \(.rect.x),\(.rect.y) scale \(.scale) transform \(.transform)"
            else
              "    output \"\(crit)\" disable"
            end),
          "}"'
}

# kanshi re-reads the profiles and applies the one for the screens connected.
reload_kanshi() {
    kanshictl reload >/dev/null 2>&1 || {
        rofi -e "kanshi is not running (sway starts it at login): saved profiles are not applied."
        return 1
    }
}

save() {
    local out name
    out="$(profile)"
    name="$(head -1 <<<"$out")"
    mkdir -p "$PROFILES"
    tail -n +2 <<<"$out" >"$PROFILES/$name"
    reload_kanshi || return 0
    notify-send -a Displays "Displays saved" "$name: kanshi applies it whenever these screens are connected."
}

apply() {
    reload_kanshi || return 0
    notify-send -a Displays "Displays" "Re-applied the saved arrangement for these screens."
}

# wdisplays is started detached with its output discarded, so a missing one is said here.
arrange() {
    if ! command -v wdisplays >/dev/null 2>&1; then
        rofi -e "wdisplays is not installed, so there is nothing to arrange with. Install it: dots setup-sway (or sudo dnf install wdisplays)"
        return 0
    fi
    setsid -f wdisplays >/dev/null 2>&1
}

menu() {
    local name mesg choice
    name="$(profile | head -1)"
    if [[ -f "$PROFILES/$name" ]]; then
        mesg="screens: $name (saved)"
    else
        mesg="screens: $name (not saved yet)"
    fi
    choice="$(printf '%s\n' "Arrange (wdisplays)" "Save this arrangement" "Re-apply the saved one" |
        rofi -dmenu -i -p displays -mesg "$mesg")" || return 0
    case "$choice" in
        Arrange*) arrange ;;
        Save*) save ;;
        Re-apply*) apply ;;
    esac
}

case "${1:-menu}" in
    menu) menu ;;
    save) save ;;
    apply) apply ;;
    *)
        echo "usage: $0 [menu|save|apply]" >&2
        exit 2
        ;;
esac
