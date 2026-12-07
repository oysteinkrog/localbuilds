# Tailscale client from the upstream static release (pkgs.tailscale.com), packaged as
# tailscale-bin-local. It replaces the Arch tailscale package while Arch lags behind
# upstream: Android 1.106 clients need 1.106 peers on Headscale (see README.md).
#
# Move it with `localbuild bump tailscale-bin <version>`: lb_pin_hash downloads the release
# file, checks the upstream SHA256 and prints its SHA512.

UPSTREAM=https://github.com/tailscale/tailscale
MODE=binary
KIND=pkg
PIN=1.106.4
SHA512=88dbc5a2252d6534d4d7e37874395296162cfa5263d7cedcda16bca0405094084849466ebdcba3f9ae73364b9022f9c7c2f2a1741841cec1f480a61c7da2e399

lb_pin_hash() {
    local d f="tailscale_$1_amd64.tgz" want
    d=$(mktemp -d -p /var/tmp) || return 1
    (cd "$d" && curl -fsSLO "https://pkgs.tailscale.com/stable/$f" &&
        want=$(curl -fsSL "https://pkgs.tailscale.com/stable/$f.sha256") &&
        [[ $(sha256sum "$f" | cut -d' ' -f1) == "$want" ]] &&
        sha512sum "$f" | cut -d' ' -f1)
    rm -r -- "$d"
}

lb_check() {
    pacman -Q tailscale-bin-local >/dev/null 2>&1 || warn "tailscale-bin: tailscale-bin-local is not installed"
    local repo
    repo=$(pacman -Si tailscale 2>/dev/null | awk '/^Version/ {print $3; exit}')
    if [[ -n $repo ]] && [[ $(vercmp "${repo%-*}" "$PIN") -ge 0 ]]; then
        warn "tailscale-bin: Arch now ships tailscale $repo (pin $PIN); go back to the repo package"
    fi
}
