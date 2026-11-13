voxtype push-to-talk dictation with CUDA ONNX engines, engine_isolation and a live preview overlay, as the pacman package voxtype-cuda-local.

## Why

- The AUR package `voxtype-bin` ships a CUDA build, but `voxtype setup gpu` refuses to
  enable it on CPUs without AVX-512. The binary itself runs fine on AVX2; the check is the
  only blocker.
- Upstream unloads ONNX models after each transcription (`on_demand_loading`), but the
  daemon keeps the CUDA context, cuDNN, cuBLAS and ONNX Runtime arenas: about 825 MB of
  RSS after one Cohere run, against 25 MB before. The fork adds `engine_isolation = true`,
  which runs ONNX engines in a `transcribe-worker` process that exits after each
  transcription, as `[whisper] gpu_isolation` already does for Whisper.
- Live preview, modelled on Claude Code's dictation: `live_preview_model` makes that
  worker stream a Parakeet transcript to the OSD while you speak, and the engine model
  (Cohere) types the final text once on release.

## Layout

- Binaries: `/usr/lib/voxtype-local/{voxtype,voxtype-osd,voxtype-osd-gtk4,voxtype-osd-vo}`.
  The daemon starts the `voxtype-osd` next to its own executable, so the patched overlay
  ships here. `voxtype-osd-vo` links `libxkbcommon` for keyboard edits in the popup, so the
  package depends on it.
  Beside them are symlinks to the ONNX Runtime CUDA 13
  libraries that `voxtype-bin` installs in `/usr/lib/voxtype/cuda-13/`.
- The systemd user unit runs this binary directly, so `voxtype setup` resetting
  `/usr/bin/voxtype` does not change the daemon.

## TensorRT variant

`localbuild build voxtype@tensorrt` makes `voxtype-tensorrt-local`: the cuda build plus the
`cohere-tensorrt` feature. It still uses CUDA until the config says otherwise:

```toml
[onnx]
gpu_provider = "tensorrt"
```

- voxtype-bin's ONNX Runtime has no TensorRT provider, so this variant bundles Microsoft's
  `onnxruntime-linux-x64-gpu_cuda13-1.24.4.tgz` (sha256 checked in the PKGBUILD) into
  `/usr/lib/voxtype-local/` instead of the symlinks. `build()` downloads it into the
  recipe's `sources/` cache, because fork builds run makepkg with `--noextract`.
- TensorRT itself is not in the package. ONNX Runtime 1.24 needs TensorRT 10 for CUDA 13
  (`libnvinfer.so.10`, `libnvonnxparser.so.10`, `libnvinfer_plugin.so.10`, and the
  builder resource for the card). Arch's `tensorrt` is 11.x and does not load. Point the
  service at a TensorRT 10 folder with a local drop-in, which is machine config, not
  package content:

  ```ini
  # ~/.config/systemd/user/voxtype.service.d/tensorrt.conf
  [Service]
  Environment=LD_LIBRARY_PATH=<folder with libnvinfer.so.10>
  ```

- Without `libnvinfer.so.10`, or when TensorRT fails to build an engine, voxtype logs why
  and uses CUDA. A failed build leaves a `FAILED` file in the model's engine folder under
  `~/.cache/voxtype/tensorrt`, so later starts skip TensorRT for that model.
- Measured on 2026-11-13: `cohere-transcribe-q4f16` gains nothing. Its encoder's 434
  matrix multiplies are int4 `MatMulNBits` nodes and its 48 attention blocks are
  `MultiHeadAttention`, both ONNX Runtime contrib ops that TensorRT cannot parse, and
  ONNX Runtime 1.24.4 then refuses the graph (an unshaped subgraph input). See the
  voxtype fork's `docs/CONFIGURATION.md` `[onnx]` section.

## ONNX Runtime 1.29 variant

`localbuild build voxtype@ort129` makes `voxtype-cuda-ort129-local`: the cuda build with
Microsoft's `onnxruntime-linux-x64-gpu_cuda13-1.29.1.tgz` bundled in
`/usr/lib/voxtype-local/` (sha256 checked in the PKGBUILD, downloaded by `build()` like the
tensorrt variant). ONNX Runtime 1.29 is the first release whose CUDA GroupQueryAttention
kernel takes the `attention_bias` input of Cohere's decoder, so this build can run the
decoder on the GPU:

```toml
[cohere]
decoder_gpu = true
```

The default stays `false` (decoder on the CPU, as in the cuda variant). Measured on
2026-11-13, RTX 3060 Ti, `cohere-transcribe-q4f16`, model loaded:

| Clip | 1.24.4, decoder on CPU | 1.29.1, decoder on CPU | 1.29.1, decoder on GPU |
|---|---|---|---|
| 20 s | 1.8 to 2.9 s, 2210 MiB | 1.6 to 1.9 s, 2210 MiB | 0.94 to 1.03 s, 2368 to 2400 MiB |
| 89 s | 8.1 to 10.8 s, 2210 MiB | 9.3 to 9.7 s, 2210 MiB | 1.9 to 2.4 s, 2528 MiB |

The text was the same in every run. The GPU decoder holds 160 to 320 MiB more GPU memory,
growing with the clip length. With ONNX Runtime 1.24.4 and `decoder_gpu = true`, the first
decoder step fails and voxtype moves the decoder back to the CPU.

## CPU target

The package is built for x86-64-v3 (AVX2, FMA, BMI2), not for the build host's CPU:
the PKGBUILD sets `RUSTFLAGS` itself, because a `makepkg.conf.d/rust.conf` with
`target-cpu=native` would tie the binary to the machine that built it. One build then
installs on every machine with an x86-64-v3 CPU (Intel Haswell and newer, AMD Zen and
newer). Check with `objdump -d /usr/lib/voxtype-local/voxtype | grep -c zmm`, which
should print 0. ONNX Runtime is a separate library and picks its own CPU code at run
time.

## Live preview model

The preview runs `parakeet-unified-en-0.6b` on the CPU. The fp32 download is 2.4 GB and
pushed a recording's worker RSS to 4.2 GB, so the config points at an int8 copy (881 MB,
peak RSS 2.7 GB, about 2.0 GB held while recording). Make it once per machine after
`voxtype setup --download --model parakeet-unified-en-0.6b`:

```sh
M=~/.local/share/voxtype/models
heavy-build uv run --no-project --with onnxruntime --with onnx python -I \
    quantize-parakeet-unified.py $M/parakeet-unified-en-0.6b $M/parakeet-unified-en-0.6b-int8
```

It takes about 20 s and peaks at 5.6 GB RSS.

## Fork branch

`voxtype-onnx-isolation` on oysteinkrog/voxtype: upstream tag v1.1.1 plus three commits.

| Commit | What |
|---|---|
| Add engine_isolation | Run ONNX engines in a short-lived transcribe-worker subprocess |
| Live preview | Stream Parakeet text to the OSD, type the engine model's final on release |
| Live preview: join chunk text | Fix the running text and the streaming context sizes |
| Live worker: keep it through a cancel | A cancel no longer kills the worker, so its CUDA context stays; CUDA EP uses HEURISTIC conv search and kSameAsRequested, with one warm-up run at load |

The build needs the `openssl-3` package: openssl-sys 0.9 (in ort-sys's build script)
rejects OpenSSL 4, so the PKGBUILD points it at `/usr/lib/openssl-3`.

When moving to a new upstream tag, rebase the commits and check that the ORT version in
`voxtype-bin` still matches the symlinks in the PKGBUILD.
