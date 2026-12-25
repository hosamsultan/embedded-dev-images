#!/usr/bin/env bash
# Run a Zephyr ELF for STM32F4 Discovery headless in Renode and check the UART output.
# Usage: renode-sim.sh <zephyr.elf> <expected string> [simulated seconds]
# Zephyr's console on stm32f4_disco is USART2; the UART is written to a file, so no GUI
# is needed. Hard wall-clock timeout so a hung simulation cannot stall CI.
set -euo pipefail

elf=$(realpath "${1:?usage: renode-sim.sh <elf> <expected> [seconds]}")
expected="${2:?expected UART string missing}"
sim_seconds="${3:-3}"
wall_timeout=120

tmp=$(mktemp -d)
uart="$tmp/uart.log"
cat > "$tmp/run.resc" <<RESC
mach create "stm32f4_disco"
machine LoadPlatformDescription @platforms/boards/stm32f4_discovery-kit.repl
sysbus.usart2 CreateFileBackend @$uart true
sysbus LoadELF @$elf
emulation RunFor "$(printf '00:00:%02d' "$sim_seconds")"
quit
RESC

echo "renode: running $elf for ${sim_seconds}s of simulated time"
timeout "$wall_timeout" renode --disable-xwt --plain --console --hide-log -e "include @$tmp/run.resc" \
    || { echo "renode failed or timed out (rc=$?)"; cat "$uart" 2>/dev/null || true; exit 1; }

echo "--- UART output ---"
cat "$uart"
echo "-------------------"
grep -aq "$expected" "$uart" || { echo "expected UART text not found: $expected"; exit 1; }
echo "renode simulation: OK"
