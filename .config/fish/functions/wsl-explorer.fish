function wsl-explorer --description "Open a directory in Windows Explorer, like cd: none = current, relative or absolute"
    # Inactive outside WSL: kept so the same config serves a WSL machine.
    if not test -e /proc/sys/fs/binfmt_misc/WSLInterop
        echo "wsl-explorer: inactive, this is not a WSL machine" >&2
        return 1
    end

    if test (count $argv) -gt 1
        echo "usage: wsl-explorer [DIR]" >&2
        return 2
    end

    set -l dir .
    set -q argv[1]; and set dir $argv[1]
    set dir (path resolve -- $dir)
    if not test -d "$dir"
        echo "wsl-explorer: not a directory: $argv[1]" >&2
        return 1
    end

    # explorer.exe takes a Windows path (\\wsl.localhost\... or C:\...) and
    # exits 1 even on success, so its status is ignored.
    explorer.exe (wslpath -w $dir)
    return 0
end
