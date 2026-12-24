#
# Copyright (C) 2023 The OrangeFox Recovery Project
# Copyright (C) 2026 The AERA Recovery Project
#
# SPDX-License-Identifier: Apache-2.0
#

DEVICE_PATH := device/xiaomi/blossom

# Inherit from those products. Most specific first.
$(call inherit-product, $(SRC_TARGET_DIR)/product/aosp_base.mk)
$(call inherit-product, $(SRC_TARGET_DIR)/product/core_64_bit.mk)

# Inherit from our custom product configuration
$(call inherit-product, vendor/twrp/config/common.mk)

# Inherit from blossom device
$(call inherit-product, $(DEVICE_PATH)/device.mk)

# Device identifier. This must come after all inclusions
PRODUCT_DEVICE := blossom
PRODUCT_NAME := twrp_blossom
PRODUCT_BRAND := Redmi
PRODUCT_MODEL := Redmi Blossom
PRODUCT_MANUFACTURER := xiaomi

# Status bar
ifneq ($(OF_HIDE_NOTCH),1)
    AERA_STATUS_ICONS_ALIGN := center
    AERA_CLOCK_POS := 70
endif
