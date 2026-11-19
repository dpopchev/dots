function __project_session -d "Print the tmux session name for each project given"
    # tmux turns '.' and ':' in session names into '_'; do it up front so -t finds it.
    string replace -a -r '[.:]' _ -- $argv
end
