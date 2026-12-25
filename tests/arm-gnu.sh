#!/usr/bin/env bash
# Smoke test for the arm-gnu image: toolchain, debug tools and a bare-metal Cortex-M4 build.
set -euo pipefail

for tool in arm-none-eabi-gcc arm-none-eabi-size arm-none-eabi-objcopy arm-none-eabi-gdb \
            openocd st-flash st-info cmake ninja make; do
    command -v "$tool" >/dev/null || { echo "missing: $tool"; exit 1; }
done

arm-none-eabi-gcc --version | head -1
arm-none-eabi-gdb --version | head -1
openocd --version 2>&1 | head -1
st-flash --version
cmake --version | head -1
ninja --version

# OpenOCD must ship the STM32F4 target config.
[ -f /usr/share/openocd/scripts/target/stm32f4x.cfg ] || { echo "stm32f4x.cfg missing"; exit 1; }

# Build a minimal STM32F411 (Cortex-M4F, hard float) firmware.
src="$(dirname "$0")/arm-gnu-build"
out=$(mktemp -d)
flags=(-mcpu=cortex-m4 -mthumb -mfpu=fpv4-sp-d16 -mfloat-abi=hard -Os -g
       -ffunction-sections -fdata-sections -Wall -Wextra -Werror)
arm-none-eabi-gcc "${flags[@]}" -c "$src/startup.c" -o "$out/startup.o"
arm-none-eabi-gcc "${flags[@]}" -c "$src/main.c" -o "$out/main.o"
arm-none-eabi-gcc "${flags[@]}" --specs=nano.specs --specs=nosys.specs -nostartfiles \
    -T "$src/stm32f411.ld" -Wl,--gc-sections -Wl,-Map="$out/fw.map" \
    "$out/startup.o" "$out/main.o" -o "$out/fw.elf"
arm-none-eabi-objcopy -O binary "$out/fw.elf" "$out/fw.bin"
arm-none-eabi-size "$out/fw.elf"

file "$out/fw.elf" | grep -q "ELF 32-bit.*ARM, EABI5" || { echo "unexpected ELF: $(file "$out/fw.elf")"; exit 1; }
# "file" cannot tell the float ABI: read it from the build attributes (Tag_ABI_VFP_args = VFP registers).
arm-none-eabi-readelf -A "$out/fw.elf" | grep -q "Tag_ABI_VFP_args: VFP registers" \
    || { echo "firmware is not built for the hard-float ABI"; exit 1; }
[ -s "$out/fw.bin" ] || { echo "fw.bin is empty"; exit 1; }

# Vector table: initial SP = end of RAM, reset vector in flash with the Thumb bit set.
sp=$(od -An -tx4 -j0 -N4 "$out/fw.bin" | tr -d ' ')
reset=$(od -An -tx4 -j4 -N4 "$out/fw.bin" | tr -d ' ')
[ "$sp" = "20020000" ] || { echo "initial SP is 0x$sp, expected 0x20020000"; exit 1; }
reset_addr=$(arm-none-eabi-nm "$out/fw.elf" | awk '$3=="Reset_Handler"{print $1}')
[ "$reset" = "$(printf '%08x' $((0x$reset_addr | 1)))" ] || { echo "reset vector 0x$reset != Reset_Handler 0x$reset_addr | 1"; exit 1; }
[ $((0x$reset_addr)) -ge $((0x08000000)) ] && [ $((0x$reset_addr)) -lt $((0x08080000)) ] \
    || { echo "Reset_Handler outside flash"; exit 1; }
# Vector table must be the first thing in flash.
arm-none-eabi-objdump -h "$out/fw.elf" | awk '$2==".isr_vector"{print $4}' | grep -q '^08000000$' \
    || { echo ".isr_vector is not at 0x08000000"; exit 1; }

echo "arm-gnu: OK"
