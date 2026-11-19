#!/usr/bin/env bash
# Print one line of waybar JSON: empty while RAM copes, else the swap use and the largest process, yellow or red by swap use and memory pressure.
set -Eeuo pipefail

meminfo="${SWAP_MEMINFO:-/proc/meminfo}"
psi="${SWAP_PSI:-/proc/pressure/memory}"
top_cmd="${SWAP_TOP:-ps -eo comm=,rss= --sort=-rss}"

# The glyph is the JSON escape of U+F0EC, built so no escape is typed whole.
bs='\'
glyph="${bs}uf0ec"

read -r total free < <(awk '/^SwapTotal:/ { t = $2 } /^SwapFree:/ { f = $2 } END { print t + 0, f + 0 }' "$meminfo")
read -r some full < <(awk '{ for (i = 2; i <= NF; i++) if ($i ~ /^avg10=/) v[$1] = substr($i, 7) } END { print v["some"] + 0, v["full"] + 0 }' "$psi")
read -r top_name top_kib < <($top_cmd | head -n 1)
# A comm may hold any byte but a quote or a backslash breaks the JSON line.
top_name="$(printf '%s' "$top_name" | tr -d '"\\')"

used_pct="$(awk -v t="$total" -v f="$free" 'BEGIN { printf "%d", (t > 0 ? (t - f) * 100 / t : 0) }')"

at_least() {
    awk -v a="$1" -v b="$2" 'BEGIN { exit !(a + 0 >= b + 0) }'
}

class=ok
if at_least "$used_pct" 50 || at_least "$full" 5; then
    class=critical
elif at_least "$used_pct" 10 || at_least "$some" 10; then
    class=warning
fi

text=""
[[ "$class" == ok ]] || text="$glyph swap ${used_pct}% $top_name"

gib() {
    awk -v k="$1" 'BEGIN { printf "%.1f", k / 1048576 }'
}

tip="swap $(gib $((total - free))) / $(gib "$total") GiB, pressure avg10 some $some full $full; largest: $top_name $(gib "$top_kib") GiB; click: memory breakdown"

printf '{"text": "%s", "tooltip": "%s", "class": "%s"}\n' "$text" "$tip" "$class"
