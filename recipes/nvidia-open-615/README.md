NVIDIA open kernel modules 615.78.08 for linux-cachyos, with RM API lock relief, as linux-cachyos-nvidia-open-local.

This is the `nvidia-open` recipe moved back to driver 615.78.08. It builds the same package name,
`linux-cachyos-nvidia-open-local`, with version `615.78.08.r9.g<commit>`, so installing it replaces
the 620.70.06 build. Why: on 615.78.08 this desktop had no `nv_flip == NULL` flip timeouts in 6 days;
on 620.70.06 it had 21 (9 s desktop freezes). NVIDIA forum report of the same bug:
https://forums.developer.nvidia.com/t/bug-open-driver-version-620-70-06-rtx-4070-ti-kwin-wayland-6-8-3-crash-with-kernel-7-3-4-in-two-monitor-setup/389242

| Fork branch | Commits | Why |
|---|---|---|
| `oystein/615.78.08-rmlock-yield-v5` (v3 plus the last row) | 3 CachyOS patches (4772c84, 0cf9904, 689e986), the set the stock 615.78.08 package applied on 7.3 | parity with stock linux-cachyos-nvidia-open 7.3.0-4 |
| | 3e65278, 4167285, 565523d: NVreg_RmLockRelief | see `recipes/nvidia-open/README.md` |
| | 1746813: cherry-pick of f82504b (4 KiB pages for the client shadow fault buffer); the same patch id, applied cleanly | see `recipes/nvidia-open/README.md` |
| | 61ba9c1: allocate `nv_drm_atomic_state` with kvzalloc | the struct is 16744 bytes, so kzalloc needed an order-3 block on every atomic ioctl and invoked the OOM killer when memory was fragmented (2026-12-18 and 2026-12-22). Same report: https://forums.developer.nvidia.com/t/387935. Tags up to 621.73.07 still have it |
| | 4047988: CVE-2026-65152 fix, the source change from 595.112.07 to 595.112.13 (same patch id) | see below |

The six commits up to 565523d are the old `oystein/615.78.08-rmlock-yield` branch, which is the
source the 620 port was cherry-picked from. `git range-diff` shows the 620 series differs only in one
context line in `nv-linux.h`, so the 615 and 620 builds carry the same change.

Upstream-Status: local-only, except 4047988, which is a backport of 595.112.13.

## CVE-2026-65152

NVIDIA bulletin 5950 (2026-12-07): a local user with access to the GPU device files can make the
driver write to memory that is read-only for that user. NVIDIA fixed it in 580.196.11, 595.112.13 and
620.73.04. No 615 release has the fix, so 4047988 adds the 595 change here. It covers channel error
notifiers, USERD, semaphore and notifier writes, and the SM debugger controls. The
`kernel_graphics.c` hunk of 595.112.13 is left out: it is a separate fix that 580.196.11 does not have.
The GSP firmware stays at 615.78.08.

595.112.13 kernel change ported; firmware and other write paths not verified.
The GSP firmware files also changed in 580.196.11 and 595.112.13, and it is not known what changed in them. A fix that is only in the firmware would be missing here.

Each build covers one kernel package only (see Variants). The stock `linux-cachyos-lts-nvidia-open`
615.78.08 package does not have the fix.

## Variants

| Build | Kernel package | Built package |
|---|---|---|
| `nvidia-open-615` | `linux-cachyos` | `linux-cachyos-nvidia-open-local` |
| `nvidia-open-615@ovlfix` | `linux-cachyos-ovlfix` | `linux-cachyos-ovlfix-nvidia-open-local`, which replaces `linux-cachyos-ovlfix-nvidia-open` |

The source is the same. It has all four NVIDIA patches of the `linux-cachyos-ovlfix` recipe:
4772c84, 0cf9904 and 689e986 have the same patch ids as 0001, 0002 and 0004, and 61ba9c1 makes
the same code change as 0005. The modules are not signed, because the signing key of that
kernel build is not in its headers package. The kernel loads them but sets the unsigned-module
taint flag. `localbuild status` lists only the default build.

## When to stop using this recipe

Go back to a stock driver when a 620 or later version is confirmed free of the "Flip event timeout"
freeze on this desktop. It must be 620.73.04 or later, for the CVE fix. Until then, check each new
NVIDIA security bulletin against this branch, because 615 gets no fixes of its own.

## Install

The package depends on `nvidia-utils=615.78.08`, so the userspace must move back in the same pacman
transaction. `localbuild install nvidia-open-615` alone fails that dependency. The steps, the package
files and the rollback are in the install plan kept outside this repo. In short: one
`sudo pacman -U` with this package plus nvidia-utils, lib32-nvidia-utils, opencl-nvidia,
lib32-opencl-nvidia, nvidia-settings and libxnvctrl 615.78.08 from the pacman cache, and
linux-cachyos-lts-nvidia-open must be removed or moved back too, since it pins nvidia-utils.
Then reboot.

Do not run a pacman `-Syu` while this is installed: it would move the userspace back to 620.
Add the NVIDIA packages to `IgnorePkg` first.
