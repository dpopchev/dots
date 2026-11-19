function cheat -d "Key and command sheets: cheat tmux|fish|git|dot|setup, and sway where it is installed"
    # Every sheet is generated when asked, from the configs and the live shell, so none can drift.
    set -l topics tmux fish git dot setup
    # test -x on the fixed path, not `type -q`: a PATH miss is slow on WSL (conf.d/xdpkg.fish).
    set -l has_sway 0
    test -x /usr/bin/sway; and set has_sway 1
    test $has_sway -eq 1; and set -p topics sway
    if test (count $argv) -eq 0; or contains -- $argv[1] -h --help
        echo "usage: cheat <topic>"
        echo ""
        test $has_sway -eq 1; and echo "  sway   the sway keys (Win+?), from the sway config and config.d"
        echo "  tmux   the tmux keys (M-?), from .tmux.conf"
        echo "  fish   abbreviations, functions and plugin keys of this shell"
        echo "  git    the git commit aliases (git cmh)"
        echo "  dot    the dotfiles repository (dot-help)"
        echo "  setup  the setup command dots and its modules"
        return 0
    end
    if not contains -- $argv[1] $topics
        echo "cheat: unknown topic '$argv[1]'; one of: $topics" >&2
        return 2
    end

    switch $argv[1]
        case sway
            ~/.config/sway/scripts/help.sh --print
        case tmux
            ~/.dpopchev/bin/keyhelp ~/.tmux.conf
        case fish
            __cheat_fish
        case git
            command git cmh
        case dot
            # dot-help is defined in dot.fish, loaded with dot
            functions -q dot
            dot-help
        case setup
            ~/.dpopchev/bin/dots -h
    end
end

function __cheat_fish -d "The fish sheet: abbreviations, tracked functions and plugin keys"
    echo ABBREVIATIONS
    echo ""
    # abbr --show prints: abbr -a [options] -- NAME 'EXPANSION'
    for line in (abbr --show)
        set -l parts (string match -r -- '-- (\S+) (.*)$' $line)
        set -q parts[3]; or continue
        printf "  %-12s %s\n" $parts[2] (string replace -r -- '^([\'"])(.*)\1$' '$2' $parts[3])
    end

    echo ""
    echo FUNCTIONS
    echo ""
    # the functions this repository tracks, helpers (__name) left out
    set -l tracked (command git --git-dir=$HOME/.dotfiles.cfg --work-tree=$HOME ls-files -- $HOME/.config/fish/functions 2>/dev/null)
    for path in $tracked
        set -l name (string replace -r '.*/(.*)\.fish$' '$1' -- $path)
        string match -q -- '__*' $name; and continue
        functions -q -- $name; or continue
        set -l details (functions -Dv -- $name)
        printf "  %-16s %s\n" $name $details[5]
    end

    echo ""
    echo "PLUGIN KEYS"
    echo ""
    # the bindings fzf.fish and autopair.fish set in the default mode
    for line in (bind | string match -r -- '^bind [^-].* \'?_(?:fzf|autopair)_.*')
        set -l parts (string match -r -- '^bind (\S+) \'?(\S+)' $line)
        printf "  %-16s %s\n" $parts[2] (string replace -r '^_' '' -- $parts[3])
    end
end
