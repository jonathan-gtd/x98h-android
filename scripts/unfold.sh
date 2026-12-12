#!/bin/bash
# Installs device/x98h into an AOSP 16 + GloDroid tree and applies all patches from patches-aosp/.
# Usage: AOSP_DIR=/path/to/aosp ./scripts/unfold.sh
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
AOSP_DIR="${AOSP_DIR:-$PWD/aosp}"

if [ ! -d "$AOSP_DIR/.repo" ]; then
  echo "Error: AOSP_DIR ($AOSP_DIR) does not look like a synced AOSP repo tree." >&2
  exit 1
fi

cd "$AOSP_DIR"
mkdir -p vendor/devices-community
rsync -a --delete "$REPO_DIR/device/x98h/" vendor/devices-community/x98h/
echo "Installed device tree: vendor/devices-community/x98h"

cd "$REPO_DIR/patches-aosp"
dirs=$(find . -name '*.patch' -printf '%h\n' | sed 's|^\./||' | sort -u)
declare -A reset_done
for d in $dirs; do
  project=$(cd "$AOSP_DIR/$d" && git rev-parse --show-toplevel)
  if [ -z "${reset_done[$project]:-}" ]; then
    ( cd "$project" && git am --abort >/dev/null 2>&1 || true; repo sync -l -q . )
    reset_done[$project]=1
  fi
  echo "Applying patches in $d ($(ls "$REPO_DIR/patches-aosp/$d"/*.patch | wc -l))"
  ( cd "$project" && git am -q --keep-cr "$REPO_DIR/patches-aosp/$d"/*.patch )
done

cd "$AOSP_DIR"
find glodroid/kernel/x98h -name '* *' -not -path '*/.git/*' -print -delete
touch -c -t 200101010101 external/libcxx/include/chrono
echo "AOSP tree ready."
