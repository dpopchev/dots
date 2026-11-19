# Autocomplete valid git projects
complete -c push-gh-meta -f -a "(__git_projects)"
# Autocomplete the mirror flag

complete -c push-gh-meta -s m -l mirror -d "Perform a full destructive mirror sync"
