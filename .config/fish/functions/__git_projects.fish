function __git_projects -d "List git project names (paths relative to the projects root)"
    argparse b/branch -- $argv
    or return 2

    set -l base_dir (__project_dir)

    test -d $base_dir; or return 1

    # Find .git directories (repos) and .git files (worktrees, submodules), prune
    # them (so find doesn't descend into .git), strip the base path, and strip
    # the /.git suffix to get the project name.
    set -l repos (command find $base_dir -maxdepth 5 -name ".git" \( -type d -o -type f \) -prune 2>/dev/null | \
        string replace -- "$base_dir/" "" | \
        string replace -r '/\.git$' '')

    for repo in $repos
        set -l gitdir "$base_dir/$repo/.git"
        set -l worktree_of
        if test -f $gitdir
            # .git is a file "gitdir: <path>"; a worktree's path ends in /worktrees/<name>.
            read -l line <$gitdir
            set gitdir (string replace -r '^gitdir: ' '' -- $line)
            string match -q -- '/*' $gitdir; or set gitdir (path resolve -- "$base_dir/$repo/$gitdir")
            set worktree_of (string replace -r -f -- '^(.*)/worktrees/[^/]+$' '$1' $gitdir | \
                string replace -r -- '/\.git$' '' | string replace -- "$base_dir/" "")
        end
        # A stale worktree (its main repo pruned it) points at a gone gitdir; git rejects it too.
        test -r "$gitdir/HEAD"; or continue

        # Skip a repo nested inside another listed repo; a worktree is always kept.
        if test -z "$worktree_of"
            set -l parts (string split / -- $repo)
            set -l nested 0
            for i in (seq 1 (math (count $parts) - 1))
                if contains -- (string join / -- $parts[1..$i]) $repos
                    set nested 1
                    break
                end
            end
            test $nested -eq 1; and continue
        end

        if set -q _flag_branch
            # Read HEAD directly: one file read per repo instead of one git call.
            read -l head <"$gitdir/HEAD"
            set -l branch (string replace -r '^ref: refs/heads/' '' -- $head)
            test "$branch" = "$head"; and set branch (string sub -l 7 -- $head)
            test -n "$worktree_of"; and set branch "$branch (worktree of $worktree_of)"
            printf '%s\t%s\n' $repo $branch
        else
            echo $repo
        end
    end
end
