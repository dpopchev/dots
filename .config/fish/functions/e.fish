function e --description "Open files (PATH, PATH:LINE, PATH:LINE:COL) in this tmux session's nvim, else start one"
    # The session's nvim listens on this socket (~/.config/nvim/init.lua):
    # <tmux server pid>-<session id without its $>, which a rename keeps.
    set -l session (tmux display-message -p '#{pid}-#{session_id}' 2>/dev/null | string replace '$' '')
    set -l sock /tmp/nvim-$USER-$session.sock

    if not set -q TMUX; or test -z "$session"; or test (count $argv) -eq 0
        nvim $argv
        return
    end

    # PATH:LINE[:COL] where PATH is a file and the whole argument is not one;
    # the last such argument gives the cursor, its file is opened last.
    set -l files
    set -l spec
    set -l line
    set -l col 1
    for arg in $argv
        set -l m (string match -r '^(.+):(\d+)(?::(\d+))?$' -- $arg)
        if not test -e "$arg"; and test (count $m) -ge 3; and test -f "$m[2]"
            set -a spec "$m[2]"
            set line $m[3]
            test (count $m) -ge 4; and set col $m[4]
        else
            set -a files $arg
        end
    end
    set -l target $files $spec

    # --headless everywhere: a remote client with a UI writes terminal queries
    # into its output. A socket left by a killed nvim answers nothing: drop it
    # so the nvim started below can claim it.
    if test -S $sock; and not nvim --headless --server $sock --remote-expr 1 >/dev/null 2>&1
        rm -f $sock
    end
    if not test -S $sock
        if set -q spec[1]
            nvim "+call cursor($line, $col)" $target
        else
            nvim $argv
        end
        return
    end

    # Absolute paths: the server resolves relative ones against its own cwd.
    nvim --headless --server $sock --remote (path resolve $target)
    or return
    if set -q spec[1]
        nvim --headless --server $sock --remote-expr "cursor($line, $col)" >/dev/null 2>&1
    end

    # Focus the pane that runs that nvim.
    set -l pane (nvim --headless --server $sock --remote-expr '$TMUX_PANE' 2>&1)
    if string match -qr '^%\d+$' -- "$pane"
        tmux select-window -t $pane
        and tmux select-pane -t $pane
    end
end
