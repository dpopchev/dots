#!/usr/bin/env bash
# Mounts in waybar: USB sticks and network shares, whether they are busy, and a menu to open, unmount or eject them.
#
# Usage: mounts.sh status   print a waybar JSON line every 2s (custom/mounts exec)
#        mounts.sh menu     one list of every open / unmount / eject action (custom/mounts click)
#
# A stick is a filesystem udisks mounted under /run/media/$USER (udiskie
# mounts on plug), or one on a hotplug disk not mounted yet. A share is a
# kernel NFS or SMB mount (fstab, mount -t), or one Thunar mounted through
# gvfs (smb://, sftp://). Busy means a stick's I/O moved in the last 2s or is
# in flight; the processes holding files open are listed, since a running
# copy is one of them and they make unmount fail. Eject unmounts (which
# writes out the cached data and waits for it), then powers the disk off,
# then says it is safe to remove. Calls that touch a share run under a
# timeout, so a server that went away cannot freeze the bar.
set -Eeuo pipefail

readonly MEDIA="/run/media/$USER/"
readonly PERIOD=2
readonly ICON_USB=$'\uf287'
readonly ICON_NET=$'\uf233'
readonly ICON_IO=$'\uf021'
readonly ICON_FLUSH=$'\uf0ee'
readonly FLUSHING="${XDG_RUNTIME_DIR:-/tmp}/mounts-flushing"
readonly US=$'\x1f'

# One line per mount: kind (usb, net, gvfs), label, detail (a stick's size,
# a share's source), target (mount point or URI; empty when not mounted),
# device, disk, disk type -- separated by the unit separator, so empty
# fields survive read.
mounts() {
    lsblk -J --tree -p -o PATH,LABEL,FSTYPE,SIZE,MOUNTPOINT,HOTPLUG,RM,TYPE |
        jq -r --arg media "$MEDIA" '
            .blockdevices[] as $d
            | ([$d] + ($d.children // []))[]
            | select(.fstype != null and .fstype != "swap" and .fstype != "crypto_LUKS")
            | select(((.mountpoint // "") | startswith($media))
                or (.mountpoint == null and ($d.hotplug or $d.rm) and $d.type != "loop"))
            | ["usb", (.label // (.path | split("/") | last)), .size,
               (.mountpoint // ""), .path, $d.path, $d.type]
            | join("\u001f")'
    { findmnt -J -t nfs,nfs4,cifs,smb3 -o TARGET,SOURCE || true; } |
        jq -r '.filesystems[]?
            | ["net", (.source | rtrimstr("/") | split("/") | last), .source, .target, "", "", ""]
            | join("\u001f")'
    # gio lists "Mount(0): data on nas -> smb://nas/data/"; file:// ones are the sticks again.
    { timeout 2 gio mount -l 2>/dev/null || true; } |
        sed -nE "s|^ *Mount\([0-9]+\): (.*) -> ([a-z0-9+.-]+://.*)$|gvfs${US}\1${US}\2${US}\2${US}${US}${US}|p" |
        { grep -v "${US}file://" || true; }
}

# Processes with a file or working directory on the mount, as "name (pid)".
holders() {
    local pids
    pids="$(timeout 2 fuser -m "$1" 2>/dev/null | xargs)" || true
    [[ -n "$pids" ]] || return 0
    # shellcheck disable=SC2086 # one argument per pid
    ps -o comm=,pid= -p ${pids// /,} | awk '{printf "%s%s (%s)", (NR > 1 ? ", " : ""), $1, $2}'
}

# Sectors read plus written so far on a disk, and the requests in flight.
disk_io() {
    local name stat reads writes
    name="$(basename "$1")"
    # A disk that went away or a partition path has no stat: read it as no I/O.
    read -ra stat <"/sys/block/$name/stat" 2>/dev/null || stat=()
    read -r reads writes <"/sys/block/$name/inflight" 2>/dev/null || { reads=0; writes=0; }
    echo "$((${stat[2]:-0} + ${stat[6]:-0})) $((${reads:-0} + ${writes:-0}))"
}

# "label" for one mount, the count for more.
label_or_count() {
    if (($1 == 1)); then echo "$2"; else echo "$1"; fi
}

# One tick of the status loop: prints one waybar JSON line. Every call that
# can fail ends the pass with return 1, since set -e is off in a function
# called on the left of ||.
status_pass() {
    local kind label detail target dev disk dtype
    local tooltip="" class="" busy_rate=0 usb_count=0 usb_label="" net_count=0 net_label="" flushing=0
    local -A seen=()
    while IFS="$US" read -r kind label detail target dev disk dtype; do
        local line="$label ($detail)"
        if [[ "$kind" == usb ]]; then
            usb_count=$((usb_count + 1))
            usb_label="$label"
        else
            net_count=$((net_count + 1))
            net_label="$label"
            [[ "$kind" == gvfs ]] || line+=" on $target"
        fi
        if [[ -z "$target" ]]; then
            line+=": plugged in, not mounted"
            [[ -n "$class" ]] || class="unmounted"
        else
            [[ "$class" == busy ]] || class="mounted"
            if [[ "$kind" == usb ]]; then
                line+=", $(df -h --output=avail "$target" | tail -1 | xargs) free"
                if [[ -z "${seen[$disk]:-}" ]]; then
                    seen[$disk]=1
                    local sectors inflight rate=0
                    read -r sectors inflight < <(disk_io "$disk")
                    if [[ -n "${last_sectors[$disk]:-}" ]]; then
                        rate=$(((sectors - last_sectors[$disk]) * 512 / PERIOD))
                    fi
                    last_sectors[$disk]=$sectors
                    if ((rate > 0 || inflight > 0)); then
                        class="busy"
                        busy_rate=$((busy_rate + rate))
                        line+=", busy $(numfmt --to=iec --suffix=B/s "$rate")"
                    fi
                fi
            fi
            if [[ "$kind" != gvfs ]]; then
                local open
                open="$(holders "$target")" || return 1
                [[ -z "$open" ]] || line+=", open by $open"
            fi
        fi
        # The menu leaves a marker named for the disk while it writes out.
        if [[ "$kind" == usb && -e "$FLUSHING/$(basename "$disk")" ]]; then
            flushing=1
            line+=", writing out, do not pull"
        fi
        tooltip+="${tooltip:+$'\n'}$line"
    done < <(mounts)

    local -a parts=()
    if ((usb_count > 0)); then
        local part
        part="$ICON_USB $(label_or_count "$usb_count" "$usb_label")"
        [[ "$class" != busy ]] || part+=" $ICON_IO $(numfmt --to=iec --suffix=B/s "$busy_rate")"
        ((flushing == 0)) || part+=" $ICON_FLUSH"
        parts+=("$part")
    fi
    ((net_count == 0)) || parts+=("$ICON_NET $(label_or_count "$net_count" "$net_label")")
    ((flushing == 0)) || class="flushing"
    local text="${parts[*]}"
    [[ -z "$text" ]] || tooltip+=$'\n'"click: open, unmount, eject"
    jq -nc --arg text "$text" --arg tooltip "$tooltip" --arg class "$class" \
        'def pango: gsub("&"; "&amp;") | gsub("<"; "&lt;") | gsub(">"; "&gt;");
         {text: ($text | pango), tooltip: ($tooltip | pango), class: $class}'
}

status() {
    local -A last_sectors=()
    while true; do
        status_pass || echo "mounts.sh: status pass failed, retrying in ${PERIOD}s" >&2
        sleep "$PERIOD"
    done
}

open_folder() {
    setsid -f thunar "$1" >/dev/null 2>&1
}

# Unmount a stick's filesystem through gio first: gio warns the file managers
# showing it, so Thunar leaves the folder instead of failing to reread it;
# udisksctl is the fallback and gives the error.
unmount_dev() {
    gio mount -u "$2" >/dev/null 2>&1 || { udisksctl unmount -b "$1" >/dev/null; } 2>&1
}

# Unmount every mounted filesystem of a disk; prints the error and fails on the first that will not go.
unmount_disk() {
    local part mounted
    while read -r part mounted; do
        [[ -n "$mounted" ]] || continue
        unmount_dev "$part" "$mounted" || return 1
    done < <(lsblk -lnp -o PATH,MOUNTPOINT "$1")
}

# Unmount one mount of any kind; prints the error and fails when it will not go.
unmount_one() {
    local kind="$1" target="$2" dev="$3"
    case "$kind" in
        usb) unmount_dev "$dev" "$target" ;;
        gvfs) { timeout 10 gio mount -u "$target" >/dev/null; } 2>&1 ;;
        # A share mounted by root (fstab without "user") needs pkexec.
        net) umount "$target" 2>/dev/null || { pkexec umount "$target" >/dev/null; } 2>&1 ;;
    esac
}

menu() {
    local -a rows=()
    mapfile -t rows < <(mounts)
    if ((${#rows[@]} == 0)); then
        rofi -e "No USB stick or network share mounted."
        return 0
    fi

    # One flat list: texts[n] is shown, acts[n] is its action, idx[n] the mounts row it acts on.
    local kind label detail target dev disk dtype note
    local -a texts=() acts=() idx=() disks=()
    local -A count=() first=()
    local i
    for i in "${!rows[@]}"; do
        IFS="$US" read -r kind label detail target dev disk dtype <<<"${rows[$i]}"
        if [[ -z "$target" ]]; then
            texts+=("$label: mount and open")
            acts+=(mount)
            idx+=("$i")
        else
            texts+=("$label: open" "$label: unmount")
            acts+=(open unmount)
            idx+=("$i" "$i")
        fi
        if [[ "$kind" == usb ]]; then
            [[ -n "${count[$disk]:-}" ]] || { disks+=("$disk"); first[$disk]="$i"; }
            count[$disk]=$((${count[$disk]:-0} + 1))
        fi
    done
    local noun
    for disk in "${disks[@]}"; do
        noun=partitions
        ((count[$disk] > 1)) || noun=partition
        texts+=("Eject $disk (${count[$disk]} $noun)")
        acts+=(eject)
        idx+=("${first[$disk]}")
    done

    local pick act
    pick="$(printf '%s\n' "${texts[@]}" | rofi -dmenu -i -format i -p mounts)" || return 0
    act="${acts[$pick]}"
    IFS="$US" read -r kind label detail target dev disk dtype <<<"${rows[${idx[$pick]}]}"

    # Processes holding files on what an unmount or an eject takes away.
    local open="" row r_target r_disk
    if [[ "$act" == unmount && "$kind" != gvfs ]]; then
        open="$(holders "$target")"
    elif [[ "$act" == eject ]]; then
        label="$disk"
        for row in "${rows[@]}"; do
            IFS="$US" read -r _ _ _ r_target _ r_disk _ <<<"$row"
            [[ "$r_disk" == "$disk" && -n "$r_target" ]] || continue
            open+="$(holders "$r_target")"
        done
    fi
    if [[ -n "$open" ]]; then
        rofi -e "$label is in use by $open. Close them, then try again."
        return 0
    fi

    # The flushing marker lives for the unmount or eject; every return removes it.
    local marker=""
    trap 'rm -f -- "$marker"' RETURN
    local choice err
    case "$act" in
        open) choice=Open ;;
        mount) choice="Mount and open" ;;
        unmount) choice=Unmount ;;
        eject) choice=Eject ;;
    esac
    case "$choice" in
        Open) open_folder "$target" ;;
        "Mount and open")
            if ! err="$(udisksctl mount -b "$dev" 2>&1)"; then
                rofi -e "Could not mount $label: $err"
                return 0
            fi
            open_folder "$(lsblk -no MOUNTPOINT "$dev")"
            ;;
        Unmount)
            note="$(notify-send -p -t 0 "$label" "Writing out cached data...")"
            if [[ "$kind" == usb ]]; then
                marker="$FLUSHING/$(basename "$disk")"
                mkdir -p "$FLUSHING" && : >"$marker"
            fi
            if ! err="$(unmount_one "$kind" "$target" "$dev")"; then
                notify-send -r "$note" "$label" "Could not unmount: $err"
                rofi -e "Could not unmount $label: $err"
                return 0
            fi
            if [[ "$kind" == usb ]]; then
                notify-send -r "$note" "$label" "Unmounted; eject it before you pull it out."
            else
                notify-send -r "$note" "$label" "Unmounted."
            fi
            ;;
        Eject)
            note="$(notify-send -p -t 0 "$label" "Writing out cached data...")"
            marker="$FLUSHING/$(basename "$disk")"
            mkdir -p "$FLUSHING" && : >"$marker"
            if ! err="$(unmount_disk "$disk")"; then
                notify-send -r "$note" "$label" "Could not unmount: $err"
                rofi -e "Could not unmount $label: $err"
                return 0
            fi
            # A loop device (a disk image) has no power to cut; detach it instead.
            if [[ "$dtype" == loop ]]; then
                err="$(udisksctl loop-delete -b "$disk" 2>&1)"
            else
                err="$(udisksctl power-off -b "$disk" 2>&1)"
            fi || {
                notify-send -r "$note" "$label" "Unmounted, but could not power it off: $err"
                rofi -e "Unmounted $label, but could not power it off: $err"
                return 0
            }
            notify-send -r "$note" -u normal "$label" "Safe to remove."
            ;;
    esac
}

case "${1:-}" in
    status) status ;;
    menu) menu ;;
    *)
        echo "usage: $0 status|menu" >&2
        exit 2
        ;;
esac
