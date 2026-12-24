# AERA Recovery для Xiaomi blossom (Redmi 9A / 9C / 9AT / 10A / 9i)

Дерево устройства `device/xiaomi/blossom` для [AERA Recovery](https://github.com/AERA-Recovery/android_manifest) (ветка `aera-16.0`).

Поддерживаемые модели: `blossom`, `dandelion`, `angelica`, `angelican`, `cattail`, `angelicain` (SoC MediaTek MT6765 + Wi-Fi/BT MT6631).

За основу взято дерево TeamWin `android_device_xiaomi_blossom` (TWRP), переведённое на соглашения AERA (`AERA_*`, `lunch twrp_blossom-eng`, `aera_blossom.mk`, `vendorsetup.sh`).

## Что исправлено с WLAN

В дереве TeamWin Wi-Fi в рекавери не работал: recovery использовал ядро `4.19.248-niigo`, а готовых WLAN-модулей под него нет. Драйвер MTK загружается модулями (`CONFIG_MODVERSIONS=y`), поэтому ядро, модули и прошивка должны быть от одной сборки.

Сейчас в дереве согласованный набор:

| Компонент | Файл |
| --- | --- |
| Ядро (стоковое Xiaomi, `4.19.127-perf-g7288046673d5`) | `prebuilt/Image.gz` |
| DTB / DTBO | `prebuilt/dtb/mt6765.dtb`, `prebuilt/dtbo.img` |
| Модули WLAN (vermagic `4.19.127-perf-g7288046673d5 ... modversions aarch64`) | `recovery/root/vendor/lib/modules/{wmt_drv.ko,wmt_chrdev_wifi.ko,wlan_drv_gen4m.ko}` |
| Прошивка CONSYS/MT6631 | `recovery/root/vendor/firmware/{WMT_SOC.cfg,BT_FW.cfg,soc1_0_patch_mcu_1_1_hdr.bin,soc1_0_ram_mcu_1_1_hdr.bin,soc1_0_ram_wifi_1_1_hdr.bin,WIFI_RAM_CODE_soc1_0_1_1.bin}` |
| Конфиги supplicant | `recovery/root/vendor/etc/wifi/` |
| Скрипт и init | `recovery/root/system/bin/aera_blossom_wlan.sh`, `init.recovery.wifi.rc`, `init.recovery.mt6765.rc` |

Порядок запуска (`init.recovery.wifi.rc` → `aera-blossom-wlan` на `on boot`):

1. `insmod wmt_drv.ko` → `wmt_chrdev_wifi.ko` → `wlan_drv_gen4m.ko`.
2. Раньше на `/sys/module/firmware_class/parameters/path` выставляется `/vendor/firmware`, каталог также прописан в `firmware_directories` в `ueventd.rc`.
3. В `/dev/wmtWifi` пишется `STA` — WMT включает CONSYS, драйвер загружает прошивку и создаёт `wlan0`.
4. Скрипт ждёт `/sys/class/net/wlan0` (до 20 с) и назначает стабильный локально администрируемый MAC из `ro.serialno` (в рекавери драйвер не читает NVRAM, иначе MAC случайный).
5. Ставится `wifi.driver.ready=true`, init создаёт `/tmp/recovery/sockets` и запускает `wpa_supplicant` с `/vendor/etc/wifi/wpa_supplicant.conf` (`ctrl_interface=/tmp/recovery/sockets`).
6. AERA при включении Wi-Fi ставит `sys.aera.wlan.up=1` и ждёт `init.svc.wpa_supplicant=running`; триггер в `init.recovery.wifi.rc` сбрасывает свойство и (пере)запускает supplicant.

AERA-опции WLAN включаются через `AERA_ENABLE_WLAN := 1` в `aera_blossom.mk`. `AERA_LOAD_VENDOR_MODULES` не используется — модули грузит только наш скрипт, чтобы не подхватить несовместимые модули из `/vendor`.

## Важно про ядро

`prebuilt/Image.gz` и модули в `recovery/root/vendor/lib/modules` — единый комплект. Нельзя заменить ядро (например, на niigo `4.19.248`), не заменив модули на собранные под него. Провертка vermagic:

```bash
modinfo -F vermagic recovery/root/vendor/lib/modules/wlan_drv_gen4m.ko
# 4.19.127-perf-g7288046673d5 SMP preempt mod_unload modversions aarch64
```

## Сборка

Требования: Linux x86_64, `repo`, `git`, ~300+ ГБ на диске, 16+ ГБ RAM (рекомендуется 32 ГБ), JDK для AOSP 16.

Из корня этого репозитория (рядом с каталогом `blossom-aera`):

```bash
chmod +x build_blossom.sh
./build_blossom.sh
```

Скрипт делает:

```bash
repo init -u https://github.com/AERA-Recovery/android_manifest.git -b aera-16.0
repo sync -c --force-sync --no-clone-bundle --no-tags -j$(nproc)
cp -a blossom-aera aera/device/xiaomi/blossom
cd aera
source build/envsetup.sh
lunch twrp_blossom-eng
mka adbd recoveryimage -j$(nproc)
```

Результат: `aera/out/target/product/blossom/recovery.img`.

Ручная сборка без скрипта — те же команды; дерево устройства должно лежать в `device/xiaomi/blossom`.

## Прошивка и проверка

```bash
adb reboot bootloader
fastboot flash recovery out/target/product/blossom/recovery.img
fastboot reboot recovery
```

Что проверить на устройстве:

- рекавери загружается, работает тач, экран, ADB/MTP;
- Wi-Fi: в меню AERA включить Wi-Fi, найти сети, подключиться (пароль/скан), проверить `ip addr show wlan0`;
- если Wi-Fi не поднялся, снять логи (см. ниже).

## Отладка WLAN

```bash
adb shell cat /tmp/aera_blossom_wlan.log
adb shell getprop wifi.driver.ready
adb shell getprop init.svc.wpa_supplicant
adb shell lsmod
adb shell ls /sys/class/net
adb shell cat /sys/class/net/wlan0/address
adb shell dmesg | grep -iE 'wlan|wmt|mtk|hotknot|gen4m'
adb shell netstat -ln 2>/dev/null | grep recovery   # или ls -l /tmp/recovery/sockets
adb shell /system/bin/wpa_cli -p /tmp/recovery/sockets -i wlan0 status
```

Возможные причины:

- `insmod ... failed` — ядро не совпадает с модулями (vermagic) или модуль не скопирован в ramdisk;
- `wlan0 did not appear` — не загрузилась прошивка (проверить наличие файлов в `/vendor/firmware` и dmesg `request_firmware`), либо WMT не включил CONSYS;
- supplicant не видит wlan0 — проверить `/tmp/recovery/sockets` и права (`0777 root root`).

## Файлы

```
BoardConfig.mk        AERA/board-конфиг, prebuilt-ядро, AVB, dynamic partitions
aera_blossom.mk       AERA-опции устройства (WLAN, partition tools, UI)
device.mk             пакеты/свойства рекавери (gatekeeper/keymaster beanpod, USB, TEE)
twrp_blossom.mk       продукт twrp_blossom, модель/бренд
AndroidProducts.mk    lunch-цели twrp_blossom-user/userdebug/eng
vendorsetup.sh        окружение AERA (утилиты, каталог настроек /persist)
```
