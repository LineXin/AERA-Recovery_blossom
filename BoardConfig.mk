#
# Copyright (C) 2023 The OrangeFox Recovery Project
# Copyright (C) 2026 The AERA Recovery Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/blossom

# For building with minimal manifest
ALLOW_MISSING_DEPENDENCIES := true

# Recovery is native-only; skip dexpreopt to cut Soong analysis memory.
WITH_DEXPREOPT := false

# The VTS/TVTS projects are trimmed from the tree, but kept modules still
# declare compatibility_suites for them. Give those suites an output path
# inside OUT_DIR so make can copy their host shared libraries.
COMPATIBILITY_TESTCASES_OUT_vts := $(OUT_DIR)/host/linux-x86/vts/android-vts/testcases
COMPATIBILITY_TESTCASES_OUT_INCLUDE_MODULE_FOLDER_vts := true
COMPATIBILITY_TESTCASES_OUT_tvts := $(OUT_DIR)/host/linux-x86/tvts/android-tvts/testcases
COMPATIBILITY_TESTCASES_OUT_INCLUDE_MODULE_FOLDER_tvts := true

# Architecture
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

# Asserts
TARGET_OTA_ASSERT_DEVICE := blossom,dandelion,angelica,angelican,cattail,angelicain
HA_TARGET_DEVICES := dandelion,angelica,angelican,cattail,angelicain,blossom

# Bootloader
TARGET_BOOTLOADER_BOARD_NAME := blossom
TARGET_NO_BOOTLOADER := true

# Build
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_PREBUILT_ELF_FILES := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true

# Kernel
# Sashimi kernel for MT6765 (4.19.325-cip135-st19-sashimi), built from
# zyexro/sashimi_kernel_xiaomi_blossom (branch sashimi, blossom_defconfig).
# The CI workflow installs Image.gz, mt6765.dtb and dtbo.img from the
# zyexro/android_device_xiaomi_blossom-kernel prebuilt repo before the build.
# This kernel has the MTK WLAN driver (gen4m + wmt, MT6631) built in, and it
# carries the newer fscrypt/crypto support used by Android 16/17 data.
# The stock 4.19.127 WLAN modules in recovery/root/vendor/lib/modules are only
# a fallback for a kernel that ships them separately.
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,64N2
# The stock bootloader does not pass a hardware name to recovery, so init
# falls back to ro.hardware=unknown and skips /init.recovery.mt6765.rc
# (which imports the WLAN rules). Keep the stock platform name here.
BOARD_KERNEL_CMDLINE += androidboot.hardware=mt6765
BOARD_KERNEL_CMDLINE += androidboot.selinux=permissive
BOARD_KERNEL_CMDLINE += androidboot.init_fatal_reboot_target=bootloader
BOARD_KERNEL_CMDLINE += kpti=off
BOARD_KERNEL_CMDLINE += quiet loglevel=3
BOARD_KERNEL_CMDLINE += cgroup_disable=pressure
BOARD_KERNEL_CMDLINE += cgroup.memory=nokmem,nosocket
BOARD_KERNEL_CMDLINE += nodebugmon
BOARD_KERNEL_CMDLINE += noirqdebug

BOARD_KERNEL_BASE := 0x40078000
BOARD_KERNEL_PAGESIZE := 2048
BOARD_RAMDISK_OFFSET := 0x11a88000
BOARD_KERNEL_TAGS_OFFSET := 0x07808000
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_KERNEL_SECOND_OFFSET := 0x00e88000
BOARD_DTB_OFFSET := 0x07808000

BOARD_BOOTIMG_HEADER_VERSION := 2
BOARD_INCLUDE_DTB_IN_BOOTIMG := true
BOARD_INCLUDE_RECOVERY_DTBO := true
BOARD_KERNEL_IMAGE_NAME := Image.gz
BOARD_KERNEL_SEPARATED_DTBO := true

BOARD_PREBUILT_DTBIMAGE_DIR := $(DEVICE_PATH)/prebuilt/dtb
BOARD_PREBUILT_DTBOIMAGE := $(DEVICE_PATH)/prebuilt/dtbo.img
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/prebuilt/Image.gz

BOARD_MKBOOTIMG_ARGS += --base $(BOARD_KERNEL_BASE)
BOARD_MKBOOTIMG_ARGS += --pagesize $(BOARD_KERNEL_PAGESIZE)
BOARD_MKBOOTIMG_ARGS += --ramdisk_offset $(BOARD_RAMDISK_OFFSET)
BOARD_MKBOOTIMG_ARGS += --tags_offset $(BOARD_KERNEL_TAGS_OFFSET)
BOARD_MKBOOTIMG_ARGS += --kernel_offset $(BOARD_KERNEL_OFFSET)
BOARD_MKBOOTIMG_ARGS += --second_offset $(BOARD_KERNEL_SECOND_OFFSET)
BOARD_MKBOOTIMG_ARGS += --dtb_offset $(BOARD_DTB_OFFSET)
BOARD_MKBOOTIMG_ARGS += --header_version $(BOARD_BOOTIMG_HEADER_VERSION)

# Metadata
BOARD_USES_METADATA_PARTITION := true

# Partitions
BOARD_FLASH_BLOCK_SIZE := 131072
BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_RECOVERYIMAGE_PARTITION_SIZE := 67108864
BOARD_DTBOIMG_PARTITION_SIZE := 8388608
BOARD_CACHEIMAGE_PARTITION_SIZE := 452984832

BOARD_SUPER_PARTITION_SIZE := 4831838208
BOARD_SUPER_PARTITION_GROUPS := xiaomi_dynamic_partitions
BOARD_XIAOMI_DYNAMIC_PARTITIONS_PARTITION_LIST := \
    system \
    vendor \
    product
BOARD_XIAOMI_DYNAMIC_PARTITIONS_SIZE := 4831834112

BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_SYSTEMIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_VENDORIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE := ext4

TARGET_COPY_OUT_VENDOR := vendor
TARGET_COPY_OUT_PRODUCT := product

# Platform
TARGET_BOARD_PLATFORM := mt6765

# Recovery
RECOVERY_SDCARD_ON_DATA := true
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true

# AERA UI and tools
AERA_THEME := portrait_hdpi
AERA_FRAMERATE := 60
# Panel is 720x1600 (9:20). Render the 1440x3200 adaptive canvas and scale
# it down to the panel, so UI elements keep their designed size.
AERA_UI_ADAPTIVE_RESOLUTION := true
AERA_SCREEN_W := 1080
AERA_SCREEN_H := 2400
AERA_STATUS_H := 115
AERA_SCREEN_BLANK_ON_BOOT := true
AERA_INPUT_BLACKLIST := "hbtp_vm"
AERA_EXCLUDE_DEFAULT_USB_INIT := true
AERA_USE_TOOLBOX := true
AERA_INCLUDE_RESETPROP := true
AERA_INCLUDE_LIBRESETPROP := true
AERA_INCLUDE_NTFS_3G := true
AERA_INCLUDE_LOGCAT := true
AERA_BRIGHTNESS_PATH := "/sys/class/leds/lcd-backlight/brightness"
AERA_DEFAULT_BRIGHTNESS := 1024
AERA_MAX_BRIGHTNESS := 2047
TARGET_USES_MKE2FS := true
TARGET_USES_LOGD := true

# Crypto
AERA_INCLUDE_CRYPTO := true
AERA_INCLUDE_CRYPTO_FBE := true
AERA_DEFAULT_KEYMASTER_VERSION := 4.0
TW_FORCE_KEYMASTER_VER := true
TW_PREPARE_DATA_MEDIA_EARLY := true
AERA_SKIP_ADDITIONAL_FSTAB := true

# Security Patch
PLATFORM_SECURITY_PATCH := 2127-12-31
VENDOR_SECURITY_PATCH := $(PLATFORM_SECURITY_PATCH)
PLATFORM_VERSION := 99.87.36
PLATFORM_VERSION_LAST_STABLE := $(PLATFORM_VERSION)

BOARD_AVB_RECOVERY_ADD_HASH_FOOTER_ARGS += \
    --prop com.android.build.boot.os_version:$(PLATFORM_VERSION) \
    --prop com.android.build.boot.security_patch:$(PLATFORM_SECURITY_PATCH)

# Verified Boot
BOARD_AVB_ENABLE := true
BOARD_AVB_MAKE_VBMETA_IMAGE_ARGS += --flags 3

BOARD_AVB_RECOVERY_KEY_PATH := external/avb/test/data/testkey_rsa4096.pem
BOARD_AVB_RECOVERY_ALGORITHM := SHA256_RSA4096
BOARD_AVB_RECOVERY_ROLLBACK_INDEX := 1
BOARD_AVB_RECOVERY_ROLLBACK_INDEX_LOCATION := 1
