function pull-gh-meta -d "Sync .github from a project to central meta repo"
    # Parse options: -m or --mirror
    argparse m/mirror -- $argv
    or return 1

    # Ensure exactly one target is provided post-parsing
    if test (count $argv) -ne 1
        echo "Usage: pull-gh-meta [--mirror] <project-name | category/project-name>"
        return 1
    end

    # Define paths (using local scope)
    set -l base_dir ~/projects
    set -l meta_dir ~/projects/github-meta/.github

    set -l src_github "$base_dir/$argv[1]/.github"


    # Lightweight Guard: Verify the target .github directory actually exists
    if not test -d "$src_github"
        echo "Error: Directory not found -> $src_github"
        return 1
    end

    # Ensure the destination folder exists
    mkdir -p "$meta_dir"

    # Set up base rsync arguments
    set -l rsync_opts -av

    # Handle mirror flag logic

    if set -q _flag_mirror
        echo "⚠️  Performing FULL MIRROR sync from $argv[1] ..."
        echo "   (Files unique to the central meta repo will be DELETED)"
        set rsync_opts $rsync_opts --delete
    else
        echo "Syncing from $argv[1] ... (Safe/Additive)"
    end

    # Run rsync
    rsync $rsync_opts "$src_github/" "$meta_dir/"
    echo "Done!"
end
