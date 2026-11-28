# Copyright (C) 2026
# SPDX-License-Identifier: Apache-2.0

LOCAL_PATH := device/lenovo/tb132fu

# Compose a normal multi-partition AOSP tablet product. This deliberately does
# not inherit gsi_release.mk, PHH/TrebleDroid, a universal overlay catalog, or a
# foreign-device product. Architecture definitions from core_64_bit are shared
# platform build rules, not GSI device behavior.
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/handheld_system.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/handheld_system_ext.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/handheld_product.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/languages_full.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/updatable_apex.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/large_screen_common.mk)
$(call inherit-product-if-exists, frameworks/base/data/sounds/AllAudio.mk)

PRODUCT_USE_DYNAMIC_PARTITIONS := true
PRODUCT_USE_DYNAMIC_PARTITION_SIZE := true
PRODUCT_SOONG_NAMESPACES += bootable/deprecated-ota

# Lenovo's public firmware packages populate only slot A. A controlled test
# proved that synthesizing and booting a B-side chain can make the proprietary
# boot firmware restore the global locked state. Pure Pixel therefore uses the
# classic recovery updater and deliberately does not advertise an A/B path.

# Keep the stock device's 4 KiB ABI. The frozen vendor/ODM stack is not 16 KiB
# compatible.
PRODUCT_MAX_PAGE_SIZE_SUPPORTED := 4096
PRODUCT_NO_BIONIC_PAGE_SIZE_MACRO := true

# The accepted v85/v86 4.19 configs have CONFIG_USERFAULTFD disabled and do
# not provide the MREMAP_DONTUNMAP contract required by ART's UFFD collector.
# Keep the normal concurrent-moving collector instead of relying on the build
# system's unknown-kernel default.
PRODUCT_ENABLE_UFFD_GC := false

# The tablet launched with product API 31 on a board-first API 30 vendor. Keep
# the framework compatibility payloads for that frozen vendor ABI.
PRODUCT_SHIPPING_API_LEVEL := 31
PRODUCT_EXTRA_VNDK_VERSIONS := 31

# Emit only framework-owned logical partitions during bring-up. Boot is built
# by the kernel pipeline; vendor/ODM and all firmware remain byte-preserved.
PRODUCT_BUILD_BOOT_IMAGE := false
PRODUCT_BUILD_CACHE_IMAGE := false
PRODUCT_BUILD_DEBUG_BOOT_IMAGE := false
PRODUCT_BUILD_DEBUG_VENDOR_BOOT_IMAGE := false
PRODUCT_BUILD_ODM_IMAGE := false
PRODUCT_BUILD_ODM_DLKM_IMAGE := false
PRODUCT_BUILD_PRODUCT_IMAGE := true
PRODUCT_BUILD_RAMDISK_IMAGE := false
PRODUCT_BUILD_SUPER_EMPTY_IMAGE := false
PRODUCT_BUILD_SUPER_PARTITION := false
PRODUCT_BUILD_SYSTEM_DLKM_IMAGE := false
PRODUCT_BUILD_SYSTEM_EXT_IMAGE := true
PRODUCT_BUILD_SYSTEM_IMAGE := true
PRODUCT_BUILD_USERDATA_IMAGE := false
PRODUCT_BUILD_VENDOR_BOOT_IMAGE := false
PRODUCT_BUILD_VENDOR_DLKM_IMAGE := false
PRODUCT_BUILD_VENDOR_IMAGE := false

PRODUCT_ENFORCE_ARTIFACT_PATH_REQUIREMENTS := relaxed
# Retain full owner/path enforcement for vendor-tree modules while allowing an
# optional product layer to name a narrowly scoped exception path. Using the
# vendor-product form is otherwise equivalent to PRODUCT_RESTRICT_VENDOR_FILES.
VENDOR_PRODUCT_RESTRICT_VENDOR_FILES := all

# Preserve CPU time-in-state accounting on the pre-BTF 4.19 kernel. The
# loader selects this object only on kernels older than 5.10.
PRODUCT_PACKAGES += \
    Aperture \
    audio.bluetooth.purepixel \
    charger_res_images \
    FaceUnlock \
    LenovoPenService \
    PurePixelWallpaper \
    tb132fu_audio_hal_pcm16 \
    tb132fu_audio_primary_framefix \
    tb132fu_audio_primary_pcm16 \
    Updater \
    timeInStateLegacy.bpf \
    TB132FUFrameworkDisplayPowerOverlay \
    TB132FULenovoPenImeDefaultsOverlay \
    TB132FUSettingsOverlay \
    TB132FUSettingsProviderDefaultsOverlay \
    TB132FUSystemUIAodOverlay

PRODUCT_SYSTEM_PROPERTIES += \
    ro.purepixel.audio_policy.product_override=true \
    persist.adb.watchdog=0 \
    persist.sys.tb132fu.dt2w=1 \
    persist.sys.tb132fu.charge_limit=0 \
    ro.purepixel.harden.aee=1 \
    ro.purepixel.harden.factory=1 \
    ro.purepixel.harden.getgameserver=1 \
    ro.purepixel.harden.performance=1 \
    ro.purepixel.harden.vndservicemanager=0 \
    ro.bootanim.set_orientation_logical_0=ORIENTATION_90 \
    ro.updater.install_enabled=true \
    ro.face.sense_service=true \
    ro.bpf.platform_kver_override=5.10.0 \
    ro.charger_mode_autoboot=true \
    ro.custom.security_patch=$(PLATFORM_SECURITY_PATCH) \
    ro.enable_boot_charger_mode=false \
    ro.minui.pixel_format=BGRA_8888 \
    ro.product.charger.boot_min_cap=3 \
    ro.surface_flinger.has_wide_color_display=true \
    ro.surface_flinger.set_touch_timer_ms=1000 \
    ro.vendor.mtk_aod_support=1

# AOSP Test Harness Mode makes adbd arm a ten-minute no-client watchdog whose
# expiry directly reboots to the bootloader. Full recovery OTAs correctly
# preserve userdata, including a stale persist.sys.test_harness value left by
# development Setup Wizard qualification. Keep the consumer tablet fail-safe:
# this explicit property overrides that fallback without weakening ADB
# authentication or making either persistent property writable by shell.

# Pure Pixel's default is a static, event-driven wallpaper service that follows
# light/dark mode. Existing users retain their selected wallpaper; this default
# is applied only when Android initializes wallpaper state for a new user.

# Keep the standard AOSP charger as a low-battery fallback. The Lenovo
# bootloader normally owns the visible powered-off charging screen, but if it
# enters Android charger mode this contract automatically performs a full
# reboot at three percent while preventing a boot attempt below that threshold.
# Do not use init's in-place boot-from-charger transition: the retained MTK
# display stack can finish Android behind a stale Google boot surface unless
# LK and the panel are reinitialized by a real reboot.

# Lenovo's frozen vendor image selects the obsolete non-threaded SkiaGL
# backend. Android 17 always wraps RenderEngine in a worker thread, but passing
# Threaded::No to the inner Skia engine disables its external-buffer texture
# cache and forces SurfaceFlinger to re-import every client layer every frame.
# Product properties load after vendor properties, so override stale Lenovo
# values without modifying the preserved vendor partition. Lenovo advertises
# Virtual A/B even though its public firmware populates only slot A; Pure Pixel
# forces the classic recovery updater and never activates a B-side payload.
# base_system.mk caps a game without a frame-rate request at 60 fps; the panel
# runs 120 Hz, so the product value lifts that default to the panel rate.
PRODUCT_PRODUCT_PROPERTIES += \
    debug.renderengine.backend=skiaglthreaded \
    ro.build.ab_update=false \
    ro.surface_flinger.game_default_frame_rate_override=120 \
    ro.virtual_ab.compression.enabled=false \
    ro.virtual_ab.enabled=false \
    ro.virtual_ab.userspace.snapshots.enabled=false

# The unlocked boot state otherwise makes adbd treat an absent property as
# authentication disabled. Keep userdebug convenient for controlled bring-up,
# but require host-key authentication whenever a hardened user build enables
# USB debugging explicitly.
ifeq ($(TARGET_BUILD_VARIANT),user)
PRODUCT_SYSTEM_PROPERTIES += ro.adb.secure=1
endif

PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/audio/audio_policy_configuration_a2dp_offload_disabled.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/audio_policy_configuration_a2dp_offload_disabled.xml \
    $(LOCAL_PATH)/displayconfig/default.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/displayconfig/default.xml \
    $(LOCAL_PATH)/init.tb132fu.rc:$(TARGET_COPY_OUT_SYSTEM)/etc/init/init.tb132fu.rc \
    $(LOCAL_PATH)/permissions/privapp-permissions-lenovo-penservice.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/privapp-permissions-lenovo-penservice.xml \
    $(LOCAL_PATH)/sysconfig/tb132fu-aperture-app-lock-exempt.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/sysconfig/tb132fu-aperture-app-lock-exempt.xml \
    $(LOCAL_PATH)/sysconfig/tb132fu-pixel-ai-associations.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/sysconfig/tb132fu-pixel-ai-associations.xml \
    $(LOCAL_PATH)/etc/appcompat/compat_framework_overrides.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/appcompat/compat_framework_overrides.xml \
    $(LOCAL_PATH)/etc/pen/pen_config.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/pen/pen_config.xml \
    $(LOCAL_PATH)/prebuilt/pen_mono.wav:$(TARGET_COPY_OUT_PRODUCT)/media/audio/ui/pen_mono.wav \
    $(LOCAL_PATH)/prebuilt/pen_sound.ogg:$(TARGET_COPY_OUT_PRODUCT)/media/audio/ui/pen_sound.ogg \
    $(LOCAL_PATH)/tb132fu-no-telephony.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/tb132fu-no-telephony.xml \
    frameworks/native/data/etc/android.hardware.biometrics.face.xml:$(TARGET_COPY_OUT_SYSTEM_EXT)/etc/permissions/android.hardware.biometrics.face.xml \
    packages/wallpapers/LivePicker/android.software.live_wallpaper.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/android.software.live_wallpaper.xml \
    frameworks/native/data/etc/android.software.freeform_window_management.xml:$(TARGET_COPY_OUT_PRODUCT)/etc/permissions/android.software.freeform_window_management.xml

TARGET_SYSTEM_PROP := $(LOCAL_PATH)/system.prop
