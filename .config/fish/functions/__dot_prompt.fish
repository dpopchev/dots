function __dot_prompt
    # Dotfiles segment for the right prompt: "dot !N" in yellow, N being the
    # count of modified tracked files in the dot repository. Untracked files are
    # hidden (-uno) to keep it fast. Prints nothing when clean, and nothing --
    # never an error -- when the dot function or its git dir is missing.
    type -q dot; or return 0
    test -n "$DOT_DIR"; and test -d "$DOT_DIR"; or return 0

    set -l changed (dot status --porcelain -uno 2>/dev/null | count)
    test $changed -gt 0; or return 0

    echo -n (set_color yellow)"dot !$changed"(set_color normal)
end
