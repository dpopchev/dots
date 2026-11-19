function open --description 'Open file in default application (wsl-open on WSL)'
    # Overrides fish's stock open (embedded in the binary, so it cannot be called from here).
    if not set -q argv[1]
        echo "open: Expected at least 1 args, got only 0" >&2
        return 1
    end

    if test -e /proc/sys/fs/binfmt_misc/WSLInterop; and type -q wsl-open
        wsl-open $argv
    else if type -q -f xdg-open
        for i in $argv
            xdg-open $i
        end
    else
        echo 'No open utility found. Try installing "xdg-open" or "xdg-utils".' >&2
        return 1
    end
end
