#!/bin/bash
# Builds pure Android 16 TV (gd_x98h_tv) and generates a bootable microSD image.
# Usage: AOSP_DIR=/path/to/aosp JOBS=12 ./scripts/build.sh
set -eo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
AOSP_DIR="${AOSP_DIR:-$PWD/aosp}"
JOBS="${JOBS:-$(nproc)}"

cd "$AOSP_DIR"
source build/envsetup.sh >/dev/null
lunch gd_x98h_tv-trunk_staging-userdebug
make images -j"$JOBS"
make sdcard -j"$JOBS"
python3 "$REPO_DIR/scripts/spl-8k.py" out/target/product/x98h/sdcard.img
cp out/target/product/x98h/sdcard.img out/target/product/x98h/sdcard-gd_x98h_tv.img
ls -lh out/target/product/x98h/sdcard-gd_x98h_tv.img
