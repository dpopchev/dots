# xdpkg: detect the backend package manager and register quick abbreviations
# at shell startup. These live in conf.d (not the function file) so they exist
# on a fresh shell without first having to invoke `xdpkg`.

# Interactive only: `fish -c` from nvim, tmux popups and scripts skip this.
status is-interactive || exit
# test -x on fixed paths, not `type -q`: a PATH miss walks the /mnt/c 9P
# entries on WSL and costs about a second each.
set -g PKG_MANAGER unknown
for pair in dnf:dnf apt-get:apt pacman:pacman zypper:zypper
    set -l c (string split : -- $pair)
    if test -x /usr/bin/$c[1]
        set -g PKG_MANAGER $c[2]
        break
    end
end

abbr -a xi  "xdpkg install"
abbr -a xr  "xdpkg remove"
abbr -a xrd "xdpkg remove-deep"
abbr -a xs  "xdpkg search"
abbr -a xp  "xdpkg provides"
abbr -a xu  "xdpkg update"
abbr -a xup "xdpkg upgrade"
abbr -a xc  "xdpkg clean"
abbr -a xcd "xdpkg clean-deep"
