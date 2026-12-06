function __project_adopt -d "Move the flat repository NAME into its project folder, as NAME/NAME"
    # Its worktrees in NAME.worktrees/ move beside it and git's pointers are repaired.
    set -l name (string trim -r -c / -- $argv[1])
    if test -z "$name"
        echo "project: --adopt needs the name of a repository" >&2
        return 2
    end

    set -l base_dir (path resolve -- (__project_dir))
    set -l repo $base_dir/$name
    set -l leaf (path basename -- $name)
    set -l clone $repo/$leaf
    set -l staging $repo.adopting

    if not test -d $repo/.git
        echo "project: $repo is not a flat repository (no .git directory)" >&2
        return 1
    end
    if test -e $staging
        echo "project: $staging is in the way, left by an earlier run" >&2
        return 1
    end

    # Where each worktree will be once moved: one under NAME.worktrees/ moves, any other stays.
    set -l worktrees
    for pointer in $repo/.git/worktrees/*/gitdir
        read -l line <$pointer
        set -l worktree (path dirname -- $line)
        test -d $worktree; or continue
        set -a worktrees (string replace -- "$repo.worktrees/" "$clone.worktrees/" $worktree)
    end

    command mv -- $repo $staging; or return 1
    if not begin
            command mkdir -- $repo; and command mv -- $staging $clone
        end
        echo "project: the move stopped; the repository is at $staging" >&2
        return 1
    end
    if test -d $repo.worktrees
        command mv -- $repo.worktrees $clone.worktrees; or return 1
    end
    if set -q worktrees[1]
        command git -C $clone worktree repair $worktrees >/dev/null; or return 1
    end

    echo "project: adopted $name -> $clone"
    # A venv embeds its absolute path, so each one is rebuilt.
    for venv in (command find $repo -maxdepth 4 -name .venv -type d -prune 2>/dev/null)
        echo "project: re-sync "(path dirname -- $venv)": uv sync"
    end
end
