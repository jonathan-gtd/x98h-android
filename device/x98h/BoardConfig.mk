# SPDX-License-Identifier: Apache-2.0
# Carte X98H Pro : Allwinner H618 (4 × Cortex-A53, Mali-G31 MP2), 4 Gio DDR3, eMMC 32 Go, PMIC AXP313A,
# Ethernet gigabit RGMII, Wi-Fi AIC8800 (SDIO), HDMI.

BC_PATH := $(patsubst $(CURDIR)/%,%,$(dir $(abspath $(lastword $(MAKEFILE_LIST)))))

BOARD_KERNEL_SRC_DIR := glodroid/kernel/x98h
# correctifs appliqués à une copie des sources du noyau (glodroid/configuration/platform/tools/makefile_base.mk)
BOARD_KERNEL_PATCHES_DIRS := $(BC_PATH)kernel/patches

# Super partition: 4 GB (provides headroom for dynamic partitions)
GD_SUPER_PARTITION_SIZE_MB := 4000

include glodroid/configuration/common/board-common.mk

# TF-A éprouvée sur la box (le crust-atf de GloDroid vise les anciens SoC sunxi) ; pas de firmware SCP (crust)
ATF_SRC := glodroid/bootloader/atf-x98h

# GPU Mali-G31 (Bifrost) : Panfrost. Depuis Mesa 25, Panfrost précompile ses shaders internes en OpenCL C : Mesa est
# construit sans LLVM pour Android et prend les outils hôte (mesa_clc, vtn_bindgen2, panfrost_compile) compilés par
# scripts/mesa-hote.sh, dans le PATH de scripts/compiler.sh.
BOARD_MESA3D_GALLIUM_DRIVERS := panfrost
BOARD_MESA3D_EXTRA_MESON_ARGS := -Dmesa-clc=system -Dprecomp-compiler=system

# Serial console UART0 (115200 8N1)
BOARD_KERNEL_CMDLINE += console=ttyS0,115200 earlycon
# Réserve contiguë (CMA) : 256 Mo ne suffisent pas aux tampons Cedrus + affichage, Mesa ne peut plus
# allouer l image composée par le GPU en mémoire affichable et une image sur deux est perdue.
BOARD_KERNEL_CMDLINE += cma=512M

# Décodage vidéo matériel : FFmpeg (Kwiboo, branche v4l2-request) vers Cedrus par l'API V4L2 « request »
BOARD_FFMPEG_ENABLE_REQUEST_API := true
BOARD_FFMPEG_KERNEL_HEADERS_DIR := $(BC_PATH)codecs/kernel-headers

# comme GloDroid a-16 (Android 16) : contrôle des dépendances des APEX désactivé
UNSAFE_DISABLE_APEX_ALLOWED_DEPS_CHECK := true

# La base TV de GloDroid tire des outils hôte de Cuttlefish (assemble_cvd) dont les préconstruits
# (device/google/cuttlefish_prebuilts…) ne sont pas synchronisés : inutiles pour la box.
BUILD_BROKEN_MISSING_REQUIRED_MODULES := true
