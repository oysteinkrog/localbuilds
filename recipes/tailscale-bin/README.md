Tailscale client, the upstream static release packaged for pacman as `tailscale-bin-local`. Replaces the Arch `tailscale` package.

Why: Arch shipped 1.104.7 when the Tailscale Android app moved to 1.106. An Android 1.106 client
on Headscale sent no WireGuard handshake to older peers (headscale issue #3805), so the Linux
machines run the same upstream release as the phone. Unpatched (`MODE=binary`). Go back to the
Arch package (`pacman -S tailscale`) once Arch ships the same or a newer version; `localbuild
check` warns when it does.

Upstream: https://github.com/tailscale/tailscale, releases from https://pkgs.tailscale.com/stable/
