# Standalone modesetting build

This helper builds only the isolated driver module, not Xorg core. The normal
upstream Xserver build system remains available.

Requirements: matching Xorg SDK 21.1.22 / video ABI 25.2, GCC, pkg-config,
libdrm development headers, GBM and libudev headers, and runtime libraries.
On Debian/Ubuntu the relevant development packages normally include
`xserver-xorg-dev libdrm-dev libgbm-dev libudev-dev build-essential pkg-config`.
Do not upgrade a working graphics stack blindly just to satisfy this example.

```sh
./contrib/vm107/build-module.sh
```

If GBM/libudev development packages are unavailable but matching headers have
already been preserved:

```sh
GBM_UDEV_INCLUDE_DIR=/path/to/saved/build-include \
  ./contrib/vm107/build-module.sh /path/to/new-build-directory
```

The supplied include directory must contain `gbm.h` and `libudev.h`. No headers
are downloaded automatically. The VM's preserved header hashes were:

```text
gbm.h      95f3b4a6ee5175c7cc5d47368d4efb100063fe49e5a6f5b19030ac2ceed73b81
libudev.h  836a864c7d45945b8d6c94bb3b79590f785c28562cd510e4328b7161b11b8a53
```

Output is `modesetting_drv.so` in the chosen build directory. The helper creates
minimal standalone config headers matching the original module build. It does
not install packages, change configuration, deploy the module or restart Xorg.
Debug paths may make rebuilt ELF hashes differ; source identity and runtime
behavior must be checked independently.

For deployment, create a separate module tree, back up the active configuration,
review the example PCI paths and select it only for the intended X server.
Maintenance-window restarts close GUI applications. Preserve stock Xorg/module,
serial/Guest Agent access and a tested software-display fallback.

After changes, verify native renderer, actual GPU work, displayed pixels,
resolution changes and every remote-delivery path. A renderer string or accepted
DMA-BUF ioctl alone does not prove correct presentation.

## Publication validation (2026-12-01)

The helper in this branch was run in an isolated source/build directory on the
validated guest, using the preserved GBM/libudev headers. It compiled successfully.
The result was **not deployed** and the installed module hash remained unchanged.
