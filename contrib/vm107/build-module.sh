#!/bin/bash
# Build only; no installation or display-manager actions.
set -euo pipefail
repo=$(cd -- "$(dirname -- "$0")/../.." && pwd)
out=${1:-"$repo/build/vm107-modesetting"}
test "$(pkg-config --modversion xorg-server)" = 21.1.22
test "$(pkg-config --variable=abi_videodrv xorg-server)" = 25.2
mkdir -p "$out"
out=$(cd -- "$out" && pwd)
extra=()
if [ -n "${GBM_UDEV_INCLUDE_DIR:-}" ]; then
    test -r "$GBM_UDEV_INCLUDE_DIR/gbm.h"
    test -r "$GBM_UDEV_INCLUDE_DIR/libudev.h"
    extra+=("-I$GBM_UDEV_INCLUDE_DIR")
else
    read -ra extra <<< "$(pkg-config --cflags gbm libudev)"
fi
cat > "$out/dix-config.h" <<'EOF'
#ifndef INTEL_SPLIT_XORG_BUILD_CONFIG
#define INTEL_SPLIT_XORG_BUILD_CONFIG
#define _DIX_CONFIG_H_ 1
#define HAVE_POLL 1
#include <xorg-server.h>
#define GLAMOR_HAS_GBM 1
#define GLAMOR_HAS_GBM_LINEAR 1
#define GBM_BO_WITH_MODIFIERS 1
#define GBM_BO_FD_FOR_PLANE 1
#define CONFIG_UDEV_KMS 1
#define XSERVER_PLATFORM_BUS 1
#define XSERVER_LIBPCIACCESS 1
#endif
EOF
cp "$out/dix-config.h" "$out/xorg-config.h"
src="$repo/hw/xfree86/drivers/modesetting"
read -ra sdk <<< "$(pkg-config --cflags xorg-server libdrm)"
gcc -shared -fPIC -O2 -g -D_GNU_SOURCE -DHAVE_DIX_CONFIG_H \
    -I"$out" "${extra[@]}" "${sdk[@]}" -I"$src" \
    "$src"/{driver,drmmode_display,dumb_bo,dri2,pageflip,present,vblank}.c \
    -o "$out/modesetting_drv.so" \
    -ldrm -l:libgbm.so.1 -l:libudev.so.1 -Wl,-z,relro
sha256sum "$out/modesetting_drv.so"
