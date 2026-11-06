# llama.cpp v0.9.0 with CUDA, unpatched, as the pacman package llama.cpp-local

Used to run small GGUF models offline, for example a transcript cleanup model in a
speech-to-text trial. Installs the `llama-*` tools to `/usr/bin` and the shared
libraries to `/usr/lib/llama.cpp-local`, which the tools find through an rpath.

- Pin: tag v0.9.0 (`cd959bae`), the first release with LFM3 support (PR 31252).
- CUDA architectures: sm_86 and sm_120. Add one in `PKGBUILD` for another GPU.
- No patches. To move to a newer release: `localbuild bump llama-cpp <commit>`.
