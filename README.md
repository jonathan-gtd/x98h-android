# Android 16 TV for Vontar X98H Pro (Allwinner H618)

Clean, mainline-kernel **Android 16 TV** (pure AOSP / GloDroid) for the **Vontar X98H Pro** TV box (Allwinner H618, 4× Cortex-A53, Mali-G31 MC1, 4 GiB DDR3, 32 GB eMMC, AIC8800 Wi-Fi/BT, Gigabit Ethernet, TM1623 7-segment front display).

Prebuilt bootable microSD images are available on the [Releases](https://github.com/jonathan-gtd/x98h-android/releases) page.

## Screenshots

| About (Android 16 TV on X98H Pro) | Display & Sound | Resolution Selection |
|---|---|---|
| ![About](docs/screenshots/about.png) | ![Display & Sound](docs/screenshots/display.png) | ![Resolution](docs/screenshots/resolution.png) |

## Hardware Support

| Component | Implementation | Notes |
|---|---|---|
| **Android** | AOSP 16 (`android-16.0.0_r4`) + GloDroid (`a-16`) | Product `gd_x98h_tv` (pure AOSP TV) |
| **Kernel** | Mainline Linux 6.18 (`ophub/linux-6.18.y`) | Custom DTS (`sun50i-h618-x98h-pro.dts`), Gigabit Ethernet (`emac0` RGMII), eMMC without HS200/DDR |
| **Bootloader** | Mainline U-Boot 2025.01 + TF-A `lts-v2.12.4` | DDR3 @ 600 MHz, SPL placed at 8 KiB (`scripts/spl-8k.py`) for Allwinner H616/H618 BROM |
| **GPU & Display** | Mesa Panfrost (`Mali-G31 MC1`, OpenGL ES 3.1) + HWC3 | Direct scanout (`DEVICE` composition) + `vendor.hwc.drm.scale_with_gpu=1`; persistent resolution selection |
| **Video Decoding** | FFmpeg 7.1.3 (V4L2 stateless `v4l2request`) + `ffmpeg_codec2` | Hardware Cedrus decoding for **H.264**, **HEVC (8-bit & 10-bit NV12)**, **MPEG-2**, **VP8**; standard AOSP `slow-cpu` variant caps software AV1/VP9 at 720p |
| **Audio & CEC** | BayLibre generic audio HAL (`HDMI`, 44.1 kHz) | HDMI-CEC supported |
| **DRM** | AOSP AIDL ClearKey HAL | Clean `MediaDrm` probing without crashes |
| **Connectivity** | AIC8800 SDIO Wi-Fi & Bluetooth + Gigabit Ethernet | Network ADB enabled on port `5555` |
| **Box Hardware** | TM1623 7-segment VFD + Rear Power Button (`PH8`) | Front clock turns off in sleep/shutdown; rear power button supports short press (sleep/wake) and 1 s long press (power menu); 2.4 GHz remote keylayout included |

> **Note:** Widevine L1 and Google Cast certification require factory-signed keys and are not available on custom AOSP builds.

## Flashing to a microSD Card

1. Download `sdcard-gd_x98h_tv.img.xz` and `sdcard-gd_x98h_tv.img.xz.sha256` from [Releases](https://github.com/jonathan-gtd/x98h-android/releases).
2. Verify the checksum and flash to an 8 GB+ microSD card:

```bash
sha256sum -c sdcard-gd_x98h_tv.img.xz.sha256
xz -dc sdcard-gd_x98h_tv.img.xz | sudo dd of=/dev/sdX bs=4M status=progress conv=fsync
```

*(Replace `/dev/sdX` with your microSD device, or decompress with `xz -d` / 7-Zip and write with balenaEtcher or Rufus.)*

3. Insert the microSD card into the powered-off X98H Pro and power it on — the H618 BROM boots from microSD before eMMC, leaving internal eMMC untouched.
4. Once booted and connected to your network, ADB is reachable at:

```bash
adb connect <device-ip>:5555
```

## Building from Source

Requires a standard Linux x86_64 AOSP build environment (`repo`, `git`, `python3`, `rsync`, Mesa host `mesa_clc` tools for Panfrost).

```bash
# 1. Initialize and sync AOSP 16 + X98H local manifest
mkdir -p aosp/.repo/local_manifests
cp manifests/glodroid-x98h.xml aosp/.repo/local_manifests/
cd aosp
repo init -u https://android.googlesource.com/platform/manifest -b android-16.0.0_r4 --depth=1 \
  -g default,-darwin,-mips,-device,atv,cuttlefish,glodroid
repo sync -c -j$(nproc) --no-tags --no-clone-bundle
cd ..

# 2. Install device tree & apply patches
AOSP_DIR="$PWD/aosp" ./scripts/unfold.sh

# 3. Build images and microSD image (gd_x98h_tv)
AOSP_DIR="$PWD/aosp" ./scripts/build.sh
```

The bootable image is generated at `aosp/out/target/product/x98h/sdcard-gd_x98h_tv.img`.

## Automated Verification

```bash
./scripts/test-device.sh <device-ip>:5555
```

## Repository Layout

- `device/x98h/` — Board definitions, kernel config/patches, DTS, `media_codecs.xml`, `audio_policy_configuration.xml`, AIC8800 firmware, 2.4 GHz remote keylayout, and TM1623 VFD daemon.
- `manifests/glodroid-x98h.xml` — Repo local manifest for GloDroid, mainline Linux 6.18, TF-A, and FFmpeg (`v4l2request`).
- `patches-aosp/` — Patches applied on top of AOSP 16 & GloDroid.
- `scripts/` — `unfold.sh`, `build.sh`, `spl-8k.py`, and `test-device.sh`.
