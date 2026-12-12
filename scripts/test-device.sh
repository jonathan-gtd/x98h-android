#!/bin/bash
# Non-destructive automated ADB test suite for the X98H Pro Android 16 TV build.
# Usage: ./scripts/test-device.sh <device-ip>[:5555]
set -u

if [ $# -lt 1 ]; then
  echo "Usage: $0 <device-ip>[:5555]" >&2
  exit 1
fi

TARGET="$1"
[[ "$TARGET" != *:* ]] && TARGET="${TARGET}:5555"
ADB="adb -s $TARGET"
OK=0; WARN=0; FAIL=0

ok()      { echo "  [OK]   $1"; OK=$((OK+1)); }
warn()    { echo "  [WARN] $1"; WARN=$((WARN+1)); }
fail()    { echo "  [FAIL] $1"; FAIL=$((FAIL+1)); }
section() { echo ""; echo "=== $1 ==="; }

adb connect "$TARGET" >/dev/null 2>&1
$ADB get-state >/dev/null 2>&1 || { echo "Error: cannot reach $TARGET via ADB." >&2; exit 1; }

section "1. System & Boot"
[ "$($ADB shell getprop sys.boot_completed | tr -d '\r')" = "1" ] && ok "Boot completed" || fail "Boot incomplete"
MERGE=$($ADB shell su 0 bootctl get-snapshot-merge-status | tr -d '\r')
[ "$MERGE" = "none" ] && ok "Virtual A/B merge status: none" || warn "Virtual A/B merge status: $MERGE"
PROCS=$($ADB shell 'ps -A -o NAME' | tr -d '\r')
for p in system_server surfaceflinger audioserver mediaserver media.swcodec; do
  echo "$PROCS" | grep -qx "$p" && ok "Service running: $p" || fail "Service missing: $p"
done

section "2. Display, GPU & Audio"
GLES=$($ADB shell "dumpsys SurfaceFlinger | grep -m1 'GLES:'" | tr -d '\r')
echo "$GLES" | grep -qi "Panfrost" && ok "GPU: $GLES" || fail "Panfrost GPU not detected"
$ADB shell "dumpsys SurfaceFlinger | grep -q 'usesDeviceComposition=true'" && ok "HWC direct composition active" || warn "HWC not in direct composition"
$ADB shell "cat /proc/asound/cards 2>/dev/null | grep -qi HDMI" && ok "ALSA HDMI card present" || fail "ALSA HDMI card missing"

section "3. Hardware Video Codecs (Cedrus) & DRM"
MEDIA_DUMP=$($ADB shell "dumpsys media.player")
for dec in c2.ffmpeg.h264.decoder c2.ffmpeg.hevc.decoder c2.ffmpeg.mpeg2.decoder c2.ffmpeg.vp8.decoder; do
  echo "$MEDIA_DUMP" | grep -q "\"$dec\"" && ok "Hardware decoder registered: $dec" || fail "Missing decoder: $dec"
done
echo "$MEDIA_DUMP" | grep -q '"c2.v4l2.avc.decoder"' && fail "c2.v4l2.avc.decoder should not be registered" || ok "c2.v4l2.avc.decoder excluded"
echo "$MEDIA_DUMP" | grep -A 25 '"c2.android.av1-dav1d.decoder"' | grep -q "1-3600" && ok "AOSP slow-cpu 720p cap active on AV1 dav1d" || fail "AV1 dav1d not capped"
$ADB shell "ps -A | grep -qi clearkey" && ok "ClearKey DRM HAL running" || fail "ClearKey DRM HAL missing"

section "4. X98H Pro Hardware"
$ADB shell "ps -A | grep -q x98h-vfd" && ok "7-segment VFD daemon running" || fail "x98h-vfd not running"
$ADB shell "cat /proc/bus/input/devices | grep -qi gpio-keys" && ok "Rear power button (gpio-keys) present" || fail "gpio-keys missing"

section "5. TvSettings Screens (0-crash check)"
check_screen() {
  local label="$1"; shift
  $ADB logcat -c
  $ADB shell "$@" >/dev/null 2>&1
  sleep 1.2
  local crash
  crash=$($ADB logcat -d -s AndroidRuntime:E | grep -E "FATAL EXCEPTION|Process:" | head -n 4 | tr -d '\r')
  [ -z "$crash" ] && ok "$label" || fail "$label -> CRASH: $(echo "$crash" | tr '\n' ' ')"
}
$ADB shell input keyevent KEYCODE_WAKEUP >/dev/null 2>&1
check_screen "Settings Home" am start -W -a android.settings.SETTINGS
check_screen "Network & Wi-Fi" am start -W -a android.settings.WIFI_SETTINGS
check_screen "Display & Sound" am start -W -n com.android.tv.settings/.device.displaysound.DisplaySoundActivity
check_screen "Manage Keyboards" am start -W -a android.settings.INPUT_METHOD_SETTINGS
check_screen "Developer Options" am start -W -a android.settings.APPLICATION_DEVELOPMENT_SETTINGS
check_screen "Date & Time" am start -W -a android.settings.DATE_SETTINGS
check_screen "Language" am start -W -a android.settings.LOCALE_SETTINGS
check_screen "Storage" am start -W -a android.settings.INTERNAL_STORAGE_SETTINGS
check_screen "About" am start -W -a android.settings.DEVICE_INFO_SETTINGS
$ADB shell input keyevent KEYCODE_HOME >/dev/null 2>&1

echo ""
echo "========================================="
echo "  SUMMARY: $OK OK | $WARN WARN | $FAIL FAIL"
echo "========================================="
[ "$FAIL" -eq 0 ]
