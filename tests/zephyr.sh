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
renode --version | head -1
esptool version | sed -n 1p
python3 -c "import elftools, yaml, pykwalify; print('zephyr python deps OK')"
ls "$sdk"/hosttools >/dev/null

# Secure boot tools: make a key, sign a dummy image the way MCUboot expects, verify it,
# and check that a tampered copy is rejected.
imgtool version
smpmgr --help >/dev/null && echo "smpmgr OK"
imgtool keygen -k "$tmp/key.pem" -t ecdsa-p256
head -c 4096 /dev/urandom > "$tmp/app.bin"
imgtool sign -k "$tmp/key.pem" --header-size 0x200 --pad-header --align 4 \
    --version 1.0.0 --slot-size 0x20000 "$tmp/app.bin" "$tmp/app.signed.bin"
imgtool verify -k "$tmp/key.pem" "$tmp/app.signed.bin"
cp "$tmp/app.signed.bin" "$tmp/tampered.bin"
# flip every bit of one payload byte (XOR, so the file always changes)
python3 -c 'import sys; p = sys.argv[1]; b = bytearray(open(p, "rb").read()); b[1024] ^= 0xFF; open(p, "wb").write(b)' "$tmp/tampered.bin"
if imgtool verify -k "$tmp/key.pem" "$tmp/tampered.bin" >/dev/null 2>&1; then
    echo "tampered image was accepted"; exit 1
fi
echo "tampered image rejected"

echo "zephyr: OK"
