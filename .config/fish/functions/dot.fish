set -g DOT_DIR $HOME/.dotfiles.cfg
set -g DOT_WORK_TREE $HOME

function dot -w git -d "Manages dotfiles"
    # Refuse an add of the whole work tree: '.', -A, --all or the work tree path itself.
    if test "$argv[1]" = add
        set -l tree (path resolve -- $DOT_WORK_TREE)
        for arg in $argv[2..-1]
            if contains -- "$arg" . -A --all
                echo "dot: refusing to add the whole work tree, name the files" >&2
                return 2
            end
            string match -q -- '-*' "$arg"; and continue
            set -l target (path resolve -- "$arg")
            if test "$target" = "$tree"
                echo "dot: refusing to add the whole work tree, name the files" >&2
                return 2
            end
        end
    end

    git --git-dir=$DOT_DIR --work-tree=$DOT_WORK_TREE $argv

end

function dot-init -d "Initialize dotfiles bare repo"
    if test -d $DOT_DIR
        echo "Aborting: $DOT_DIR already exists."
        return 1

    end

    mkdir -p $DOT_DIR
    git init --bare $DOT_DIR

    # The 'Magic' Config:

    # This tells this specific repo to ignore everything UNLESS you 'dot add' it.
    # No .gitignore file required!
    dot config --local status.showUntrackedFiles no

    echo "Initialized bare repo at $DOT_DIR"

    if test (count $argv) -ge 1
        dot remote add origin $argv[1]
        echo "Remote origin set to $argv[1]"
    end
end

function dot-help -d "How to use the dot command"

    echo "Dotfiles Management (Bare Repo Style)"
    echo "-------------------------------------"
    echo "Add a file:      dot add ~/.config/alacritty/alacritty.toml"
    echo "Add everything:  refused (dot add ., -A, --all); name the files"
    echo "Save changes:    dot commit -m 'Update terminal config'"
    echo "Push to cloud:   dot push origin main"

    echo "List tracked:    dot ls-tree -r main --name-only"
    echo "Current status:  dot status"
end
