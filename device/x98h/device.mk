# SPDX-License-Identifier: Apache-2.0
# Paquets et fichiers propres à la X98H Pro, communs aux deux produits (pur et avec applis Google).
# Uniquement le support du matériel : aucune appli tierce ni réglage personnel (voir scripts/configurer-box.sh).

$(call inherit-product, glodroid/configuration/common/device-common.mk)

# --- Wi-Fi AIC8800 (SDIO) : micrologiciels relevés sur le Linux de la box (Armbian + vendor Android d'origine) ---
AIC8800_FW := $(filter-out %.md,$(wildcard $(LOCAL_PATH)/firmware/aic8800_sdio/*))
PRODUCT_COPY_FILES += \
    $(foreach f,$(AIC8800_FW),$(f):$(TARGET_COPY_OUT_VENDOR)/etc/firmware/aic8800_sdio/$(notdir $(f))$(space))

# --- Son : HAL audio générique de BayLibre (GloDroid a-16) sur la carte ALSA « HDMI », à 44,1 kHz
#     (etc/audio_policy_configuration.xml) : à 48 kHz, le pilote HDMI de ce noyau joue le son à 74,6 % de sa vitesse. ---
GD_AUDIOPOLICY_FILE := $(LOCAL_PATH)/etc/audio_policy_configuration.xml
PRODUCT_VENDOR_PROPERTIES += \
    persist.vendor.audio.primary.card_name=HDMI \
    persist.vendor.audio.primary.device=0

# --- Démarrage : modules (Wi-Fi), permissions Cedrus, ADB réseau, VFD ---
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/etc/init.x98h.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/init.x98h.rc \
    glodroid/configuration/common/no_suspend.rc:$(TARGET_COPY_OUT_VENDOR)/etc/init/no_suspend.x98h.rc

# --- Ethernet (gigabit, emac0) ---
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.ethernet.xml:$(TARGET_COPY_OUT_VENDOR)/etc/permissions/android.hardware.ethernet.xml

# --- Décodage vidéo : FFmpeg → Cedrus (V4L2 request) pour H.264, HEVC, MPEG-2, VP8 ;
#     le reste (VP9, AV1…) en logiciel. Rang des codecs FFmpeg devant ceux de Google (c2.android.*).
#     Sortie en RGBA : les plans d'affichage DE33 du H616 n'acceptent ni YUV ni mise à l'échelle sous Linux
#     standard ; en RGBA, une vidéo à la largeur de l'écran s'affiche sans GPU (sinon saccades). ---
PRODUCT_VENDOR_PROPERTIES += \
    persist.ffmpeg_codec2.v4l2request=true \
    persist.ffmpeg_codec2.rgb_output=true \
    persist.ffmpeg_codec2.rank.audio=16 \
    persist.ffmpeg_codec2.rank.video=128

# --- Affichage : GPU Mali-G31 en OpenGL ES 3.1 (densité : GD_LCD_DENSITY, gd_x98h_tv.mk).
#     Sur DE33 (H618), la mise à l'échelle matérielle provoque des artefacts : on laisse les plans d'overlay
#     actifs (pour que Jellyfin SurfaceView + UI 1080p restent en scanout direct DEVICE sans saturer le GPU)
#     et on confie uniquement la mise à l'échelle au GPU (vendor.hwc.drm.scale_with_gpu=1). ---
PRODUCT_VENDOR_PROPERTIES += \
    ro.opengles.version=196609 \
    vendor.hwc.drm.scale_with_gpu=1

# --- DRM ClearKey (HAL AIDL AOSP) : indispensable pour que MediaDrm.isCryptoSchemeSupported() renvoie false
#     proprement au lieu de lever IllegalArgumentException (crash de YouTube TV / Cobalt au lancement). ---
PRODUCT_PACKAGES += android.hardware.drm-service.clearkey

# --- Télécommande 2,4 GHz (1915:1025) : la touche OK envoie Entrée, traduite en DPAD_CENTER ---
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/keylayout/Vendor_1915_Product_1025.kl:$(TARGET_COPY_OUT_VENDOR)/usr/keylayout/Vendor_1915_Product_1025.kl

# --- Afficheur 7 segments de la façade : heure (vfd/x98h-vfd.c, service x98h_vfd de init.x98h.rc) ---
PRODUCT_PACKAGES += x98h-vfd
