#!/usr/bin/env bash
# Breakdowns behind the waybar metrics (disk, cpu, mem) in a floating terminal.
#
# Usage: sysinfo.sh disk|cpu|mem          open the floating window (waybar clicks)
#        sysinfo.sh --print disk|cpu|mem  print the breakdown (what the window runs)
# CPU and memory are grouped by command, so an app made of many processes is one
# row with its process count.
set -Eeuo pipefail

if [[ "${1:-}" != --print ]]; then
    exec alacritty --class sway-info -e bash -c '"$0" --print "$1" | less -R' "$0" "${1:-cpu}"
fi

title() { printf '\033[1;33m%s\033[0m\n' "$*"; }

# Rows "cpu% mem% rss_kib program [args...]" on stdin -> table grouped by the
# program's file name (not comm, which is cut at 15 characters and differs per
# firefox content process), sorted by output field $1. Kernel threads are one row.
group() {
    awk '
        {
            c = $4
            if (c ~ /^\[/) c = "[kernel]"
            else sub(/.*\//, "", c)
            n[c]++; cpu[c] += $1; mem[c] += $2; rss[c] += $3
        }
        END {
            for (c in n) printf "%-24s %5d %7.1f %7.1f %9.0f\n", c, n[c], cpu[c], mem[c], rss[c] / 1024
        }' | sort -k"$1" -rn | head -15 |
        { printf '%-24s %5s %7s %7s %9s\n' COMMAND PROCS CPU% MEM% MEM_MIB; cat; }
}

case "${2:-}" in
    disk)
        title "Filesystems"
        df -h --output=target,size,used,avail,pcent -x tmpfs -x devtmpfs -x efivarfs -x squashfs
        echo
        title "Home ($HOME), largest first"
        du -xh --max-depth=1 "$HOME" 2>/dev/null | sort -rh | head -15
        echo
        title "System folders (the part readable without root)"
        du -xsh /usr /var /opt /tmp 2>/dev/null | sort -rh
        ;;
    cpu)
        title "$(nproc) CPUs, load $(cut -d' ' -f1-3 /proc/loadavg), $(ps -e --no-headers | wc -l) processes"
        echo
        title "Top by CPU now (0.5s sample), grouped by command"
        # The second top iteration measures the last 0.5s; the first is since
        # boot. -c: full command lines; -e m: RES in MiB.
        top -b -c -e m -n 2 -d 0.5 -w 512 |
            awk '/^top -/ { it++; f = 0 }
                 it == 2 && f { $1 = $9 " " $10 " " $6 * 1024; $2 = $3 = $4 = $5 = $6 = $7 = $8 = $9 = $10 = $11 = ""; print }
                 it == 2 && /^ *PID/ { f = 1 }' |
            group 3
        ;;
    mem)
        title "Memory"
        free -h
        echo
        title "Top by memory, grouped by command"
        ps -eo %cpu=,%mem=,rss=,args= | group 5
        ;;
    *)
        echo "usage: sysinfo.sh disk|cpu|mem" >&2
        exit 2
        ;;
esac
