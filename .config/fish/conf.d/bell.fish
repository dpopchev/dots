# Ring the terminal bell when a long command finishes, so a pane can be left alone.
# Interactive programs are skipped: they end because the user quit them.
status is-interactive; or return

set -g long_command_bell_ms 10000
set -g long_command_bell_skip nvim vim e less man ssh tmux claude lazygit fzf htop top watch watch-board project

function __long_command_bell --on-event fish_postexec
    set -l line (string trim -- "$argv[1]")
    test -n "$line"; or return
    set -l first (string split -f1 ' ' -- $line)
    contains -- $first $long_command_bell_skip; and return
    test "$CMD_DURATION" -ge $long_command_bell_ms 2>/dev/null; or return
    printf '\a'
end
