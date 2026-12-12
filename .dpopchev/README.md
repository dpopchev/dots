# dots

One configuration for every machine, kept as a bare git repository whose work
tree is the home directory: Arch Linux on WSL2 and Fedora with sway on a
ThinkPad T490 today. `.dpopchev` holds what is not a dotfile of some program:
the setup command dots, its modules, this README and the board.

It merges two repositories, `polystudio-archlinux` (Arch on WSL2) and
`t490-fedora` (Fedora with sway), program by program.

## Machines

Every file is tracked once. Where the machines differ, the file asks the
machine at run time; no branch and no copy per host:

| Difference | How a file handles it | Example |
|---|---|---|
| package manager | detected: the first of dnf, apt-get, pacman, zypper in `/usr/bin` | `lib/pkg.sh`, `conf.d/xdpkg.fish`, `lua/config/tools.lua` |
| package name | `pkg_name <default> <manager>=<name>` | `fd-find pacman=fd` |
| WSL | `/proc/sys/fs/binfmt_misc/WSLInterop` exists (`is_wsl`) | `BROWSER`, the clipboard of tmux |
| sway | `/usr/bin/sway` exists | `cheat sway`, `<leader>hs` |
| desktop modules | `dots all` leaves setup-alacritty and setup-sway out on WSL | `bin/dots` |
| both harmless | both lines stay | the two `terminal-features` entries of `.tmux.conf` |
| host | a choice per host: `.config/fish/hosts/<name>.fish`, loaded last on that host only | `hosts/polystudio.fish` |

The host is chosen by name, not by `hostname`: `.dpopchev/host` is an untracked one-line file holding the name (polystudio, t490), and the environment variable DOTS_HOST overrides it for a probe. nvim pins its plugins per host in `.config/nvim/hosts/<name>/lazy-lock.json`, chosen by the same host name as the fish overlay; a host with no name uses `.config/nvim/lazy-lock.json`, which stays untracked.

What is true of one machine only -- a path, a key, a host -- stays out of the
repository, in an untracked file the program reads anyway, such as
`.config/fish/conf.d/local.fish`.

## New machine

Step 0 runs in bash on the fresh image, before fish exists:

```bash
sudo pacman -Syu --needed git openssh fish   # Arch
sudo dnf install git openssh-clients fish    # Fedora
```

The clone needs the GitHub key. Copy the private key and its `.pub` into
`~/.ssh` under one of the two names `.ssh/config` offers, `dpopchev_github` or
`dpopchev_at_github_ed25519`, and run `chmod 600` on it; the tracked
`.ssh/config` is not on the machine yet, so the clone names the key itself.
Without the key, clone over HTTPS (`https://github.com/dpopchev/dots.git`) and
switch the remote later with
`dot remote set-url origin git@github.com:dpopchev/dots.git`.

The lines below run in bash and in fish alike (`env VAR=... cmd` and `$HOME`
work in both):

```bash
env GIT_SSH_COMMAND="ssh -i ~/.ssh/dpopchev_github -o IdentitiesOnly=yes" git clone --bare git@github.com:dpopchev/dots.git ~/.dotfiles.cfg
git --git-dir=$HOME/.dotfiles.cfg --work-tree=$HOME checkout main
git --git-dir=$HOME/.dotfiles.cfg config status.showUntrackedFiles no
git --git-dir=$HOME/.dotfiles.cfg config user.name "<name>"
git --git-dir=$HOME/.dotfiles.cfg config user.email "<email>"
```

The checkout refuses to overwrite a file that already exists: move it away and
run the checkout again. The identity is set per repository; `.gitconfig` keeps
none.

From then on the `dot` function (`.config/fish/functions/dot.fish`) is git on
this repository: `dot status`, `dot add <file>`, `dot commit`, `dot push`.
Untracked files are hidden; a new file is tracked with `dot add`.

Then write the name of this machine, one of the names of `hosts/` (polystudio or t490), into the untracked name file. The line runs in bash and in fish alike:

```bash
printf '%s\n' <name> > $HOME/.dpopchev/host
```

Last, install and check everything with `~/.dpopchev/bin/dots all`.

## Setup modules

`dots <target>...` installs packages with the package manager of the machine
and checks what a config needs; it never edits a tracked file. `dots all` runs
every module in this order:

| Module | Does |
|---|---|
| setup-fonts | Hack Nerd Font, the fontconfig and GTK font settings |
| setup-git | the full git package |
| setup-ssh | the OpenSSH client; warns when the GitHub key is missing |
| setup-fish | fish, fisher and its plugins, the commands the config calls |
| setup-alacritty | Alacritty; warns when the font is missing (not on WSL) |
| setup-tmux | tmux and its plugins from the `@plugin` lines |
| setup-nvim | Neovim, its language servers, formatters and tools; restores the lock of the host |
| setup-ranger | ranger; its config is tracked, not written |
| setup-gtasks | google-tasks-tui, the Google Tasks TUI, built with cargo; its config is tracked, not written |
| setup-sway | sway, waybar, rofi, kanshi, wdisplays and the desktop helpers (not on WSL) |

On WSL `dots all` leaves the two desktop modules out and says so; named as a
target, `dots setup-sway` runs anywhere. A target may be named without its
prefix: `dots fish` is `dots setup-fish`. The package manager is detected;
`PKG_MANAGER=dnf dots setup-git` overrides it (dnf, pacman, apt, zypper). The
command dots is on PATH through `.dpopchev/bin`, added in
`.config/fish/config.fish`. tmux-yank copies through `clip.exe` on WSL and
through wl-clipboard under sway; the + register of nvim uses wl-clipboard on
both, which setup-nvim installs.

## Key sheets

| Where | Key | Shows |
|---|---|---|
| sway | Win+? | the sway keys, generated from the config and config.d |
| tmux | M-? | the tmux keys, generated from `.tmux.conf` |
| fish | `cheat <topic>` | tmux, fish, git, dot, setup, and sway where it is installed |
| nvim | `<leader>hh` | the flows sheet and the missing tools |

`bin/keyhelp` builds the sheets from the `###` and `##` comments of a config;
`bin/keyhelp-check` replays it on fixtures and `bin/tmux-check` holds the
tmux probes.

## Key checks

`bin/sway-keys` replays the sway key habits on the real binds in a headless
sway and prints one PASS or FAIL line per check, exit 1 on a FAIL. It needs
sway and foot and never touches the live desktop: the headless sway reads the
config without its exec and include lines, so nothing of the session starts.
`bin/virtual-keyboard` is the keyboard it presses with: tokens such as
`g1 +META tH -META` (Win+h under bg), and `--dry-run` prints the requests.
`bin/swayidle-check [drop-in]` starts a headless sway on a config holding only
that drop-in (default `config.d/90-swayidle.conf`) and ends with PASS when a
swayidle of that sway runs, else FAIL; it never addresses the live session.

## Projects

A project is one folder under `$PROJECT_DIR` (default `~/projects`), not a
repository itself. Each clone sits in it under its repository name, fgraph
makes the worktrees beside the clone, and notes go next to them:

```text
~/projects/demo/
  demo/               the clone
  demo.worktrees/     its worktrees, made by fgraph
  notes/              untracked, free form
```

| Command | Does |
|---|---|
| `project NAME` | opens `NAME/NAME` in the tmux session `NAME`; a new name is created as an empty folder, ready for `git clone` inside it |
| `project --adopt NAME` | moves the flat repository `NAME` to `NAME/NAME` and `NAME.worktrees/` beside it, repairs git's worktree pointers and names each `.venv` to rebuild with `uv sync` |

A moved repository starts as a new project for Claude Code (its history and
trust are keyed by path) and for the nvim session, so a repository is adopted
one at a time, when no work is open in it.

## Checks

`dots check [AREA...]` reports the state of the configuration without sudo and
without installing anything. The areas are nvim, tmux, fish and setup, run in
that order by default; each is the script `bin/<area>-check`. One line per
probe, in one of three forms:

| Line | Means |
|---|---|
| `PASS <probe>` | the probe holds |
| `FAIL <probe>: <failed sub-checks>` | the probe fails; `dots check` exits 1 |
| `[WARN] not implemented yet: <probe>` | the probe is planned, not written |

An unknown area is an error. Each script also runs alone, for one probe:
`bin/tmux-check borders`; `bin/tmux-check` reads the config from `TMUX_CONF`
(default `.tmux.conf` of the home directory). A sub-check that belongs to one
kind of machine passes on the others: the pacman and WSL sub-checks of
`fish-check` and `setup-check` off pacman and off WSL. The desktop checks
(`bin/waybar-check`, `bin/setup-sway-check` and the like) are not an area;
each runs alone, on a machine with sway.

## Palette

Monokai Pro, the one place its values are listed; sway, waybar, rofi, tmux,
Alacritty and fish use these.

| Name | Hex |
|---|---|
| background | #2d2a2e |
| background alt | #403e41 |
| foreground | #fcfcfa |
| dim | #939293 |
| line | #727072 |
| red | #ff6188 |
| orange | #fc9867 |
| yellow | #ffd866 |
| green | #a9dc76 |
| cyan | #78dce8 |
| purple | #ab9df2 |

## Board

`.dpopchev/.board` is the record of the work on this repository, kept by the
board checker in `~/.claude/skills/board`. The board is the `.board` folder of
`~/.dpopchev` in the home checkout. Its `[landing] mode = "main"`: the one
doing work item is worked on main, with no branch, in the home checkout, and
landed by `board land` on the pushed sha. Every board command passes an
absolute `--root`:

```fish
uv run ~/.claude/skills/board/scripts/board.py --root $HOME/.dpopchev status
```

Each work commit ends with a `Refs: <work item> <task>` trailer, or `board
close` does not count it.
