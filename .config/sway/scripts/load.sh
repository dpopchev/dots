#!/usr/bin/env bash
# Print one line of waybar JSON: the 1, 5 and 15 minute load, each number colored on its own once it reaches the CPU count.
set -Eeuo pipefail

load_file="${LOAD_FILE:-/proc/loadavg}"
cpus="${LOAD_NPROC:-$(nproc)}"

read -r l1 l5 l15 _ <"$load_file"

# The glyph is the JSON escape of U+F21E, built so no escape is typed whole.
bs='\'
glyph="${bs}uf21e"

over() {
    awk -v a="$1" -v b="$cpus" 'BEGIN { exit !(a + 0 >= b + 0) }'
}

cell() {
    local value="$1" style="$2"
    if over "$value"; then
        printf "<span %s>%s</span>" "$style" "$value"
    else
        printf '%s' "$value"
    fi
}

fmt() {
    awk -v v="$1" 'BEGIN { printf "%.2f", v }'
}

n1="$(fmt "$l1")"
n5="$(fmt "$l5")"
n15="$(fmt "$l15")"

class=ok
over "$n1" && class=load1
over "$n5" && class=load5
over "$n15" && class=load15

text="$glyph $(cell "$n1" "foreground='#ffd866'") $(cell "$n5" "foreground='#fc9867'") $(cell "$n15" "foreground='#2d2a2e' background='#ff6188'")"
tip="load average over 1 min: $n1, 5 min: $n5, 15 min: $n15; CPUs: $cpus"

printf '{"text": "%s", "tooltip": "%s", "class": "%s"}\n' "$text" "$tip" "$class"
