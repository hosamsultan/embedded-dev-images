#!/usr/bin/env bash
# Smoke test for the esp-idf image: tools, then a real hello_world build for esp32.
set -euo pipefail

idf_version=$(idf.py --version)
echo "$idf_version"
# A modified checkout would stamp "-dirty" into every firmware version string.
case "$idf_version" in *dirty*) echo "ESP-IDF checkout is dirty"; exit 1 ;; esac
xtensa-esp32-elf-gcc --version | head -1
cmake --version | head -1
ninja --version

tmp=$(mktemp -d)
cp -r "${IDF_PATH:?IDF_PATH not set}/examples/get-started/hello_world" "$tmp/"
cd "$tmp/hello_world"
idf.py set-target esp32
idf.py build

for f in build/hello_world.bin build/bootloader/bootloader.bin build/partition_table/partition-table.bin; do
    [ -s "$f" ] || { echo "missing build output: $f"; exit 1; }
done
ls -l build/hello_world.bin
echo "esp-idf: OK"
