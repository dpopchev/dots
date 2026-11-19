#!/usr/bin/env bash
# Fuzzy-pick a tmux session; a query with no match creates that session in the caller's cwd.
set -euo pipefail

# Print the pane session $1 lands on (its active window's active pane): colors kept, trailing blank
# rows dropped, then the last FZF_PREVIEW_LINES lines when fzf sets it, else all of them.
preview() {
    # a row is blank when nothing but color codes and spaces is left; buffer blanks until text follows
    tmux capture-pane -ep -t "=$1:" |
        awk '{ s = $0; gsub(/\033\[[0-9;]*m/, "", s)
               if (s ~ /[^[:space:]]/) { for (i = 0; i < nb; i++) print ""; nb = 0; print } else nb++ }' |
        tail -n "${FZF_PREVIEW_LINES:-+1}"
}

if [[ ${1-} == --preview ]]; then
    preview "$2"
    exit 0
fi

# Print the current session ($1, default this client's) first, then the others most recently attached first.
list_sessions() {
    local current=${1-}
    [[ -n $current ]] || current=$(tmux display-message -p '#S' 2>/dev/null || true)
    tmux list-sessions -F '#{session_last_attached} #{session_name}' 2>/dev/null |
        sort -rn | cut -d' ' -f2- |
        awk -v cur="$current" '$0 == cur { held = $0; next } { rest[++n] = $0 } END { if (held != "") print held; for (i = 1; i <= n; i++) print rest[i] }'
}

if [[ ${1-} == --list ]]; then
    list_sessions "${2-}"
    exit 0
fi

self=$(readlink -f "$0")
# the current session first, then most recently visited; the cursor starts on row 2, the previous session
sessions="$self --list"
save=~/.tmux/plugins/tmux-resurrect/scripts/save.sh

out=$(bash -c "$sessions" | SHELL=/bin/bash fzf --reverse --print-query --tiebreak=index --cycle \
        --prompt 'session> ' \
        --footer $'enter:  switch (or create)\nctrl-o: create exactly as typed\nctrl-x: kill (asks first)\nctrl-s: save all sessions now' \
        --preview "$self --preview {}" \
        --preview-window 'right,65%' \
        --bind 'load:pos(2)' \
        --bind 'ctrl-o:print-query' \
        --bind "ctrl-s:execute-silent($save)" \
        --bind "ctrl-x:execute(read -rn1 -p \"kill session {}? [y/N] \" a; [[ \$a == [yY] ]] && tmux kill-session -t {})+reload($sessions)") \
    && rc=0 || rc=$?

query=$(sed -n 1p <<<"$out")
match=$(sed -n 2p <<<"$out")
case $rc in
    0) name=${match:-$query} ;;  # accepted a match, or ctrl-o forced the query
    1) name=$query ;;            # no match: the query is the new name
    *) exit 0 ;;                 # Esc / Ctrl-C
esac
[[ -n $name ]] || exit 0

name=${name//[.:]/_}  # tmux rewrites . and : in session names; keep lookup and create in step
if [[ ${1-} == --pick ]]; then  # print the resolved name, switch nothing
    printf '%s\n' "$name"
    exit 0
fi
tmux has-session -t "=$name" 2>/dev/null || tmux new-session -d -s "$name" -c "$PWD"
tmux switch-client -t "=$name"
