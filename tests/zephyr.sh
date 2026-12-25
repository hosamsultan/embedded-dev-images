#!/usr/bin/env bash
# Smoke test for the zephyr image: SDK, toolchains, host tools and west.
set -euo pipefail

sdk="${ZEPHYR_SDK_INSTALL_DIR:?ZEPHYR_SDK_INSTALL_DIR not set}"
[ -f "$sdk/sdk_version" ] && echo "Zephyr SDK $(cat "$sdk/sdk_version")"

"$sdk/gnu/arm-zephyr-eabi/bin/arm-zephyr-eabi-gcc" --version | head -1
"$sdk/gnu/xtensa-espressif_esp32_zephyr-elf/bin/xtensa-espressif_esp32_zephyr-elf-gcc" --version | head -1

# Compile a Cortex-M4 object to prove the compiler runs (full builds are tested separately).
tmp=$(mktemp -d)
printf 'int main(void){return 0;}\nvoid _exit(int s){(void)s;for(;;){}}\n' > "$tmp/t.c"
"$sdk/gnu/arm-zephyr-eabi/bin/arm-zephyr-eabi-gcc" -mcpu=cortex-m4 -mthumb -O2 -c "$tmp/t.c" -o "$tmp/t.elf"
file "$tmp/t.elf" | grep -q "ARM" || { echo "unexpected output: $(file "$tmp/t.elf")"; exit 1; }

west --version
esptool version | sed -n 1p
python3 -c "import elftools, yaml, pykwalify; print('zephyr python deps OK')"
ls "$sdk"/hosttools >/dev/null

echo "zephyr: OK"
