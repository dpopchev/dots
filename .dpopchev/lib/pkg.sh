#!/usr/bin/env bash
#
# Package manager abstraction: the one place that knows pacman from dnf/apt.
# PKG_MANAGER defaults to the manager of this machine, detected as
# .config/fish/conf.d/xdpkg.fish detects it; override it per run, e.g.
# `PKG_MANAGER=dnf ~/.dpopchev/bin/dots setup-git`.
if [[ -n "${PKG_SH_LOADED:-}" ]]; then return 0; fi
readonly PKG_SH_LOADED=1

if ! type log_info >/dev/null 2>&1; then
    echo "pkg.sh: source log.sh first" >&2
    return 1
fi

# Print the manager of this machine: the first of dnf, apt, pacman, zypper
# with its binary in /usr/bin; nothing when none is there.
pkg_detect() {
    local pair
    for pair in dnf:dnf apt-get:apt pacman:pacman zypper:zypper; do
        if [[ -x "/usr/bin/${pair%%:*}" ]]; then
            printf '%s\n' "${pair#*:}"
            return 0
        fi
    done
}

if [[ -z "${PKG_MANAGER:-}" ]]; then
    PKG_MANAGER="$(pkg_detect)"
    if [[ -z "$PKG_MANAGER" ]]; then
        log_fail "No package manager found in /usr/bin (dnf, apt-get, pacman, zypper); set PKG_MANAGER."
        return 1
    fi
fi
export PKG_MANAGER

# Install from the current metadata only -- refresh and upgrade stay explicit.
case "$PKG_MANAGER" in
    dnf)    readonly -a PKG_INSTALL_CMD=(dnf install -y)
            readonly -a PKG_QUERY_CMD=(rpm -q --whatprovides) ;;
    pacman) readonly -a PKG_INSTALL_CMD=(pacman -S --needed --noconfirm)
            readonly -a PKG_QUERY_CMD=(pacman -Q) ;;
    apt)    readonly -a PKG_INSTALL_CMD=(apt-get install -y)
            readonly -a PKG_QUERY_CMD=(dpkg -s) ;;
    zypper) readonly -a PKG_INSTALL_CMD=(zypper --non-interactive --no-refresh install)
            readonly -a PKG_QUERY_CMD=(rpm -q --whatprovides) ;;
    *)      log_fail "Unsupported PKG_MANAGER: $PKG_MANAGER (dnf, pacman, apt, zypper)"
            return 1 ;;
esac

# Print the package name for the active manager.
# Usage: pkg_name <default> [manager=name ...]
#   pkg_name openssh-clients pacman=openssh apt=openssh-client
pkg_name() {
    local default="$1"; shift
    local pair
    for pair in "$@"; do
        if [[ "${pair%%=*}" == "$PKG_MANAGER" ]]; then
            printf '%s\n' "${pair#*=}"
            return 0
        fi
    done
    printf '%s\n' "$default"
}

pkg_is_installed() {
    "${PKG_QUERY_CMD[@]}" "$1" >/dev/null 2>&1
}

# Check the pacman sync database before installing: none -> fail, older than
# 14 days -> warn; both name the fix, `sudo pacman -Syu`, which stays explicit.
# Other managers pass. PACMAN_SYNC_DIR is read when the function runs.
pkg_preflight() {
    [[ "$PKG_MANAGER" == pacman ]] || return 0

    local dir="${PACMAN_SYNC_DIR:-/var/lib/pacman/sync}"
    if [[ -z "$(find "$dir" -maxdepth 1 -name '*.db' 2>/dev/null | head -n 1)" ]]; then
        log_fail "No pacman database in $dir; run: sudo pacman -Syu"
        return 1
    fi
    if [[ -z "$(find "$dir" -maxdepth 1 -name '*.db' -newermt '14 days ago' 2>/dev/null | head -n 1)" ]]; then
        log_warn "pacman database in $dir is older than 14 days; run: sudo pacman -Syu"
    fi
    return 0
}

# Ask for sudo once per process, then refresh it in the background until the
# calling shell exits; the EXIT trap reaps the loop and keeps any earlier trap.
_PKG_SUDO_WARMED=""
_pkg_warm_sudo() {
    [[ -z "$_PKG_SUDO_WARMED" ]] || return 0
    sudo -v
    while true; do sudo -n true || true; sleep 60; kill -0 "$$" || exit; done 2>/dev/null &
    local keepalive_pid=$!
    local previous
    previous="$(trap -p EXIT)"
    previous="${previous#trap -- \'}"
    previous="${previous%\' EXIT}"
    # shellcheck disable=SC2064
    trap "kill $keepalive_pid 2>/dev/null || true; $previous" EXIT
    _PKG_SUDO_WARMED=1
}

# Install the packages not yet present; asks for sudo only when there are some.
pkg_install() {
    if (($# == 0)); then
        log_fail 'Usage: pkg_install pkg1 [pkg2 ... pkgN]'
        return 2
    fi

    local pkg
    local -a missing=()
    for pkg in "$@"; do
        pkg_is_installed "$pkg" || missing+=("$pkg")
    done

    if ((${#missing[@]} == 0)); then
        log_done "Already installed: $*"
        return 0
    fi

    pkg_preflight || return 1
    require_cmd sudo
    log_info "Installing with $PKG_MANAGER: ${missing[*]}"
    _pkg_warm_sudo
    sudo "${PKG_INSTALL_CMD[@]}" "${missing[@]}"
}
