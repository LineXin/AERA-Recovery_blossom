#
# This file is part of the AERA Recovery Project
# Copyright (C) 2026 The AERA Recovery Project
#
# AERA is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#

FDEVICE="blossom"

aera_get_target_device() {
    export script_path="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
    if echo "$script_path" | grep -q "/$FDEVICE$"; then
        AERA_BUILD_DEVICE="$FDEVICE"
    elif echo "$0" | grep -q "$FDEVICE"; then
        AERA_BUILD_DEVICE="$FDEVICE"
    fi
}

if [ -z "$AERA_BUILD_DEVICE" ]; then
    aera_get_target_device
fi

if [ "$AERA_BUILD_DEVICE" = "$FDEVICE" ]; then
    echo "Detected build device: $AERA_BUILD_DEVICE"

    export LC_ALL="C"
    export AERA_BUILD_STATUS=Unofficial
    export AERA_BUILD_TYPE=Beta

    # Legacy device: no A/B slots, dynamic partitions inside super.
    export AERA_RECOVERY_SYSTEM_PARTITION="/dev/block/mapper/system"
    export AERA_RECOVERY_VENDOR_PARTITION="/dev/block/mapper/vendor"

    # Compression binaries and tools
    export AERA_USE_BASH_SHELL=1
    export AERA_USE_NANO_EDITOR=1
    export AERA_USE_TAR_BINARY=1
    export AERA_USE_LZ4_BINARY=1
    export AERA_USE_SED_BINARY=1
    export AERA_USE_XZ_UTILS=1
    export AERA_USE_ZSTD_BINARY=1
    export AERA_DELETE_AROMAFM=1
    export AERA_REMOVE_AAPT=1
    export AERA_USE_BUSYBOX_BINARY=1
    export AERA_USE_GREP_BINARY=1

    # Recovery settings
    export AERA_SETTINGS_ROOT_DIRECTORY="/persist"
    export AERA_ALLOW_EARLY_SETTINGS_LOAD=1
    unset AERA_VARIANT
    unset AERA_MAINTAINER_PATCH_VERSION
else
    echo "I: vendorsetup.sh skipped; device mismatch or environment issue."
fi
