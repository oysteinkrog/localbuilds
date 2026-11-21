# CachyOS linux-cachyos 7.3.1-1 kernel with the mainline overlayfs RCU-walk fix, as the separate kernel package linux-cachyos-ovlfix.

## Why

On 2026-11-05 the desktop hung. The kernel log showed RCU stalls with
`take_dentry_name_snapshot()` called from `ovl_revalidate_real()`. The trigger was the
Backblaze file scan (`bzfilelist.exe` under Wine) walking an overlay mounted over CIFS.
In RCU walk, overlayfs holds no reference on the real dentry. When that dentry dies,
the refcount of its external name stays at zero and `take_dentry_name_snapshot()`
retries for ever. Mainline fixed this in two steps; 7.3.1 has neither.

## What it builds

- `linux-cachyos-ovlfix`, `linux-cachyos-ovlfix-headers` and
  `linux-cachyos-ovlfix-nvidia-open` (NVIDIA 615.78.08), with `uname -r`
  `7.3.1-1-cachyos-ovlfix`. They install beside `linux-cachyos`, which stays bootable.
- The kernel config is the running CachyOS 7.3.1-1 kernel's `/proc/config.gz`
  (`config`). The PKGBUILD fails if `olddefconfig` changes anything but toolchain
  version lines. On 2026-11-05 the only such change was `CONFIG_RUST_IS_AVAILABLE`
  (no `bindgen` installed), which has no effect because `CONFIG_RUST` is off.
- No AutoFDO or Propeller profile. CachyOS builds its repo kernel with profiles from its
  own CI that are not published with the PKGBUILD.

## Installing

`localbuild install` installs only the first package file, so install the three packages
with one `pacman -U` from the build's `out/` folder:

```sh
d=$(readlink -f ~/.cache/build/linux-cachyos-ovlfix/latest)/out
sudo pacman -U "$d"/linux-cachyos-ovlfix-7.3.1-1-x86_64.pkg.tar.zst \
  "$d"/linux-cachyos-ovlfix-headers-7.3.1-1-x86_64.pkg.tar.zst \
  "$d"/linux-cachyos-ovlfix-nvidia-open-7.3.1-1-x86_64.pkg.tar.zst
```

The mkinitcpio and Limine pacman hooks then build the initramfs and add a
`linux-cachyos-ovlfix` entry under CachyOS in `/boot/limine.conf`. Nothing else in the
boot setup needs to change. Pick the entry once in the Limine menu;
`remember_last_entry: yes` keeps it. Check with `uname -r`
(`7.3.1-1-cachyos-ovlfix`) and `lsmod | grep nvidia`.

To remove it: `sudo pacman -R linux-cachyos-ovlfix-nvidia-open
linux-cachyos-ovlfix-headers linux-cachyos-ovlfix`. The hooks remove the Limine entry.

## Patches

| Patch | What | Upstream-Status |
|---|---|---|
| 0001-dkms-clang | CachyOS's `dkms-clang.patch`, applied by its 7.3.1-1 PKGBUILD; here so the tree matches | local-only |
| 0002-vfs-add-try_take_dentry_name_snapshot | Mainline 15c6bd5cf109, prerequisite for 0003 | merged v7.4-rc1 |
| 0003-ovl-do-not-take-a-name-snapshot-in-RCU-walk | Mainline 0b691c3c59a5, the overlayfs fix for the hang | merged v7.4-rc1 |
| 0004-vfs-fix-take_dentry_name_snapshot-semantics | Mainline 51628610f918, makes `take_dentry_name_snapshot()` fail instead of looping, removes the try_ variant | merged after v7.4-rc1 |

0002 to 0004 are the mainline commits unchanged (same `git patch-id`), with a local note
added to each message. They apply on 7.3.1 without changes.

`nvidia/` holds the three NVIDIA patches from CachyOS kernel-patches (commit
542948508e70, `7.3/misc/nvidia/`), applied to the NVIDIA source as CachyOS does, plus
one local NVIDIA patch:

| NVIDIA patch | What | Upstream-Status |
|---|---|---|
| 0005-nvidia-drm-allocate-the-atomic-state-with-kvzalloc | `nv_drm_atomic_state_alloc` used kzalloc for a 16744-byte struct, an order-3 allocation on every atomic commit. With fragmented RAM it ran global OOM kills with free swap. kvzalloc falls back to vmalloc; the state is CPU-only (no DMA) | local-only |

The packages built with 0005 have the same version (7.3.1-1) as the ones without it.
The kernel is rebuilt too and gets a new module signing key, so install all three
packages together (see Installing), not the nvidia-open package alone.

## Installed on the home desktop (2026-11-05 20:20)

Installed with `pacman -U` (all three packages) after an Astra review. Boot setup:
`BOOT_ORDER="*ovlfix, linux-cachyos, *lts, *fallback, Snapshots"` in `/etc/default/limine`,
then `limine-update`, so ovlfix is the default entry and the stock kernel is the next one.
`remember_last_entry: no` in `/boot/limine.conf`, so the default stays ovlfix after a
fallback boot. Config enrollment is off (default), so the hand edit is safe.
Remove when CachyOS ships a kernel with 0b691c3c59a5 and 51628610f918; put BOOT_ORDER back
to `"*, *lts, *fallback, Snapshots"` then.
