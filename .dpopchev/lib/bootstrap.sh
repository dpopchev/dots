#!/usr/bin/env bash
#
# Shared bootstrap for dots and every module: one source line gives
# LIB_DIR, logging, require_cmd, is_wsl, latest_tag, run_quiet and the package
# helpers.
if [[ -n "${BOOTSTRAP_SH_LOADED:-}" ]]; then return 0; fi
readonly BOOTSTRAP_SH_LOADED=1

readonly LIB_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

source "$LIB_DIR/log.sh"

# Halt with a clear message if a required external command is missing.
require_cmd() {
    local cmd="$1"
    if ! command -v "$cmd" >/dev/null 2>&1; then
        log_fail "Required command not found: $cmd"
        exit 127
    fi
}

# True on WSL: Windows interop is registered with binfmt_misc.
is_wsl() {
    [[ -e /proc/sys/fs/binfmt_misc/WSLInterop ]]
}

# Print the tag of the latest GitHub release of <owner>/<repository>.
latest_tag() {
    curl -fsSL "https://api.github.com/repos/$1/releases/latest" | grep -oP '"tag_name":\s*"\K[^"]+'
}

# Run a command quietly; on failure replay its captured output to stderr.
run_quiet() {
    local out rc=0
    out="$(mktemp)"
    "$@" >"$out" 2>&1 || rc=$?
    if ((rc != 0)); then
        cat "$out" >&2
    fi
    rm -f "$out"
    return "$rc"
}

source "$LIB_DIR/pkg.sh"
