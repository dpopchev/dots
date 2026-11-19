# Backend detection (PKG_MANAGER) and the xi/xr/... abbreviations live in
# conf.d/xdpkg.fish so they are available at shell startup, not only after the
# first invocation of this autoloaded function.

# Non-fatal deviation notice: when a backend cannot honor a subcommand's full
# intent it complies with its canonical equivalent and says so on stderr.
function _xdpkg_warn -d "xdpkg deviation warning to stderr"
    echo "xdpkg: warning: $argv" >&2
end

function _xdpkg_err -d "xdpkg error to stderr"
    echo "xdpkg: error: $argv" >&2
end

function xdpkg -w $PKG_MANAGER -d "Cross-distro package manager wrapper"
    if test (count $argv) -eq 0; or contains -- -h $argv; or contains -- --help $argv
        echo -e "\033[1mxdpkg\033[0m - Cross-distro package manager wrapper"
        echo -e "Currently detected backend: \033[32m$PKG_MANAGER\033[0m"
        echo ""
        echo -e "\033[1mUSAGE:\033[0m"
        echo "  xdpkg <action> [packages...]"
        echo ""
        echo -e "\033[1mACTIONS:\033[0m"
        echo "  install       Install package(s)"

        echo "  remove        Remove package(s)"

        echo "  remove-deep   Remove package(s), orphaned deps, and configs (where supported)"
        echo "  search        Search package(s) by name/description"
        echo "  provides      Show which package ships a command/binary"
        echo "  update        Refresh repository lists (pacman: also upgrades, per best practice)"
        echo "  upgrade       Refresh metadata (update), then upgrade all installed packages"
        echo "  clean         Clean obsolete cached packages"
        echo "  clean-deep    Remove all cached packages"
        echo ""
        echo -e "\033[1mQUICK ABBREVIATIONS:\033[0m"
        echo "  xi (install), xr (remove), xrd (remove-deep), xs (search), xp (provides)"
        echo "  xu (update), xup (upgrade), xc (clean), xcd (clean-deep)"
        return 0
    end

    if test "$PKG_MANAGER" = "unknown"

        echo "Error: No supported package manager found on this system."

        return 1
    end


    set -l action $argv[1]
    set -e argv[1]

    # Provides: which package ships a given command/binary. Read-only (no sudo).
    # The command->package lookup differs enough per backend that it lives
    # outside the translation matrix and returns early.
    if test "$action" = provides
        if test (count $argv) -eq 0
            echo "Usage: xdpkg provides <command>" >&2
            return 1
        end
        switch "$PKG_MANAGER"
            case pacman
                # Files database; populated by `xu` (which runs -Fy) or `sudo pacman -Fy`.
                if test (count (find /var/lib/pacman/sync -maxdepth 1 -name '*.files' 2>/dev/null)) -eq 0
                    _xdpkg_err "pacman files DB not synced; run 'xu' or 'sudo pacman -Fy'"
                    return 1
                end
                pacman -F -- $argv
            case dnf
                dnf -q provides -- "*/bin/$argv[1]"
            case apt apt-get
                if type -q apt-file
                    apt-file search -x -- "/s?bin/$argv[1]\$"
                else
                    echo "xdpkg provides needs apt-file (xdpkg install apt-file)" >&2
                    return 1
                end
            case '*'
                echo "xdpkg provides: not supported on $PKG_MANAGER" >&2
                return 1
        end
        return
    end

    set -l needs_sudo 1
    set -l files_sync 0
    set -l pre_cmd
    set -l pm_args

    # Canonical: an upgrade always refreshes repository metadata first, so it
    # never runs against stale lists. (pacman does this atomically via -Syu.)
    if test "$action" = upgrade
        _xdpkg_warn "upgrade refreshes repository metadata first (update), then upgrades"
    end

    # 3. The Translation Matrix

    switch "$PKG_MANAGER"
        case apt apt-get
            switch "$action"
                case search;      set needs_sudo 0; set pm_args search
                case install;     set pm_args install
                case remove;      set pm_args remove --autoremove
                case remove-deep; set pm_args purge --autoremove
                case update;      set pm_args update
                case upgrade;     set pre_cmd update; set pm_args upgrade
                case clean;       set pm_args autoclean
                case clean-deep;  set pm_args clean
                case '*';         echo "Unknown action: $action"; return 1
            end

        case dnf
            switch "$action"
                case search;      set needs_sudo 0; set pm_args search
                case install;     set pm_args install
                case remove;      set pm_args remove
                case remove-deep; set pm_args remove; _xdpkg_warn "dnf cannot purge config files; remove-deep behaves as remove"
                case update;      set pm_args makecache
                case upgrade;     set pre_cmd makecache; set pm_args upgrade
                case clean;       set pm_args clean packages
                case clean-deep;  set pm_args clean all
                case '*';         echo "Unknown action: $action"; return 1
            end

        case zypper

            switch "$action"
                case search;      set needs_sudo 0; set pm_args search
                case install;     set pm_args install
                case remove;      set pm_args remove --clean-deps
                case remove-deep; set pm_args remove --clean-deps; _xdpkg_warn "zypper cannot purge config files; remove-deep behaves as remove"
                case update;      set pm_args refresh
                case upgrade;     set pre_cmd refresh; set pm_args update
                case clean;       set pm_args clean
                case clean-deep;  set pm_args clean --all
                case '*';         echo "Unknown action: $action"; return 1

            end

        case pacman
            # pacman does not support partial upgrades: refreshing the DB (-Sy)
            # without upgrading (-u) can break the system. So update and upgrade
            # both run a full -Syu, and both refresh the files DB (-Fy) so that
            # `provides` stays usable.
            switch "$action"
                case search;      set needs_sudo 0; set pm_args -Ss
                case install;     set pm_args -S
                case remove;      set pm_args -Rs
                case remove-deep; set pm_args -Rns
                case update;      set pm_args -Syu; set files_sync 1; _xdpkg_warn "pacman: update also upgrades and syncs the files DB (partial upgrades are unsupported)"
                case upgrade;     set pm_args -Syu; set files_sync 1
                case clean;       set pm_args -Sc
                case clean-deep;  set pm_args -Scc
                case '*';         echo "Unknown action: $action"; return 1
            end
    end


    # 4. Execution Logic
    if test $needs_sudo -eq 1
        sudo -v
        if set -q pre_cmd[1]
            sudo $PKG_MANAGER $pre_cmd
        end
        sudo $PKG_MANAGER $pm_args $argv
        if test $files_sync -eq 1
            sudo $PKG_MANAGER -Fy
        end
        sudo -k
    else
        $PKG_MANAGER $pm_args $argv
    end
end

