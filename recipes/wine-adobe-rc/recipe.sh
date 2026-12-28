# Wine release candidate with the fixes Adobe apps (Lightroom Classic, Photoshop) need, built in
# full from source.
#
# wine-adobe copies the system Wine and replaces only the modules the branch changes, so it must
# match the distro package. A release candidate has no package, so this recipe builds and
# installs all of Wine (64-bit, with the new WoW64 mode for 32-bit programs). Installs to
# ~/.local/share/adobe-wine-rc/<build id>, with `current` pointing at the one in use.
#
# The changes are commits on branch adobe/wine-12.0-rc3 of oysteinkrog/wine, the same commits
# as wine-adobe.

UPSTREAM=https://gitlab.winehq.org/wine/wine.git
FORK=https://github.com/oysteinkrog/wine.git
MODE=fork
KIND=tree
SRC=$HOME/src/wine
BASE=wine-12.0-rc3
PIN=dd98749aa7f73bbb7bb9a8261ca22a8214ec1399

lb_install_root() { echo "$HOME/.local/share/adobe-wine-rc"; }

lb_build() {
    mkdir -p build
    if [ ! -f build/Makefile ]; then
        # The same archs as Arch's wine package: 64-bit plus i386 PE code for WoW64.
        (cd build && ../src/configure --prefix=/ --enable-archs=x86_64,i386 --disable-tests --without-wayland)
    fi
    make -C build -j"${JOB_CORES:-$(nproc)}"
    rm -rf out/bin out/lib out/share
    make -C build install DESTDIR="$LB_WORK/out" >/dev/null
    return 0
}
