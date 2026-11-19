#!/usr/bin/env bash
#
# Leveled, colored log lines on stderr: [info] [warn] [done] [fail].
if [[ -n "${LOG_SH_LOADED:-}" ]]; then return 0; fi
readonly LOG_SH_LOADED=1

if [[ -t 2 && -z "${NO_COLOR:-}" ]]; then
    readonly LOG_C_RESET=$'\033[0m'
    readonly LOG_C_INFO=$'\033[1;36m'
    readonly LOG_C_WARN=$'\033[1;33m'
    readonly LOG_C_DONE=$'\033[1;32m'
    readonly LOG_C_FAIL=$'\033[1;31m'
else
    readonly LOG_C_RESET=''
    readonly LOG_C_INFO=''
    readonly LOG_C_WARN=''
    readonly LOG_C_DONE=''
    readonly LOG_C_FAIL=''
fi

_log() {
    local msg="${1:-}"
    local status="${2:-info}"
    local color="${3:-}"
    printf '%b[%-4s]%b %s\n' "$color" "$status" "$LOG_C_RESET" "$msg" >&2
}

log_info() { _log "$*" "info" "$LOG_C_INFO"; }
log_warn() { _log "$*" "warn" "$LOG_C_WARN"; }
log_done() { _log "$*" "done" "$LOG_C_DONE"; }
log_fail() { _log "$*" "fail" "$LOG_C_FAIL"; }
