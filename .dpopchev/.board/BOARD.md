# Board -- .dpopchev
record: local
open path: none   | blocked: 0 | todo roots: 1 | done: 0 | pruned: 0

## Tree

```text
E-001         [todo]     Organize the merged dotfiles per host
  W-001  issue  [todo]     fish loads the overlay of the named host -- T-001 [todo], T-002 [todo], T-003 [todo]
  W-002  issue  [todo]     nvim runs the JSON language server on both hosts -- T-004 [todo], T-005 [todo], T-006 [todo]
```

## Diagram
```mermaid
flowchart TD
  E001["E-001 todo: Organize the merged dotfiles per host"]
  E001 --> W001["W-001 issue todo: fish loads the overlay of the named host"]
  W001 --> T001["T-001 todo: Load the named fish overlay -> config.fish sources hosts/<name>.fish"]
  W001 --> T002["T-002 todo: Document the host tier -> README Machines names the overlay and the name file"]
  W001 --> T003["T-003 todo: Move the polystudio paths -> hosts/polystudio.fish holds LM Studio, pyenv and bun"]
  E001 --> W002["W-002 issue todo: nvim runs the JSON language server on both hosts"]
  W002 --> T004["T-004 todo: Install the JSON server with npm off pacman -> setup-nvim lists vscode-langservers-extracted"]
  W002 --> T005["T-005 todo: Name the npm fix for the JSON server -> tools.lua hints it under pacman and dnf"]
  W002 --> T006["T-006 todo: Restore the jsonls config -> lsp/jsonls.lua is enabled on both hosts"]
  classDef doing fill:#fff3bf,stroke:#b58900,color:#000;
  classDef blocked fill:#ffe3e3,stroke:#c92a2a,color:#000;
  classDef done fill:#e6ffed,stroke:#2b8a3e,color:#000;
  classDef todo fill:#f8f9fa,stroke:#868e96,color:#000;
  classDef pruned fill:#f1f3f5,stroke:#adb5bd,color:#000;
  class E001,W001,T001,T002,T003,W002,T004,T005,T006 todo
```
