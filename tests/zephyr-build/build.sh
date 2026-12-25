#!/usr/bin/env bash
# Build real Zephyr firmware inside the zephyr image, as a project would:
#   - hello_world for NUCLEO-F411RE (STM32F411, Cortex-M4)
#   - hello_world for STM32F4 Discovery, run headless in Renode (renode-sim.sh)
#   - hello_world for ESP32 (Xtensa)
#   - MCUboot + smp_svr with sysbuild for NUCLEO-F411RE, swap-using-scratch,
#     ECDSA P-256, custom flash layout
# Usage (inside the image, repo tests mounted at /tests):
#   bash /tests/zephyr-build/build.sh
set -euo pipefail

here=/tests/zephyr-build
ws="${ZEPHYR_WS:-$HOME/zephyr-ws}"

mkdir -p "$ws/manifest"
cp "$here/west.yml" "$ws/manifest/west.yml"
cd "$ws"
[ -d .west ] || west init -l manifest
west update --narrow -o=--depth=1

echo "::group::hello_world nucleo_f411re"
west build -p -b nucleo_f411re -d build/f411-hello zephyr/samples/hello_world
echo "::endgroup::"

echo "::group::hello_world stm32f4_disco (for Renode)"
west build -p -b stm32f4_disco -d build/f4disco-hello zephyr/samples/hello_world
echo "::endgroup::"

echo "::group::hello_world esp32"
west build -p -b esp32_devkitc/esp32/procpu -d build/esp32-hello zephyr/samples/hello_world
echo "::endgroup::"

echo "::group::MCUboot + smp_svr nucleo_f411re"
west build -p -b nucleo_f411re --sysbuild -d build/f411-smp zephyr/samples/subsys/mgmt/mcumgr/smp_svr -- \
    -DSB_CONFIG_MCUBOOT_MODE_SWAP_SCRATCH=y \
    -DSB_CONFIG_BOOT_SIGNATURE_TYPE_ECDSA_P256=y \
    -Dmcuboot_EXTRA_DTC_OVERLAY_FILE="$here/nucleo_f411re_partitions.overlay" \
    -Dsmp_svr_EXTRA_DTC_OVERLAY_FILE="$here/nucleo_f411re_partitions.overlay;$here/nucleo_f411re_app.overlay" \
    -Dsmp_svr_EXTRA_CONF_FILE=serial.conf
echo "::endgroup::"

# Check the outputs, not just the exit codes.
test -s build/f411-hello/zephyr/zephyr.bin
test -s build/esp32-hello/zephyr/zephyr.bin
test -s build/f411-smp/mcuboot/zephyr/zephyr.bin
grep -qx 'CONFIG_FLASH_LOAD_OFFSET=0x0'     build/f411-smp/mcuboot/zephyr/.config   # MCUboot at the start of flash
grep -qx 'CONFIG_FLASH_LOAD_OFFSET=0x20000' build/f411-smp/smp_svr/zephyr/.config   # app in slot0
grep -qx 'CONFIG_BOOT_SWAP_USING_SCRATCH=y' build/f411-smp/mcuboot/zephyr/.config
grep -qx 'CONFIG_BOOT_SIGNATURE_TYPE_ECDSA_P256=y' build/f411-smp/mcuboot/zephyr/.config
# Signed with MCUboot's public development key: fine for CI, never for a product.
imgtool verify -k bootloader/mcuboot/root-ec-p256.pem build/f411-smp/smp_svr/zephyr/zephyr.signed.bin

# Run the STM32F4 Discovery image headless in Renode and check the UART output.
bash "$here/renode-sim.sh" build/f4disco-hello/zephyr/zephyr.elf "Hello World! stm32f4_disco"

echo "zephyr samples: OK"
