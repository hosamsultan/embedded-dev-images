#!/usr/bin/env bash
# Build real Zephyr firmware inside the zephyr image, as a project would:
#   - hello_world for NUCLEO-F411RE (STM32F411, Cortex-M4)
#   - MISRA C:2012 check of that build (cppcheck), report only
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

# The steps of docs/static-analysis.md. Findings are only printed (upstream sample
# code); a command that fails or cannot parse the sources does fail the test.
echo "::group::MISRA check hello_world nucleo_f411re"
b=build/f411-hello
read -ra cc <<<"$(python3 -c 'import json, sys
db = json.load(open(sys.argv[1]))
cmd = next(e["command"] for e in db if e["file"].endswith(".c")).split()
print(cmd[0], *[a for a in cmd[1:] if a.startswith(("-m", "-std=", "-specs=", "--sysroot="))])
' "$b/compile_commands.json")"
printf '#include <stdint.h>\n#include <limits.h>\n' | "${cc[@]}" -dM -E -xc - >"$b/cppcheck-compiler.h"
echo '#define __asm__(...)' >>"$b/cppcheck-compiler.h"
# Everything below "error" severity is hidden in Zephyr, module and generated code. Parse
# errors (syntaxError, preprocessorErrorDirective) stay visible on purpose: they stop the
# analysis of the whole source file.
cppcheck --errorlist | python3 -c 'import sys, xml.etree.ElementTree as ET
ids = {e.get("id") for e in ET.parse(sys.stdin).iter("error") if e.get("severity") != "error"}
dirs = ["zephyr/" + d for d in ("include", "arch", "soc", "lib", "drivers", "subsys", "modules")]
for i in sorted(ids) + ["misra-*"]:
    for d in dirs + ["modules", "build"]:
        print(f"{i}:{d}/*")
' >"$b/third-party-suppressions.txt"
mkdir -p "$b/cppcheck"
cppcheck \
    --project="$b/compile_commands.json" \
    --file-filter='*/samples/hello_world/src/*' \
    --cppcheck-build-dir="$b/cppcheck" \
    --platform=arm32-wchar_t4 \
    --include="$b/cppcheck-compiler.h" \
    --include="$b/zephyr/include/generated/zephyr/autoconf.h" \
    --addon=misra --enable=style \
    --inline-suppr \
    --suppressions-list="$b/third-party-suppressions.txt" \
    --suppress=missingIncludeSystem \
    --template='{file}:{line}: {severity}: {id}: {message}' --template-location='' \
    2>&1 | tee "$b/cppcheck.log"
if grep -E ': (syntaxError|preprocessorErrorDirective|internalError|unknownMacro):' "$b/cppcheck.log"; then
    echo "cppcheck could not analyse the sources"
    exit 1
fi
# hello_world calls printf(): no MISRA finding at all means the addon did not run.
grep -q 'src/main.c:.*: misra-c2012-' "$b/cppcheck.log"
echo "findings: $(grep -cE ': (style|warning|error|performance|portability): ' "$b/cppcheck.log")"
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
