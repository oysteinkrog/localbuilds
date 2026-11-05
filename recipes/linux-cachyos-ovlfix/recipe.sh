# CachyOS linux-cachyos 7.3.1-1 with the mainline overlayfs fix for an endless loop in
# take_dentry_name_snapshot() during RCU walk, as the pacman packages
# linux-cachyos-ovlfix, linux-cachyos-ovlfix-headers and linux-cachyos-ovlfix-nvidia-open.
# It installs beside linux-cachyos, so the CachyOS kernel stays as a fallback boot entry.
# Drop this recipe once a linux-cachyos release has mainline commits 0b691c3c59a5 and
# 51628610f918.
#
# The source is the CachyOS kernel tree at the tag the CachyOS 7.3.1-1 package was
# built from. The release tarball cachyos-7.3.1-1.tar.gz matches this tag's tree
# (checked 2026-11-05 with diff -r). ~/src/linux-cachyos-ovlfix is a shallow clone of
# that tag (git clone --depth 1 --branch cachyos-7.3.1-1), since the full history is
# several GB.

UPSTREAM=https://github.com/CachyOS/linux.git
MODE=patches
KIND=pkg
PIN=cachyos-7.3.1-1

lb_pkgver() {
    echo "7.3.1"
}

lb_system_inputs() {
    pacman -Q clang llvm lld pahole nvidia-utils 2>/dev/null
}

lb_check() {
    local v
    v=$(pacman -Q linux-cachyos 2>/dev/null | cut -d' ' -f2)
    [ "$v" = "7.3.1-1" ] || warn "linux-cachyos-ovlfix: linux-cachyos is now $v; check whether it has the overlayfs fixes and drop this recipe"
    v=$(pacman -Q nvidia-utils 2>/dev/null | cut -d' ' -f2)
    [[ $v == 615.78.08-* ]] || warn "linux-cachyos-ovlfix: nvidia-utils is now $v; the -nvidia-open package is built for 615.78.08"
}
