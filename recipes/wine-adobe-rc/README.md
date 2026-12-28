# Wine 12.0-rc3 for Adobe apps (Lightroom Classic, Photoshop), built in full

This recipe builds the fork branch
[`adobe/wine-12.0-rc3`](https://github.com/oysteinkrog/wine/tree/adobe/wine-12.0-rc3) of
`oysteinkrog/wine` from source and installs all of Wine to
`~/.local/share/adobe-wine-rc/<build id>/`, with `current` pointing at the one in use.

It carries the same commits as [`wine-adobe`](../wine-adobe/README.md), rebased onto the
release candidate with no changes. Use `wine-adobe` for the release that matches the distro
package; it builds in about a minute because it replaces only the changed modules. This recipe
is for trying a Wine release that has no package yet, and a build takes 20 to 30 minutes.

The build needs `mingw-w64-gcc` for the Windows side of Wine (64-bit and i386).
