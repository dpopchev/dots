function board --description 'Run the board checker (~/.claude/skills/board) against the nearest board root; `board peek` shows now and next per level'
    # Resolve the repository root so the command works from any subdirectory.
    set -l root (git rev-parse --show-toplevel 2>/dev/null)
    or set root .
    # The board root is the nearest folder up from here holding .board/board.toml, else <root>/.dpopchev.
    set -l dir $PWD
    while test "$dir" != /
        if test -f $dir/.board/board.toml
            set root $dir
            break
        end
        set dir (path dirname $dir)
    end
    if test "$dir" = /; and test -f $root/.dpopchev/.board/board.toml
        set root $root/.dpopchev
    else if test "$dir" = /; and test "$root" = .; and string match -q -- "$HOME/*" $PWD/; and test -f $HOME/.dpopchev/.board/board.toml
        # No work tree git can find under home: the bare dot repository, whose board is ~/.dpopchev.
        set root $HOME/.dpopchev
    end
    if test "$argv[1]" = peek
        __board_peek $root
        return
    end
    uv run --quiet ~/.claude/skills/board/scripts/board.py --root $root $argv
end

function __board_peek --argument-names root
    # The active and the next item per level (root, work item, task), read from .board/items/;
    # "next" is the first todo item, preferring one whose depends_on are all closed.
    if not test -d $root/.board/items
        echo "no .board/items in $root" >&2
        return 1
    end
    awk -v cols=$COLUMNS '
        FNR == 1 { fm = 0; id = "" }
        /^---$/ { fm++; next }
        fm == 1 {
            if ($0 ~ /^id: /) { id = substr($0, 5); ids[++n] = id; parent[id] = "" }
            else if ($0 ~ /^title: /) title[id] = substr($0, 8)
            else if ($0 ~ /^parent:/) { p = $0; sub(/^parent: */, "", p); sub(/ +#.*/, "", p); parent[id] = p }
            else if ($0 ~ /^state: /) { s = substr($0, 8); sub(/ +#.*/, "", s); state[id] = s }
            else if ($0 ~ /^  depends_on:/) { d = $0; sub(/^  depends_on: *\[/, "", d); sub(/\].*/, "", d); gsub(/ /, "", d); deps[id] = d }
            else if ($0 ~ /^  waiting_on:/) { w = $0; sub(/^  waiting_on: */, "", w); wait[id] = w }
        }
        function lvl(i) { return substr(i, 1, 1) }
        function isroot(i) { return lvl(i) == "E" || (lvl(i) == "W" && parent[i] == "") }
        function live(i) { return state[i] == "doing" || state[i] == "blocked" }
        function blockers(i,   k, m, a, out) {
            m = split(deps[i], a, ",")
            for (k = 1; k <= m; k++) if (a[k] != "" && state[a[k]] != "done" && state[a[k]] != "pruned") out = out (out ? ", " : "") a[k]
            return out
        }
        # first open item of level L under parent P ("" = a root): for "live" a doing item before a
        # blocked one; for "todo" a ready todo, else any todo
        function pick(L, P, want,   k, i, fallback) {
            for (k = 1; k <= n; k++) {
                i = ids[k]
                if (lvl(i) == "T" && L != "T") continue
                if (L == "R" ? !isroot(i) : (lvl(i) != L || parent[i] != P)) continue
                if (want == "live" && state[i] == "doing") return i
                if (want == "live" && state[i] == "blocked" && fallback == "") fallback = i
                if (want == "todo" && state[i] == "todo") {
                    if (blockers(i) == "") return i
                    if (fallback == "") fallback = i
                }
            }
            return fallback
        }
        function show(tag, i,   line, b) {
            if (i == "") { printf "  %-5s -\n", tag; return }
            line = i " [" state[i] "] " title[i]
            if (state[i] == "blocked") line = line "  (blocked, waiting on " wait[i] ")"
            else if (state[i] == "todo" && (b = blockers(i)) != "") line = line "  (waits on " b ")"
            if (cols > 20 && length(line) > cols - 9) line = substr(line, 1, cols - 12) "..."
            printf "  %-5s %s\n", tag, line
        }
        END {
            ar = pick("R", "", "live")
            aw = (ar != "" && lvl(ar) == "W") ? ar : pick("W", ar, "live")
            at = (aw != "") ? pick("T", aw, "live") : ""
            nr = pick("R", "", "todo")
            if (ar != "" && lvl(ar) == "E") nw = pick("W", ar, "todo")
            else if (ar == "" && nr != "") nw = (lvl(nr) == "W") ? nr : pick("W", nr, "todo")
            base = (aw != "") ? aw : nw
            nt = (base != "") ? pick("T", base, "todo") : ""
            print "root (Epic or standalone work item)"; show("now", ar); show("next", nr)
            print "work item"; show("now", aw); show("next", nw)
            print "task"; show("now", at); show("next", nt)
        }
    ' $root/.board/items/*.md
end
