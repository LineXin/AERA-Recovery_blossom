#
# Copyright (C) 2026 The AERA Recovery Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Device-specific AERA recovery configuration for Xiaomi blossom (MT6765).

# Maintainer
AERA_MAINTAINER := LineXin

# Wi-Fi
# Enables wpa_supplicant, wpa_cli and dhcptool in the recovery ramdisk.
# The MT6631 driver modules and firmware are shipped in recovery/root and
# brought up by init.recovery.wifi.rc.
AERA_ENABLE_WLAN := 1

# Prebuilt kernel
# The ramdisk carries MTK WLAN modules built for the stock 4.19.127 kernel,
# so recovery must use that exact prebuilt kernel.
AERA_FORCE_PREBUILT_KERNEL := 1

# Apex
AERA_EXCLUDE_APEX := true

# Partition tools
AERA_ENABLE_ALL_PARTITION_TOOLS := 1

# Fastbootd
AERA_INCLUDE_FASTBOOTD := true

# Data handling
AERA_UNBIND_SDCARD_F2FS := 1
AERA_WIPE_METADATA_AFTER_DATAFORMAT := 1
AERA_BIND_MOUNT_SDCARD_ON_FORMAT := 1
AERA_UNMOUNT_SDCARDS_BEFORE_REBOOT := 1

# Recovery behaviour
AERA_NO_TREBLE_COMPATIBILITY_CHECK := 1
AERA_USE_LOCKSCREEN_BUTTON := 1
AERA_ENABLE_FRP_WIPE := 1
AERA_BLOCK_OPERATIONS_AFTER_ROM_FLASH := 1
AERA_LOOP_DEVICE_ERRORS_TO_LOG := 1
AERA_OPTIONS_LIST_NUM := 11
AERA_QUICK_BACKUP_LIST := /boot;/data;
AERA_DEFAULT_TIMEZONE := GMT0;BST,M3.5.0,M10.5.0
