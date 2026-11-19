# Board -- .dpopchev
record: local
open path: W-004 > T-012   | blocked: 0 | todo roots: 0 | done: 14 | pruned: 1

## Tree

```text
W-004  bug    [doing]    (standalone) nvim-check prints a gitsigns traceback for a removed probe directory   (filed during T-006) -- T-012 [doing]   <- ACTIVE LEAF
```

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

## Diagram
```mermaid
flowchart TD
  W004["W-004 bug doing, standalone: nvim-check prints a gitsigns traceback for a removed probe directory"]
  W004 --> T012["T-012 doing: Stop the late gitsigns attach -> nvim-probes.lua leaves no traceback -- ACTIVE LEAF"]
  classDef doing fill:#fff3bf,stroke:#b58900,color:#000;
  classDef blocked fill:#ffe3e3,stroke:#c92a2a,color:#000;
  classDef done fill:#e6ffed,stroke:#2b8a3e,color:#000;
  classDef todo fill:#f8f9fa,stroke:#868e96,color:#000;
  classDef pruned fill:#f1f3f5,stroke:#adb5bd,color:#000;
  class W004,T012 doing
```
