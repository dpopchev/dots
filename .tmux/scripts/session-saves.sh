#!/usr/bin/env bash
# Show the tmux-resurrect saves: the last one's age, the panes it restores, and older saves.

# resurrect's helpers resolve the save dir the same way save.sh does (@resurrect-dir or default);
# stderr is dropped because they call `hostname`, which may be missing, only to expand $HOSTNAME
source ~/.tmux/plugins/tmux-resurrect/scripts/helpers.sh 2>/dev/null
set -euo pipefail

readonly MAX_OLDER=10

dir=$(resurrect_dir)
last=$(last_resurrect_file)

if ! command -v hostname >/dev/null; then
    printf '\033[1;33m[WARN] hostname not found: every resurrect save prints\n'
    printf '       "hostname: command not found"; fix: ~/.dpopchev/bin/dots setup-tmux\033[0m\n\n'
fi

printf '\033[1;32mSaves in %s\033[0m\n' "$dir"
if [[ ! -e $last ]]; then
    echo 'No save yet: M-E then S saves now; autosave runs every'
    echo "$(tmux show -gqv @continuum-save-interval) min while a client is attached."
    exit 0
fi

age=$(( $(date +%s) - $(stat -Lc %Y "$last") ))
printf 'last: %s (%dm %ds ago), autosave every %s min\n\n' \
    "$(readlink "$last")" $((age / 60)) $((age % 60)) "$(tmux show -gqv @continuum-save-interval)"

printf '\033[1;32mRestores these panes\033[0m\n'
# pane line: pane, session, window, window_active, :flags, pane, title, :dir, pane_active, cmd, :full_cmd
awk -F'\t' '$1 == "pane" {
    sub(/^:/, "", $8); sub(/^:/, "", $11)
    printf "  %-24s %-50s %s\n", $2 ":" $3 "." $6, $8, ($11 == "" ? $10 : $11)
}' "$last"

printf '\n\033[1;32mOlder saves (newest first)\033[0m\n'
ls -t "$dir"/tmux_resurrect_*.txt | tail -n +2 | head -n "$MAX_OLDER" | xargs -r -n1 basename | sed 's/^/  /'
