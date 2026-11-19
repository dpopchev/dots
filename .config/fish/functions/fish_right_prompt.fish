function fish_right_prompt
    # 1. Capture the exit status FIRST before any other command runs
    set -l last_status $status

    # Dim middle-dot divider. Segments carry their own color; the divider is
    # dim gray so it recedes and only marks the boundaries.
    set -l sep (set_color brblack)"·"(set_color normal)

    # Segments are collected left-to-right (tmux -> duration -> git -> status).
    # Only NON-EMPTY segments join in, so the divider never doubles up or dangles
    # when duration/git/tmux are absent.
    set -l segs

    # Transient redraw of a past prompt keeps only duration and exit code.
    set -l final 0
    contains -- --final-rendering $argv; and set final 1

    # --- tmux Marker (leftmost) ---
    # $TMUX is exported in every pane inside a tmux session; lead with it so the
    # session context is the first thing the eye lands on.
    if test $final -eq 0; and set -q TMUX
        set -a segs (set_color --dim magenta)"[tmux]"(set_color normal)
    end

    # --- Command Duration (optional) ---
    # Only surface elapsed time for commands slow enough to notice (>= 2s).
    if set -q CMD_DURATION; and test $CMD_DURATION -ge 2000
        set -a segs (set_color --dim yellow)(__format_duration $CMD_DURATION)(set_color normal)
    end

    # --- Git Branch ---
    # Computed synchronously in functions/__git_prompt.fish -- a snapshot taken as
    # the prompt draws. Empty outside a git work tree.
    set -l git_str
    test $final -eq 0; and set git_str (__git_prompt)
    if test -n "$git_str"
        set -a segs $git_str
    else if test $final -eq 0; and begin; test "$PWD" = "$HOME"; or string match -q -- "$HOME/*" "$PWD"; end
        # Not in a git work tree but under $HOME: show modified dotfiles instead.
        set -l dot_str (__dot_prompt)
        if test -n "$dot_str"
            set -a segs $dot_str
        end
    end

    # --- Exit Code (rightmost) ---
    # Only a failure shows; success is the quiet default.
    if test $last_status -ne 0
        set -a segs (set_color --bold red)"X [$last_status]"(set_color normal)
    end

    # Trailing space keeps the last segment off the terminal's right edge.
    echo -n -s (string join " $sep " $segs) " "
end
