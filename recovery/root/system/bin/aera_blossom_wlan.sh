#!/system/bin/sh
# Bring up MediaTek MT6631 (CONSYS_6765) Wi-Fi inside AERA recovery.
#
# The sashimi kernel (4.19.325) has cfg80211/mac80211 and the MTK WLAN driver
# (wmt + gen4m) built into the kernel, so /dev/wmtWifi exists at boot. Writing
# "STA" to /dev/wmtWifi powers the connectivity subsystem, downloads firmware
# and brings up wlan0.
#
# Fallback for a kernel that ships the driver as modules (stock 4.19.127):
#   wmt_drv.ko -> wmt_chrdev_wifi.ko -> wlan_drv_gen4m.ko

PATH=/system/bin:/sbin:/vendor/bin
export PATH
LOG=/tmp/aera_blossom_wlan.log

log() {
    echo "[aera-blossom-wlan] uptime=$(cut -d ' ' -f 1 /proc/uptime) $*" >> "$LOG"
    echo "[aera-blossom-wlan] $*" > /dev/kmsg 2>/dev/null || true
}
fail() { log "STOP: $*"; setprop sys.aera.wlan.up 0 2>/dev/null || true; exit 1; }
prop() { getprop "$1" 2>/dev/null; }

loaded() {
    grep -q "^$1 " /proc/modules 2>/dev/null
}

load_mod() {
    mod="$1"
    name="${mod%.ko}"
    loaded "$name" && return 0
    for d in /vendor/lib/modules /tmp/vendor/lib/modules /lib/modules /vendor/lib/modules/1.1; do
        if [ -f "$d/$mod" ]; then
            if insmod "$d/$mod" 2>> "$LOG"; then
                log "loaded $mod from $d"
                return 0
            fi
            log "insmod $d/$mod failed"
        fi
    done
    return 1
}

# Do not bring up Wi-Fi while fastbootd owns the USB/UI state
if [ "$(prop ro.aera.fastbootd)" = 1 ] || [ "$(prop ro.aera.fastbootd)" = true ] || \
   [ "$(prop sys.usb.config.aera_fastbootd)" = 1 ]; then
    log "fastbootd: skipping WLAN"
    exit 0
fi

if [ -e /sys/class/net/wlan0 ]; then
    log "wlan0 already present; skipping driver init"
else
    # Firmware files live in /vendor/firmware on the recovery ramdisk.
    FWDIR=/vendor/firmware
    [ -d "$FWDIR" ] || fail "missing $FWDIR"
    if [ -w /sys/module/firmware_class/parameters/path ]; then
        echo -n "$FWDIR" > /sys/module/firmware_class/parameters/path 2>/dev/null
    fi

    # Built-in driver: /dev/wmtWifi is created by the kernel before init.
    wait=0
    while [ "$wait" -lt 30 ] && [ ! -c /dev/wmtWifi ]; do
        sleep 0.1
        wait=$((wait + 1))
    done
    if [ -c /dev/wmtWifi ]; then
        log "WLAN driver is built into the kernel"
    else
        log "loading MT6631 WLAN modules"
        load_mod wmt_drv.ko || fail "cannot load wmt_drv.ko"
        load_mod wmt_chrdev_wifi.ko || fail "cannot load wmt_chrdev_wifi.ko"
        load_mod wlan_drv_gen4m.ko || fail "cannot load wlan_drv_gen4m.ko"

        count=0
        while [ "$count" -lt 50 ] && [ ! -c /dev/wmtWifi ]; do
            sleep 0.1
            count=$((count + 1))
        done
    fi
    [ -c /dev/wmtWifi ] || fail "/dev/wmtWifi not created"

    log "powering up Wi-Fi (STA)"
    echo STA > /dev/wmtWifi 2>> "$LOG" || fail "writing STA to /dev/wmtWifi failed"

    count=0
    while [ "$count" -lt 200 ] && [ ! -e /sys/class/net/wlan0 ]; do
        sleep 0.1
        count=$((count + 1))
    done
    [ -e /sys/class/net/wlan0 ] || fail "wlan0 did not appear after 20s"
    log "wlan0 appeared after $((count / 10))s"
fi

# The MTK driver reads its MAC from NVRAM only in Android userspace. In
# recovery, set a stable locally administered MAC derived from ro.serialno
# so every scan/connection uses the same address for this device.
serial="$(prop ro.serialno)"
[ -n "$serial" ] || serial="$(prop ro.boot.serialno)"
if [ -n "$serial" ] && [ -r /sys/class/net/wlan0/address ]; then
    hex="$(printf '%s' "$serial" | od -An -tx1 2>/dev/null | tr -d ' \n' | cut -c1-10)"
    if [ -n "$hex" ]; then
        while [ "${#hex}" -lt 10 ]; do
            hex="${hex}0"
        done
        b1="$(printf '%s' "$hex" | cut -c1-2)"
        d=$(( (0x$b1 | 2) & 0xfe ))
        mac="$(printf '%02x:%s:%s:%s:%s:%s' "$d" \
            "$(printf '%s' "$hex" | cut -c3-4)" \
            "$(printf '%s' "$hex" | cut -c5-6)" \
            "$(printf '%s' "$hex" | cut -c7-8)" \
            "$(printf '%s' "$hex" | cut -c9-10)")"
        cur="$(cat /sys/class/net/wlan0/address 2>/dev/null)"
        if [ "$cur" != "$mac" ]; then
            # Recovery has toybox ifconfig but no ip command.
            ifconfig wlan0 down 2>> "$LOG"
            if ip link set dev wlan0 address "$mac" 2>> "$LOG"; then
                log "set MAC address $mac (was $cur)"
            elif ifconfig wlan0 hw ether "$mac" 2>> "$LOG"; then
                log "set MAC address $mac via ifconfig (was $cur)"
            else
                log "could not set MAC address $mac"
            fi
        fi
    fi
fi

# wlan0 is created down; bring it up before starting wpa_supplicant.
if ! ifconfig wlan0 up 2>> "$LOG"; then
    log "warning: could not bring wlan0 up"
fi

log "WLAN ready; publishing wifi.driver.ready"
if [ "$(prop wifi.driver.ready)" != true ]; then
    setprop wifi.driver.ready true || fail "cannot set wifi.driver.ready"
fi
exit 0
