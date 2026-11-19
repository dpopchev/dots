# polystudio only: the paths of tools installed there; sourced last by config.fish (DOTS_HOST or ~/.dpopchev/host).

# Added by LM Studio CLI (lms)
fish_add_path --global --append $HOME/.lmstudio/bin
# End of LM Studio CLI section

# --global keeps PATH in this file instead of the universal fish_user_paths.
set -gx PYENV_ROOT $HOME/.pyenv
fish_add_path --global $PYENV_ROOT/bin

# bun
set --export BUN_INSTALL "$HOME/.local/share/reflex/bun"
fish_add_path --global $BUN_INSTALL/bin
