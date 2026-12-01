# Intel render-only VF + QEMU KMS for Plasma X11

Branch: `vm107/intel-vf-x11-20261130`.
Base: official Xorg `xorg-server-21.1.22`,
commit `38efdcada1609139cb6673e1a4d0ebc8a96306f0`.

The GitHub fork parent is `mirror/xserver`. That mirror did not contain this
release when the branch was prepared, so the release tag/history was fetched
from <https://gitlab.freedesktop.org/xorg/xserver.git>.

## Purpose

The Meteor Lake SR-IOV VF can execute render/media workloads, but does not expose
usable KMS resources: `drmModeGetResources()` returns `EOPNOTSUPP`.
Stock modesetting therefore cannot use it as the display device.

This patch adds an optional **RenderNode** while leaving the display/KMS FD on
an existing QEMU/Bochs adapter:

```text
KWin X11 / GLX / EGL / Vulkan X11 applications
                  |
             Intel Iris / ANV
                  |
            i915 VF render node
                  |
        Intel linear GBM front buffer
                  |
       glFinish + GBM READ + CPU memcpy
                  |
      separate QEMU dumb buffer / DirtyFB
                  |
          Bochs KMS -> QEMU console
```

Rendering is hardware-backed. Display delivery is deliberately **not zero-copy**.
Direct Intel DMA-BUF scanout import passed initial API probes but left visual
artifacts under dynamic workloads. GPU completion, DMA-BUF CPU synchronization,
full DirtyFB, different allocation flags and disabling KWin buffer age did not
make that experimental path reliable. This branch contains the final staging
implementation, not that rejected direct-import revision.

## Scope of source changes

Only `hw/xfree86/drivers/modesetting/{driver.c,driver.h,drmmode_display.c,
drmmode_display.h,dri2.c,pageflip.c}` are changed.

- Open/validate the configured render node for Glamor initialization.
- Expose the render device through the corresponding DRI integration.
- Allocate an Intel GBM render buffer and a distinct display-device dumb buffer.
- Use synchronized GBM mapping and row copies, respecting independent strides.
- Finish GPU work before display updates; use full DirtyFB for split rendering.
- Disable page flips for the split path, including if the config requests them.
- Preserve normal behavior when RenderNode is absent.

All six modified source files were compared byte-for-byte with the sources
preserved for the deployed VM107 module. No new functional changes were added
while publishing this branch.

## Tested stack

Ubuntu 26.04.1; kernel 7.0.0-44-generic; i915-sriov-dkms 2026.11.26;
Mesa 26.0.8; Xorg 21.1.22 / video ABI 25.2; Plasma X11 6.6.x.
The display device used `bochs-drm`, not virtio/VirGL.

Functional checks included native Intel GLX/EGL/KWin, finite Vulkan frames,
actual DRM engine counters, GL and X11 pixel readback, repeated framebuffer
growth/shrink, H.264 VA-API encode/decode and guest reboot persistence.
A static QEMU framebuffer region of 421600 pixels matched before/after repeated
Vulkan/GLX windows with zero differences.

This is not certification of arbitrary display drivers, rotation, HDR, VRR,
multi-monitor layouts, all codecs or multi-day loads.

## Build and integration

See [BUILD.md](BUILD.md) and `contrib/vm107/build-module.sh`.
Keep the module in an isolated ModulePath; **do not overwrite** the distribution
module. The sample Xorg config is `contrib/vm107/xorg.conf.example`.

The validated deployment selected this config only through the local SDDM
launcher. Stock Xorg core, Mesa and KWin were not replaced. A separate rescue
flag/launcher was used on the VM; this repository does not install or restart
the display manager automatically.

The optional `contrib/vm107/71-intel-vf-render-only.rules.example` documents a
Mesa display-plane enumeration workaround: user applications retain render-node
access while the render-only VF primary node is root-only. Review the PCI
identity and security implications before using it.

Do not add global software/Zink/LD_PRELOAD overrides. In this multi-GPU VM,
`DRI_PRIME=1` selected NVIDIA, not Intel; explicit PCI selection was used.

## Related baselines

- <https://github.com/dobord/i915-sriov-dkms/tree/vm107/validated-guest-20261130>
- <https://github.com/dobord/xrdp/tree/vm107/vnc-resize-completion-20261130>

The xrdp branch is a separate remote-delivery fix, not a prerequisite for native
X11 rendering. noVNC reads the QEMU console; guest TigerVNC captures the same X11
session; the tested xrdp Console backend bridges to TigerVNC.
