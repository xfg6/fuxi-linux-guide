# Display Status

## Current state

- ❌ Physical screen stays black in Linux.
- The mainline kernel can register a simpledrm framebuffer:
  ```
  [drm] Initialized simpledrm 1.0.0 for b8000000.framebuffer on minor 0
  Console: switching to colour frame buffer device 67x75
  ```
  and `/dev/fb0` + `/sys/class/drm/card0` exist.
- But the physical panel is not driven: `panel-xiaomi-fuxi` never probes successfully, `displayport-controller` stays in deferred probe, and the panel regulators are disabled ~31 s into boot.

## Why

The upstream kernel's standard DTB marks the `framebuffer@b8000000` node as `status = "disabled"`. We verified that flipping it to `okay` makes simpledrm register `/dev/fb0` (see the build script). However, simpledrm only shows the static framebuffer left by U-Boot — it does not refresh the physical panel. Driving the panel requires the native MSM DPU/DSI stack plus a compositor doing atomic modeset, which is not functional on the publicly released assets.

The upstream project itself documents "black screen" as its biggest historical blocker, with several initcall bisection experiments. Public assets never reached physical screen acceptance.

## What was tried

1. Rebuilt the rc3 kernel with `CONFIG_DRM_MSM`, `CONFIG_DRM_PANEL_XIAOMI_FUXI`, `CONFIG_DRM_SIMPLEDRM`, `CONFIG_BACKLIGHT_CLASS_DEVICE` enabled (via `fuxi_defconfig`).
   - Gotcha: **every `make` must use `ARCH=arm64`**, including `olddefconfig`; otherwise it parses as x86 and drops all arm64 options.
2. Installed a separate `7.4.0-rc3-display` boot entry (keeping the original as fallback).
   - Gotcha: U-Boot reads `/boot/fuxi/default`, not extlinux.conf's `default`.
3. Patched the DTB: `framebuffer@b8000000` `status: disabled → okay` (dtc decompile → edit → recompile).
   - Result: `/dev/fb0` + `card0` appear, but physical panel still black.
4. Tried unblanking (`echo 0 > /sys/class/graphics/fb0/blank`) — no effect without a physical driver.
5. Attempted to install Phosh (software rendering, `WLR_RENDERER=pixman`) — apt could not complete due to network/DNS constraints in the environment; not pursued further.

## Conclusion / if you want to continue

Physical display is a project-level open problem. To pursue it you would need:
- a working native MSM DPU/DSI/panel driver on the public kernel (resolve `displayport-controller` deferred probe and the DSI↔panel dependency cycle),
- GPU firmware (`a740_sqe.fw`, `gmu_gen70200.bin`, `a740_zap.mdt`; ZAP PAS currently returns `-22`),
- a compositor (Phosh/phoc) doing atomic modeset.

Scripts and notes for the display experiment are in [`scripts/diagnostics/`](../scripts/diagnostics/) for reference.
