# cheat <topic>: the sheets of functions/cheat.fish.
complete -c cheat -f
test -x /usr/bin/sway; and complete -c cheat -n __fish_use_subcommand -a sway -d "sway keys (Win+?)"
complete -c cheat -n __fish_use_subcommand -a tmux -d "tmux keys (M-?)"
complete -c cheat -n __fish_use_subcommand -a fish -d "abbreviations, functions, plugin keys"
complete -c cheat -n __fish_use_subcommand -a git -d "git commit aliases"
complete -c cheat -n __fish_use_subcommand -a dot -d "the dotfiles repository"
complete -c cheat -n __fish_use_subcommand -a setup -d "the setup command dots"
