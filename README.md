# AERA Recovery for Xiaomi blossom (Redmi 9A / 9C / 9AT / 10A / 9i)

Device tree `device/xiaomi/blossom` for [AERA Recovery](https://github.com/AERA-Recovery/android_manifest) (branch `aera-16.0`).

Supported models: `blossom`, `dandelion`, `angelica`, `angelican`, `cattail`, `angelicain` (MediaTek MT6765 SoC + MT6631 Wi-Fi/BT).

The tree is based on the TeamWin `android_device_xiaomi_blossom` tree (TWRP), converted to AERA conventions (`AERA_*`, `lunch twrp_blossom-bp2a-eng`, `aera_blossom.mk`, `vendorsetup.sh`).

## WLAN fix

Wi-Fi did not work in recovery with the TeamWin tree: recovery used kernel `4.19.248-niigo`, and no ready WLAN modules exist for it. The MTK driver loads as modules (`CONFIG_MODVERSIONS=y`), so the kernel, modules and firmware must come from one build.

The tree now ships a matching set:

| Component | File |
| --- | --- |
| Kernel (stock Xiaomi, `4.19.127-perf-g7288046673d5`) | `prebuilt/Image.gz` |
| DTB / DTBO | `prebuilt/dtb/mt6765.dtb`, `prebuilt/dtbo.img` |
| WLAN modules (vermagic `4.19.127-perf-g7288046673d5 ... modversions aarch64`) | `recovery/root/vendor/lib/modules/{wmt_drv.ko,wmt_chrdev_wifi.ko,wlan_drv_gen4m.ko}` |
| CONSYS/MT6631 firmware | `recovery/root/vendor/firmware/{WMT_SOC.cfg,BT_FW.cfg,soc1_0_patch_mcu_1_1_hdr.bin,soc1_0_ram_mcu_1_1_hdr.bin,soc1_0_ram_wifi_1_1_hdr.bin,WIFI_RAM_CODE_soc1_0_1_1.bin}` |
| Supplicant configs | `recovery/root/vendor/etc/wifi/` |
| Script and init | `recovery/root/system/bin/aera_blossom_wlan.sh`, `init.recovery.wifi.rc`, `init.recovery.mt6765.rc` |

Start sequence (`init.recovery.wifi.rc` -> `aera-blossom-wlan` on `on boot`):

1. `insmod wmt_drv.ko` -> `wmt_chrdev_wifi.ko` -> `wlan_drv_gen4m.ko`.
2. First, set `/sys/module/firmware_class/parameters/path` to `/vendor/firmware`; the same directory is listed in `firmware_directories` in `ueventd.rc`.
3. Write `STA` to `/dev/wmtWifi`. WMT turns on CONSYS, the driver loads the firmware and creates `wlan0`.
4. The script waits for `/sys/class/net/wlan0` (up to 20 s) and sets a stable locally administered MAC from `ro.serialno` (in recovery the driver does not read NVRAM, so the MAC would be random otherwise).
5. The script sets `wifi.driver.ready=true`; init creates `/tmp/recovery/sockets` and starts `wpa_supplicant` with `/vendor/etc/wifi/wpa_supplicant.conf` (`ctrl_interface=/tmp/recovery/sockets`).
6. When Wi-Fi is enabled, AERA sets `sys.aera.wlan.up=1` and waits for `init.svc.wpa_supplicant=running`. A trigger in `init.recovery.wifi.rc` clears the property and (re)starts supplicant.

The AERA WLAN options are enabled by `AERA_ENABLE_WLAN := 1` in `aera_blossom.mk`. `AERA_LOAD_VENDOR_MODULES` is not used: only our script loads modules, so it does not pick up incompatible modules from `/vendor`.

## Kernel note

`prebuilt/Image.gz` and the modules in `recovery/root/vendor/lib/modules` are one set. Do not replace the kernel (for example with niigo `4.19.248`) without also replacing the modules with modules built for it. Check vermagic:

```bash
modinfo -F vermagic recovery/root/vendor/lib/modules/wlan_drv_gen4m.ko
# 4.19.127-perf-g7288046673d5 SMP preempt mod_unload modversions aarch64
```

## Build locally

Requirements: Linux x86_64, `repo`, `git`, ~300+ GB of disk, 16+ GB RAM (32 GB recommended), JDK for AOSP 16.

Use the helper script `build_blossom.sh` if you have it, or run the commands directly:

```bash
mkdir -p aera && cd aera
repo init -u https://github.com/AERA-Recovery/android_manifest.git -b aera-16.0
repo sync -c --force-sync --no-clone-bundle --no-tags -j$(nproc)
git clone https://github.com/LineXin/AERA-Recovery_blossom.git -b main device/xiaomi/blossom
source build/envsetup.sh
lunch twrp_blossom-bp2a-eng
mka adbd recoveryimage -j$(nproc)
```

Output: `out/target/product/blossom/recovery.img`.

Keep the device tree in `device/xiaomi/blossom`.

## Build with GitHub Actions

Workflow file: `.github/workflows/build.yml`.

- Runs on `workflow_dispatch` and on every push to `main`.
- Uses `ubuntu-latest`, frees disk space (slimhub, maximize-build-space with removals and a larger root reserve), sets up zram.
- Syncs the AERA `aera-16.0` manifest, checks out this repo into `device/xiaomi/blossom`, removes `.git` metadata and `.repo` to free disk, runs `lunch twrp_blossom-bp2a-eng` and `mka adbd recoveryimage`.
- No ccache: on a fresh runner it only uses disk and does not fit into the root reserve.
- Uploads `recovery.img` as a workflow artifact named `aera-recovery-blossom`.
- On a tag push, also attaches `recovery.img` to a GitHub Release.

Note: the full Android 16 source tree is large. GitHub-hosted runners have limited disk and RAM. If sync runs out of space or the build runs out of memory, use a larger or self-hosted runner.

## Flash and check

```bash
adb reboot bootloader
fastboot flash recovery out/target/product/blossom/recovery.img
fastboot reboot recovery
```

Check on the device:

- recovery boots; touch, display and ADB/MTP work;
- Wi-Fi: enable Wi-Fi in the AERA menu, scan for networks, connect (password/scan), check `ip addr show wlan0`;
- if Wi-Fi does not come up, collect logs (see below).

## WLAN debug

```bash
adb shell cat /tmp/aera_blossom_wlan.log
adb shell getprop wifi.driver.ready
adb shell getprop init.svc.wpa_supplicant
adb shell lsmod
adb shell ls /sys/class/net
adb shell cat /sys/class/net/wlan0/address
adb shell dmesg | grep -iE 'wlan|wmt|mtk|hotknot|gen4m'
adb shell netstat -ln 2>/dev/null | grep recovery   # or ls -l /tmp/recovery/sockets
adb shell /system/bin/wpa_cli -p /tmp/recovery/sockets -i wlan0 status
```

Possible causes:

- `insmod ... failed`: the kernel and modules do not match (vermagic), or a module is missing from the ramdisk;
- `wlan0 did not appear`: firmware did not load (check files in `/vendor/firmware` and `request_firmware` in dmesg), or WMT did not turn on CONSYS;
- supplicant does not see wlan0: check `/tmp/recovery/sockets` and its permissions (`0777 root root`).

## Files

```
BoardConfig.mk        AERA/board config, prebuilt kernel, AVB, dynamic partitions
aera_blossom.mk       AERA device options (WLAN, partition tools, UI)
device.mk             recovery packages/properties (gatekeeper/keymaster beanpod, USB, TEE)
twrp_blossom.mk       twrp_blossom product, model/brand
AndroidProducts.mk    lunch targets twrp_blossom-bp2a-user/userdebug/eng
vendorsetup.sh        AERA environment (tools, settings directory /persist)
.github/workflows/build.yml   GitHub Actions build workflow
```
