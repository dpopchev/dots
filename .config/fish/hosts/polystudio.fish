# polystudio only: the paths of tools installed there; sourced last by config.fish (DOTS_HOST or ~/.dpopchev/host).

# bun
set --export BUN_INSTALL "$HOME/.local/share/reflex/bun"
fish_add_path --global $BUN_INSTALL/bin
