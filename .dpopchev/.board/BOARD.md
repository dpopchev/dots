# Board -- .dpopchev
record: local
open path: E-001 > W-003 > T-009   | blocked: 0 | todo roots: 1 | done: 10 | pruned: 1

## Tree

```text
E-001         [doing]    Organize the merged dotfiles per host
  W-001  issue  [done]     fish loads the overlay of the named host -- T-001 [pruned]   [pruned: its Check named the probe from the repository root, but board close runs a Check from the board root .dpopchev (exit 127); the brief continues unchanged with a board-root Check], T-002 [done], T-003 [done], T-011 [done]
  W-002  issue  [done]     nvim runs the JSON language server on both hosts -- T-004 [done], T-005 [done], T-006 [done]
  W-003  issue  [doing]    nvim pins its plugins per host -- T-007 [done], T-008 [done], T-009 [doing]   <- ACTIVE LEAF, T-010 [todo]
W-004  bug    [todo]     (standalone) nvim-check prints a gitsigns traceback for a removed probe directory   (filed during T-006) -- T-012 [todo]
```

## Diagram
```mermaid
flowchart TD
  E001["E-001 doing: Organize the merged dotfiles per host"]
  E001 --> W001["W-001 issue done: fish loads the overlay of the named host"]
  W001 --> T001["T-001 pruned: Load the named fish overlay -> config.fish sources hosts/<name>.fish"]
  W001 --> T002["T-002 done: Document the host tier -> README Machines names the overlay and the name file"]
  W001 --> T003["T-003 done: Move the polystudio paths -> hosts/polystudio.fish holds LM Studio, pyenv and bun"]
  W001 --> T011["T-011 done: Load the named fish overlay -> config.fish sources hosts/<name>.fish"]
  E001 --> W002["W-002 issue done: nvim runs the JSON language server on both hosts"]
  W002 --> T004["T-004 done: Install the JSON server with npm off pacman -> setup-nvim lists vscode-langservers-extracted"]
  W002 --> T005["T-005 done: Name the npm fix for the JSON server -> tools.lua hints it under pacman and dnf"]
  W002 --> T006["T-006 done: Restore the jsonls config -> lsp/jsonls.lua is enabled on both hosts"]
  E001 --> W003["W-003 issue doing: nvim pins its plugins per host"]
  W003 --> T007["T-007 done: Load the lock of the named host -> lazy.lua sets lockfile to hosts/<name>/lazy-lock.json"]
  W003 --> T008["T-008 done: Restore from the lock of the host -> setup-nvim reads the lock path nvim reports"]
  W003 --> T009["T-009 doing: Document the host lock -> README Machines names hosts/<name>/lazy-lock.json -- ACTIVE LEAF"]
  W003 --> T010["T-010 todo: Split the lock per host -> hosts/polystudio and hosts/t490 each hold their lazy-lock.json"]
  W004["W-004 bug todo, standalone: nvim-check prints a gitsigns traceback for a removed probe directory"]
  W004 --> T012["T-012 todo: Stop the late gitsigns attach -> nvim-probes.lua leaves no traceback"]
  classDef doing fill:#fff3bf,stroke:#b58900,color:#000;
  classDef blocked fill:#ffe3e3,stroke:#c92a2a,color:#000;
  classDef done fill:#e6ffed,stroke:#2b8a3e,color:#000;
  classDef todo fill:#f8f9fa,stroke:#868e96,color:#000;
  classDef pruned fill:#f1f3f5,stroke:#adb5bd,color:#000;
  class E001,W003,T009 doing
  class W001,T002,T003,T011,W002,T004,T005,T006,T007,T008 done
  class T010,W004,T012 todo
  class T001 pruned
```
