# When a command isn't found, keep fish's default handler (which may carry a
# distro-specific hint) and add an actionable pointer. On pacman the package
# comes from pkgfile (`pkgfile -b -- <cmd>`, one repo/package line per match);
# without /usr/bin/pkgfile only the two hint lines are printed and no lookup
# runs, since `xdpkg provides` on pacman (pacman -F) takes seconds on every typo.
# Other package managers keep `xdpkg provides` (which package ships the binary)
# rather than guessing that the package name equals the command name.

function fish_command_not_found
    if functions -q __fish_default_command_not_found_handler
        __fish_default_command_not_found_handler $argv
    else
        echo "fish: Unknown command: $argv[1]" >&2
    end

    set -l cmd $argv[1]
    type -q xdpkg; and set -q PKG_MANAGER; and test "$PKG_MANAGER" != unknown
    or return

    set -l pkgs
    if test "$PKG_MANAGER" = pacman
        # test -x, not type -q: type walks the Windows PATH entries (slow on WSL)
        if test -x /usr/bin/pkgfile
            set pkgs (/usr/bin/pkgfile -b -- $cmd 2>/dev/null | string match -rv '^\s*$')
        end
    else
        # Package rows are the non-indented lines (indented lines are matched
        # file paths); warnings/errors go to stderr and are dropped.
        set pkgs (xdpkg provides $cmd 2>/dev/null | string match -rv '^\s*$|^\s')
    end

    if test (count $pkgs) -gt 0
        echo "  provided by:" >&2
        for p in $pkgs[1..3]
            echo "    $p" >&2
        end
        set -l first (string replace -r '^[^ /]+/' '' -- $pkgs[1] | string split ' ')[1]
        test -n "$first"; and echo "  install with: xdpkg install $first" >&2
    else
        echo "  find the package: xdpkg provides $cmd" >&2
        echo "  search by name:   xdpkg search $cmd" >&2
    end
    return 0
end
