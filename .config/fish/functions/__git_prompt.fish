function __git_prompt
    # Git segment for the right prompt: branch + ahead/behind vs upstream +
    # staged/unstaged counts. Computed synchronously each time the prompt draws --
    # a snapshot, so it does not change while you sit at the prompt; edits show up
    # on the next prompt. Empty outside a git work tree.
    command git rev-parse --is-inside-work-tree >/dev/null 2>&1; or return

    set -l branch (command git symbolic-ref --short HEAD 2>/dev/null; or command git rev-parse --short HEAD 2>/dev/null)

    # Ahead/behind vs upstream (left=behind, right=ahead); empty when no upstream
    # is configured. Quote the refspec so braces are not expanded.
    set -l ahead 0
    set -l behind 0
    set -l ab (command git rev-list --count --left-right "@{upstream}...HEAD" 2>/dev/null | string split \t)
    if test (count $ab) -eq 2
        set behind $ab[1]
        set ahead $ab[2]
    end

    # Working-tree state: staged vs unstaged-tracked vs untracked.
    set -l staged (command git diff --cached --name-only 2>/dev/null | count)
    set -l changed (command git diff --name-only 2>/dev/null | count)
    set -l untracked (command git ls-files --others --exclude-standard 2>/dev/null | count)
    set -l unstaged (math "$changed + $untracked")

    # Branch colored by cleanliness: green when clean, yellow when dirty.
    set -l branch_color (set_color --bold green)
    if test (math "$staged + $unstaged") -gt 0
        set branch_color (set_color --bold yellow)
    end

    # No leading pad here; fish_right_prompt owns the inter-segment spacing.
    set -l out $branch_color"$branch"(set_color normal)
    if test $ahead -gt 0
        set out $out(set_color cyan)" >$ahead"(set_color normal)
    end
    if test $behind -gt 0
        set out $out(set_color cyan)" <$behind"(set_color normal)
    end
    if test $staged -gt 0
        set out $out(set_color green)" +$staged"(set_color normal)
    end
    if test $unstaged -gt 0
        set out $out(set_color yellow)" !$unstaged"(set_color normal)
    end
    echo -n $out
end
