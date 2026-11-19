# pyenv on every host: its root, and its bin for a git checkout install (a packaged pyenv is already on PATH).

# --global keeps PATH in this file instead of the universal fish_user_paths.
set -gx PYENV_ROOT $HOME/.pyenv
fish_add_path --global $PYENV_ROOT/bin
