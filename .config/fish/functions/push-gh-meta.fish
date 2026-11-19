function push-gh-meta --description "Push templates from github-meta to a project's .github directory"
    # Parse options: -m or --mirror
    argparse m/mirror -- $argv

    or return 1

    # Guard: Ensure exactly one target project is provided post-parsing
    if test (count $argv) -ne 1
        echo "Usage: push-gh-meta [--mirror] <project-name | category/project-name>"

        return 1
    end


    set -l base_dir ~/projects
    set -l meta_dir ~/projects/github-meta/.github
    set -l project_name $argv[1]
    set -l project_path "$base_dir/$project_name"

    # Guard: Make sure your central metadata source actually exists
    if not test -d "$meta_dir"
        echo "Error: Central metadata folder not found -> $meta_dir"
        return 1
    end

    # Lightweight Guard: Verify the targeted project folder actually exists

    if not test -d "$project_path"
        echo "Error: Project directory not found -> $project_path"
        return 1
    end

    # Set destination target and ensure it exists
    set -l dest_github "$project_path/.github"
    mkdir -p "$dest_github"

    # Set up base rsync options
    set -l rsync_opts -av


    # Handle the mirror logic dynamically
    if set -q _flag_mirror
        echo "⚠️  Performing FULL MIRROR push to $project_name ..."
        echo "   (Files unique to the target project's .github/ folder will be DELETED)"
        set rsync_opts $rsync_opts --delete
    else

        echo "Pushing from global meta to $project_name ... (Safe/Additive)"

    end

    # Sync: Copy everything FROM global meta TO the specific project
    rsync $rsync_opts "$meta_dir/" "$dest_github/"
    echo "Done!"
end
