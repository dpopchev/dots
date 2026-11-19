# Discoverable wrappers for the fzf.fish widgets. Type fzf-<Tab> to list the
# searches with their key bindings; running one launches the same search and
# prints the key as a reminder, so the binding sticks over time.
if not status is-interactive
    exit
end

function _fzf_discover_hint
    echo (set_color brblack)"[hint] key: $argv"(set_color normal) >&2
end

# Per widget: a one-line key footer, and alt-i shows the full help in the preview
# (as bin/pick does). The preview runs in a fresh non-interactive fish where this
# file is skipped, so the help travels inside the binding as an escaped printf.
# Help opens on the right so it fits; moving the cursor restores the preview.
function _fzf_discover_opts --argument-names enter example
    set -l tips "  - "$argv[3..]
    set -l help \
        "Query  (space = AND)" \
        "  foo      fuzzy" \
        "  'foo     exact" \
        "  'foo'    exact whole word" \
        "  ^foo     starts with" \
        "  foo\$     ends with" \
        "  !foo     exclude (also !^foo, !foo\$)" \
        "  a | b    a or b" \
        "  a\\ b     a literal space" \
        "  Foo      any capital = case-sensitive" \
        "  e.g. $example" \
        "" \
        Keys \
        "  enter    $enter" \
        "  tab      mark / unmark" \
        "  S-tab    mark / unmark, go up" \
        "  S-up/dn  scroll the preview" \
        "  pgup/dn  page the list" \
        "  C-u      clear the query" \
        "  C-w      delete a query word" \
        "  C-/      wrap long list lines" \
        "  M-i      this help; move to leave" \
        "  esc      quit, change nothing" \
        "" \
        Tips \
        $tips
    echo "--footer=tab mark  S-up/dn preview  M-i help"
    echo "--bind=alt-i:change-preview-window(right,50%,wrap)+preview:printf '%s\n' "(string escape -- $help | string join ' ')
    echo "--bind=focus:change-preview-window()"
end
set -g fzf_directory_opts (_fzf_discover_opts "insert marked paths" "^src .py\$ !test  (src python, no tests)" \
    "marked paths replace the word at the cursor" \
    "type some/dir/ then C-M-f: search inside it" \
    "hidden and gitignored files are skipped" \
    "nvim + C-M-f + tab tab + enter: open several")
set -g fzf_git_log_opts (_fzf_discover_opts "insert marked hashes" "'fix !wip  (fix commits, no wip)" \
    "the word at the cursor starts the query" \
    "use after git show, rebase -i, cherry-pick")
set -g fzf_git_status_opts (_fzf_discover_opts "insert marked paths" ".py\$ | .md\$  (python or markdown)" \
    "the word at the cursor starts the query" \
    "use after git add, restore, diff")
set -g fzf_history_opts (_fzf_discover_opts "replace the line" "'git 'push  (git push commands)" \
    "the whole command line starts the query" \
    "lines start with a timestamp, so ^ will not match" \
    "marked commands become one multi-line command" \
    "history from other fish sessions is merged in")
set -g fzf_processes_opts (_fzf_discover_opts "insert marked PIDs" "'python !grep  (python processes)" \
    "the word at the cursor starts the query" \
    "use after kill, kill -9, renice")
set -g fzf_variables_opts (_fzf_discover_opts "insert marked names" "^fzf_  (fzf.fish settings)" \
    "a \$ at the cursor is kept" \
    "the preview shows scope and value")
functions --erase _fzf_discover_opts

function fzf-directory --description "Ctrl+Alt+F  search files and directories"
    _fzf_discover_hint "Ctrl+Alt+F"
    _fzf_search_directory
end

function fzf-git-log --description "Ctrl+Alt+L  search git log"
    _fzf_discover_hint "Ctrl+Alt+L"
    _fzf_search_git_log
end

function fzf-git-status --description "Ctrl+Alt+S  search git status"
    _fzf_discover_hint "Ctrl+Alt+S"
    _fzf_search_git_status
end

function fzf-history --description "Ctrl+R  search command history"
    _fzf_discover_hint "Ctrl+R"
    _fzf_search_history
end

function fzf-processes --description "Ctrl+Alt+P  search processes"
    _fzf_discover_hint "Ctrl+Alt+P"
    _fzf_search_processes
end

function fzf-variables --description "Ctrl+V  search shell variables"
    _fzf_discover_hint "Ctrl+V"
    eval $_fzf_search_vars_command
end
