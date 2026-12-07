Tailscale client, the upstream static release packaged for pacman as `tailscale-bin-local`. Replaces the Arch `tailscale` package.

Why: Arch shipped 1.104.7 when the Tailscale Android app moved to 1.106, and the machines should
run the latest release. Unpatched (`MODE=binary`).

Needs Headscale 0.29.8 or newer as the control server. Older Headscale sends each peer the
receiving node's own capability version (fixed in headscale PR #3724, issue #3805). A 1.106 node
then sends a hybrid post-quantum handshake to 1.104 peers, which cannot answer: on 2026-12-07 a
1.106 desktop on Headscale 0.29.6 lost WireGuard traffic to every peer. Go back to the
Arch package (`pacman -S tailscale`) once Arch ships the same or a newer version; `localbuild
check` warns when it does.

Upstream: https://github.com/tailscale/tailscale, releases from https://pkgs.tailscale.com/stable/
