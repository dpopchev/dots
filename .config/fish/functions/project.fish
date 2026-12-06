function project --description "Open a git project in its own tmux session"
    argparse h/help n/no-tmux a/adopt -- $argv
    or return 2

    if set -q _flag_help
        echo "Usage: project [-h] [-n] [QUERY]"
        echo "       project --adopt NAME"
        echo
        echo "Open a git project under \$PROJECT_DIR (default ~/projects) in a tmux"
        echo "session named after it: switch to it if it exists, else create it."
        echo "Inside that session already, split the window side by side in its directory."
        echo
        echo "  project            pick from all projects with fzf"
        echo "  project NAME       open NAME if it is a project path or the only substring match"
        echo "  project QUERY      otherwise open fzf prefiltered with QUERY (Esc to cancel)"
        echo
        echo "In fzf, Enter on a query that matches nothing creates that folder under"
        echo "\$PROJECT_DIR and opens it; ctrl-o does so for the query exactly as typed."
        echo
        echo "A project is a folder holding its clones, each under its repository name,"
        echo "with their worktrees and notes beside them. A folder that is no repository"
        echo "opens in its clone of the same name: project NAME opens NAME/NAME."
        echo
        echo "Options:"
        echo "  -n, --no-tmux      cd in the current shell instead"
        echo "  -a, --adopt        move the flat repository NAME into its project folder,"
        echo "                     as NAME/NAME, its NAME.worktrees/ beside it"
        echo "  -h, --help         show this help"
        return 0
    end

    if set -q _flag_adopt
        __project_adopt $argv[1]
        return
    end

    set -l base_dir (__project_dir)
    set -l query $argv[1]
    set -l target

    # An exact relative path wins.
    if test -n "$query"; and test -d "$base_dir/$query"
        set target $query
    end

    if test -z "$target"
        set -l projects (__git_projects --branch)
        set -l names (string split -f1 \t -- $projects)

        # A unique case-insensitive substring match opens without a picker.
        set -l matches
        if test -n "$query"
            set matches (string match -i -- "*$query*" $names)
            test (count $matches) -eq 1; and set target $matches[1]
        end

        if test -z "$target"; and not type -q fzf
            if test -z "$query"
                cd $base_dir
                return
            end
            if test (count $matches) -eq 0
                echo "project: no project matches '$query'" >&2
            else
                echo "project: '$query' matches several projects:" >&2
                printf '  %s\n' $matches >&2
            end
            return 1
        end

        if test -z "$target"
            # Ambiguous or no match: fzf over every project, prefiltered by the query,
            # most recently used first. Rows are "<padded name>\t<branch>"; only the
            # name is searched, and equal scores keep the recency order.
            set -l width (math max (string length -- $names | string join ,))
            set -l rows
            for p in (__project_history sort $projects)
                set -l fields (string split \t -- $p)
                set -l branch (string replace -r -- '( \(worktree of [^)]*\))$' (set_color yellow)'$1' $fields[2])
                set -a rows (string pad -r -w $width -- $fields[1])\t(set_color brblack)$branch(set_color normal)
            end
            set -l preview "git -C '$base_dir'/{1} -c color.status=always status -sb; echo; git -C '$base_dir'/{1} log --oneline --color=always -15"
            # --print-query: line 1 is the query, line 2 the accepted row (absent on ctrl-o).
            set -l out (printf '%s\n' $rows | fzf --ansi --delimiter=\t --nth=1 --prompt="project> " --height=60% --reverse --tiebreak=index --select-1 --query="$query" --preview=$preview --preview-window=right,55% \
                --print-query --bind=ctrl-o:print-query --footer="enter:  open (or create)"\n"ctrl-o: create exactly as typed")
            switch $status
                case 0
                    if set -q out[2]
                        set target (string split -f1 \t -- $out[2] | string trim -r)
                    else
                        set target $out[1]
                    end
                case 1
                    set target $out[1] # no match: the query is the new project
                case '*'
                    return # Esc / Ctrl-C
            end
            set target (string trim -c / -- $target)
            test -n "$target"; or return
        end
    end

    # A project folder that is no repository opens in its clone of the same name.
    set -l clone $target/(path basename -- $target)
    if not test -e "$base_dir/$target/.git"; and test -e "$base_dir/$clone/.git"
        set target $clone
    end

    set -l dir "$base_dir/$target"
    if not test -d $dir
        mkdir -p $dir; or return
        echo "project: created $dir"
    end
    __project_history add $target
    if set -q _flag_no_tmux; or not type -q tmux
        cd $dir
        return
    end

    set -l session (__project_session $target)
    # Already in the project's session: switch-client would be a no-op, so split instead.
    if set -q TMUX; and test (tmux display-message -p '#S') = "$session"
        tmux split-window -h -c $dir
        return
    end
    if not tmux has-session -t "=$session" 2>/dev/null
        tmux new-session -d -s $session -c $dir
        or return
    end
    if set -q TMUX
        tmux switch-client -t "=$session"
    else
        tmux attach-session -t "=$session"
    end
end
