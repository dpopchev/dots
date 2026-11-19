function __project_history -d "Record a project open, or order project rows by last use"
    # Usage: __project_history add NAME
    #        __project_history sort ROW...   (ROW is "name" or "name\t...")
    # The file holds "epoch\tname" lines, newest first, one per project.
    set -l data_home ~/.local/share
    set -q XDG_DATA_HOME; and test -n "$XDG_DATA_HOME"; and set data_home $XDG_DATA_HOME
    set -l file $data_home/project/history

    set -l stamps
    test -r $file; and set stamps (string match -r -- '^\d+\t.+$' <$file)

    switch $argv[1]
        case add
            set -l name $argv[2]
            set -l others (string match -v -r -- '^\d+\t'(string escape --style=regex -- $name)'$' $stamps)
            mkdir -p (path dirname $file)
            printf '%s\n' (date +%s)\t$name $others[1..199] >$file
        case sort
            # tmux knows sessions reached without `project` (prefix s, choose-tree).
            if type -q tmux
                set -a stamps (tmux list-sessions -F '#{session_last_attached}'\t'#{session_name}' 2>/dev/null | string match -r -- '^\d+\t.+$')
            end
            # Newest first, so the first index found for a key is its latest use.
            set stamps (printf '%s\n' $stamps | sort -s -t \t -k1,1nr)
            set -l times (string split -f1 \t -- $stamps)
            set -l keys (string split -f2 \t -- $stamps)
            set -l rows $argv[2..]
            set -l names (string split -f1 \t -- $rows)
            set -l sessions (__project_session $names)
            for i in (seq (count $rows))
                set -l hits (contains -i -- $names[$i] $keys) (contains -i -- $sessions[$i] $keys)
                set -l last 0
                test -n "$hits"; and set last $times[(math min (string join , -- $hits))]
                printf '%s\t%s\n' $last $rows[$i]
            end | sort -s -t \t -k1,1nr | string replace -r '^\d+\t' ''
        case '*'
            echo "__project_history: expected add or sort" >&2
            return 2
    end
end
