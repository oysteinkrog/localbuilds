# llama.cpp v0.9.0 with CUDA (sm_86 and sm_120), as the pacman package llama.cpp-local.
# Unpatched upstream: patches mode with an empty series. v0.9.0 is the first release with
# LFM3 support (ggml-org/llama.cpp PR 31252, merged 2026-10-27).

UPSTREAM=https://github.com/ggml-org/llama.cpp.git
MODE=patches
KIND=pkg
PIN=cd959bae99ff4bed22bef2604f45241c09bbb8c8

lb_pkgver() {
    echo "0.9.0.g${LB_COMMIT:0:10}"
}

lb_system_inputs() {
    pacman -Q cuda 2>/dev/null
}
