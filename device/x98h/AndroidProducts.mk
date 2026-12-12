# SPDX-License-Identifier: Apache-2.0
# Android 16 TV (pure AOSP) for the Vontar X98H Pro (Allwinner H618) based on GloDroid.

PRODUCT_MAKEFILES := \
    $(LOCAL_DIR)/gd_x98h_tv.mk

COMMON_LUNCH_CHOICES := \
    gd_x98h_tv-trunk_staging-userdebug
