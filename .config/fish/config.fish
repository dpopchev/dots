set -g fish_greeting ""
set -gx EDITOR nvim
set -gx VISUAL nvim

# On WSL, tools that honor BROWSER open Windows' default browser through wsl-open.
if test -e /proc/sys/fs/binfmt_misc/WSLInterop
    set -gx BROWSER wsl-open
end

# Prompt renders the venv segment itself (functions/fish_prompt.fish); disable
# virtualenv's own fish prompt hook so the name is not shown twice.
set -gx VIRTUAL_ENV_DISABLE_PROMPT 1

# Syntax-highlighted man pages via bat (col -bx strips backspace overstrikes).
if type -q bat
    set -gx MANPAGER "sh -c 'col -bx | bat --language man --plain'"
    set -gx MANROFFOPT -c
end

if status is-interactive
# Commands to run in interactive sessions can go here
    # Redraw past prompts compactly (fish_prompt --final-rendering).
    set -g fish_transient_prompt 1
    abbr g git
    abbr d dot
    abbr rm 'rm -i'
    abbr cp 'cp -i'
    abbr mv 'mv -i'
    abbr df 'df --human-readable'
    abbr free 'free -m'
    abbr less 'less -R'
    abbr more 'less'
    abbr diffpatch 'diff -u'

    abbr patch 'patch -u -b'

    abbr tn 'tmux new-session -t'
    abbr ta 'tmux attach -t'
    abbr tl 'tmux ls'
    abbr tk 'tmux kill-session -t'

    abbr gen-32key 'openssl rand -hex 16'
    abbr gen-64key 'openssl rand -hex 32'

    # tree, skipping Python build/cache/venv cruft (-a so hidden aux dirs are
    # matched by -I too, not silently dropped from the listing).
    abbr treepython "tree -a -I '.git|__pycache__|*.py[cod]|*.egg-info|.eggs|build|dist|htmlcov|.coverage|.pytest_cache|.mypy_cache|.ruff_cache|.tox|.nox|.venv|venv|.ipynb_checkpoints'"

    # old style
    # function last_history_item; echo $history[1]; end
    # abbr -a !! --position anywhere --function last_history_item

    # Source - https://superuser.com/a/944589
    # Posted by glenn jackman, modified by community. See post 'Timeline' for change history

    # Retrieved 2026-03-31, License - CC BY-SA 4.0

    function bind_bang
        switch (commandline -t)[-1]
            case "!"
                commandline -t -- $history[1]
                commandline -f repaint
            case "*"
                commandline -i !
        end
    end

    function bind_dollar
        switch (commandline -t)[-1]
            case "!"
                commandline -f backward-delete-char history-token-search-backward
            case "*"
                commandline -i '$'
        end

    end

    function fish_user_key_bindings
        bind ! bind_bang
        bind '$' bind_dollar
        # Inside tmux, make Ctrl-D delete the char under the cursor instead of
        # signalling EOF. Kept here so it survives fish's binding re-init.
        if set -q TMUX
            bind \cd delete-char
        end
    end

    # Syntax colors (fish_color_*) are Monokai Pro, set globally in
    # conf.d/theme.fish; the prompt functions pick their own colors.
end

# Added by LM Studio CLI (lms)
fish_add_path --global --append /home/dimitar/.lmstudio/bin
# End of LM Studio CLI section

# --global keeps PATH in this file instead of the universal fish_user_paths.
set -gx PYENV_ROOT $HOME/.pyenv
fish_add_path --global $HOME/.local/bin $PYENV_ROOT/bin
# The setup command dots (.dpopchev/README.md): `dots setup-fonts` as the module hints print it.
fish_add_path --global $HOME/.dpopchev/bin

# bun
set --export BUN_INSTALL "$HOME/.local/share/reflex/bun"
fish_add_path --global $BUN_INSTALL/bin

# The host overlay: hosts/<name>.fish, the name from DOTS_HOST or the first line of ~/.dpopchev/host; a missing name or file is silent.
set -l dots_host
if set -q DOTS_HOST; and test -n "$DOTS_HOST"
    set dots_host $DOTS_HOST
else if test -r $HOME/.dpopchev/host
    read dots_host <$HOME/.dpopchev/host
end
if test -n "$dots_host"; and test -f (status dirname)/hosts/$dots_host.fish
    source (status dirname)/hosts/$dots_host.fish
end
