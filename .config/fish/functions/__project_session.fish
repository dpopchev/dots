function __project_session -d "Print the tmux session name for each project given"
    # The clone of a project folder (NAME/NAME) takes the project's name.
    # tmux turns '.' and ':' in session names into '_'; do it up front so -t finds it.
    string replace -r '(^|/)([^/]+)/\2$' '$1$2' -- $argv | string replace -a -r '[.:]' _
end
