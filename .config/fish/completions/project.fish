complete -c project -f -a "(__git_projects --branch)"
complete -c project -s h -l help -d "Show help"
complete -c project -s n -l no-tmux -d "cd instead of opening a tmux session"
complete -c project -s a -l adopt -d "Move a flat repository into its project folder"
