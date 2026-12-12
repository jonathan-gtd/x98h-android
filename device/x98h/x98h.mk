# SPDX-License-Identifier: Apache-2.0
# X98H Pro board configuration (gd_x98h_tv).

LOCAL_PATH := vendor/devices-community/x98h

TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := cortex-a53

TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := cortex-a53

PRODUCT_BOARD_PLATFORM := sunxi
PRODUCT_DEVICE := x98h
PRODUCT_BRAND := Vontar
PRODUCT_MODEL := X98H Pro
PRODUCT_MANUFACTURER := Vontar

# U-Boot mainline + configuration X98H (mémoire DDR3 à 600 MHz, eMMC prudente) : patches-aosp/glodroid/bootloader/u-boot
UBOOT_DEFCONFIG := x98h_defconfig
ATF_PLAT        := sun50i_h616

# Noyau : arbre ophub linux-6.18.y, configuration du Linux de la box + fragments Android de GloDroid + kernel/x98h.config
KERNEL_SRC       := glodroid/kernel/x98h
KERNEL_DEFCONFIG := $(LOCAL_PATH)/kernel/ophub-6.18.63.config
KERNEL_FRAGMENTS := $(LOCAL_PATH)/kernel/x98h.config
KERNEL_DTB_FILE  := allwinner/sun50i-h618-x98h-pro.dtb

# Carte microSD (mmc0) ; eMMC (mmc2)
SYSFS_MMC0_PATH := soc/4020000.mmc
SYSFS_MMC1_PATH := soc/4022000.mmc
PRODUCT_HAS_EMMC := true

# téléviseur 1080p : densité xhdpi (GloDroid met 160 par défaut, glodroid/configuration/common/graphics/device.mk)
GD_LCD_DENSITY := 320

# Codecs vidéo : exclure c2.v4l2.avc.decoder (V4L2 stateful, échoue sur Cedrus et met l'assistant en écran noir)
GD_MEDIACODECS_FILE := $(LOCAL_PATH)/etc/media_codecs.xml

GD_NO_DEFAULT_MODEM := true
GD_NO_DEFAULT_CAMERA := true
# applis de GloDroid (lanceur et Firefox pour téléphone) : non, firmware sans applis tierces
GD_NO_DEFAULT_APPS := true

$(call inherit-product, $(LOCAL_PATH)/device.mk)
