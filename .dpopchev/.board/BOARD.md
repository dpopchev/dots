# Board -- .dpopchev
record: local
open path: none   | blocked: 0 | todo roots: 0 | done: 18 | pruned: 1

## Tree

## Closed

### E-001 [done] Organize the merged dotfiles per host

closed 2026-11-19 -- outcome: A host named in .dpopchev/host loads its own fish overlay, and nvim runs the JSON language server on both hosts and pins its plugins per host. -- ledger: ledgers/E-001.md

#### W-001 issue [done] fish loads the overlay of the named host

- T-001 [pruned] Load the named fish overlay -> config.fish sources hosts/<name>.fish   [pruned: its Check named the probe from the repository root, but board close runs a Check from the board root .dpopchev (exit 127); the brief continues unchanged with a board-root Check]
- T-002 [done] Document the host tier -> README Machines names the overlay and the name file
- T-003 [done] Move the polystudio paths -> hosts/polystudio.fish holds LM Studio, pyenv and bun
- T-011 [done] Load the named fish overlay -> config.fish sources hosts/<name>.fish

#### W-002 issue [done] nvim runs the JSON language server on both hosts

- T-004 [done] Install the JSON server with npm off pacman -> setup-nvim lists vscode-langservers-extracted
- T-005 [done] Name the npm fix for the JSON server -> tools.lua hints it under pacman and dnf
- T-006 [done] Restore the jsonls config -> lsp/jsonls.lua is enabled on both hosts

#### W-003 issue [done] nvim pins its plugins per host

- T-007 [done] Load the lock of the named host -> lazy.lua sets lockfile to hosts/<name>/lazy-lock.json
- T-008 [done] Restore from the lock of the host -> setup-nvim reads the lock path nvim reports
- T-009 [done] Document the host lock -> README Machines names hosts/<name>/lazy-lock.json
- T-010 [done] Split the lock per host -> hosts/polystudio and hosts/t490 each hold their lazy-lock.json

### W-004 bug [done] (standalone) nvim-check prints a gitsigns traceback for a removed probe directory

closed 2026-11-19 -- outcome: Given every nvim probe passes, When the developer runs env XDG_CONFIG_HOME="$PWD/.config" .dpopchev/bin/nvim-check 2>&1 | grep -c 'stack traceback' from the repository root, Then it prints 0 -- ledger: ledgers/W-004.md

- T-012 [done] Stop the late gitsigns attach -> nvim-probes.lua leaves no traceback

### W-005 issue [done] (standalone) pyenv on every host, LM Studio on none

closed 2026-11-19 -- outcome: Given DOTS_HOST is polystudio or t490, When the developer runs bin/fish-check host from .dpopchev, Then it prints PASS host, the probe asserting PYENV_ROOT is set on both hosts and no .lmstudio entry is on PATH -- ledger: ledgers/W-005.md

- T-013 [done] Share pyenv, drop LM Studio -> conf.d/pyenv.fish on every host, no lmstudio path

## Diagram
```mermaid
flowchart TD
  classDef doing fill:#fff3bf,stroke:#b58900,color:#000;
  classDef blocked fill:#ffe3e3,stroke:#c92a2a,color:#000;
  classDef done fill:#e6ffed,stroke:#2b8a3e,color:#000;
  classDef todo fill:#f8f9fa,stroke:#868e96,color:#000;
  classDef pruned fill:#f1f3f5,stroke:#adb5bd,color:#000;
```
