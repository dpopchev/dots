#!/usr/bin/env bash
# Re-balance a window around a pane: it becomes the main pane at @pane-main-w / @pane-main-h,
# and every split of the side area gets equal parts, its nesting kept.
# Usage: pane-equalize.sh [PANE]   (default: the current pane); bound to M-w = in ~/.tmux.conf.
# The side is laid out by editing the JSON #{window_layout} and handing it back to select-layout;
# select-layout -E is not used, since tmux 3.8 overflows the window with it on mixed splits.
set -Eeuo pipefail

pane="${1:-$(tmux display -p '#{pane_id}')}"
q() { tmux display -p -t "$pane" "$1"; }

[[ "$(q '#{window_panes}')" -gt 1 ]] || exit 0

dir="$(q '#{@pane-main-dir}')"
case "$dir" in
top) axis=v layout=main-horizontal size_opt=main-pane-height main="$(q '#{E:@pane-main-h}')" ;;
*) axis=h layout=main-vertical size_opt=main-pane-width main="$(q '#{E:@pane-main-w}')" ;;
esac

# The main pane id when the layout is [pane, side...] along the axis, else nothing.
main_of() {
    q '#{window_layout}' | jq -r --arg axis "$axis" \
        '.L | if .t == $axis and (.c | length) >= 2 and .c[0].t == "p" then .c[0].I else empty end'
}

main_id="$(main_of)"
if [[ -z "$main_id" ]]; then
    # Not shaped by M-w s / v: lay the window out from scratch, this pane as the main one.
    first="$(tmux list-panes -t "$pane" -F '#{pane_id}' | head -n 1)"
    [[ "$first" == "$pane" ]] || tmux swap-pane -d -s "$pane" -t "$first"
    tmux set -w -t "$pane" "$size_opt" "$main"
    tmux select-layout -t "$pane" "$layout"
    tmux select-pane -t "$pane"
    exit 0
fi

if [[ "$main_id" != "$pane" ]]; then
    tmux swap-pane -d -s "$pane" -t "$main_id"
fi

layout_json="$(q '#{window_layout}' | jq -c --argjson main "$main" '
    # n sizes that fill total with n - 1 one-cell separators, the first ones a cell bigger.
    def split($total; $n):
        (($total - ($n - 1)) / $n | floor) as $b
        | (($total - ($n - 1)) - $b * $n) as $r
        | [range($n) | $b + (if . < $r then 1 else 0 end)];
    # Place a cell at x, y, w, h; its children get $sizes along its axis, equal parts when null.
    def place($x; $y; $w; $h; $sizes):
        .x = $x | .y = $y | .w = $w | .h = $h
        | if .t == "p" then .
          else
            . as $cell
            | ($cell.c | length) as $n
            | ($sizes // split(if $cell.t == "h" then $w else $h end; $n)) as $s
            | reduce range($n) as $i ({c: [], off: (if $cell.t == "h" then $x else $y end)};
                .off as $o
                | .c += [$cell.c[$i] | if $cell.t == "h" then place($o; $y; $s[$i]; $h; null)
                                       else place($x; $o; $w; $s[$i]; null) end]
                | .off += $s[$i] + 1)
            | $cell + {c: .c}
          end;
    .L |= (
        (if .t == "h" then .w else .h end) as $total
        | (.c | length) as $n
        | place(.x; .y; .w; .h; [$main] + split($total - $main - 1; $n - 1))
    )')"

tmux select-layout -t "$pane" "$layout_json"
tmux select-pane -t "$pane"
