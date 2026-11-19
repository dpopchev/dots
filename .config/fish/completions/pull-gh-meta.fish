function __pull_gh_meta_projects
    set -l base_dir ~/projects

    # Guard first: exit silently if the base directory doesn't exist
    if not test -d $base_dir
        return 1
    end

    # Find and format the project names
    command find $base_dir -maxdepth 4 -type d -name ".github" 2>/dev/null | \
        string replace "$base_dir/" "" | \
        string replace "/.github" ""
end

# Autocomplete valid projects
complete -c pull-gh-meta -f -a "(__pull_gh_meta_projects)"
# Autocomplete the mirror flag

complete -c pull-gh-meta -s m -l mirror -d "Perform a full destructive mirror sync"
