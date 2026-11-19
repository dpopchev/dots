function __format_duration --argument-names ms
    # Human-readable elapsed time from a millisecond count (fish's $CMD_DURATION).
    # <1m -> "S.Ss", <1h -> "MmSs", else "HhMm". math -s0 truncates to integer.
    set -l s (math -s0 "$ms / 1000")
    if test $s -ge 3600
        printf '%dh%dm' (math -s0 "$s / 3600") (math -s0 "$s % 3600 / 60")
    else if test $s -ge 60
        printf '%dm%ds' (math -s0 "$s / 60") (math -s0 "$s % 60")
    else
        printf '%.1fs' (math -s1 "$ms / 1000")
    end
end
