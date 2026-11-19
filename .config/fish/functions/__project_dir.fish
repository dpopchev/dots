function __project_dir -d "Print the projects root: \$PROJECT_DIR, else ~/projects"
    if set -q PROJECT_DIR; and test -n "$PROJECT_DIR"
        string trim -r -c / -- $PROJECT_DIR
    else
        echo ~/projects
    end
end
