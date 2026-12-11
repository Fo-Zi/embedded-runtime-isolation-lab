#!/usr/bin/env bash
set -euo pipefail

# Run inside the Docker container from:
#   /workspace/labs/01_mpu_intro/zephyr_userspace
# Usage:
#   ./run.sh all | 1a | 1b | inspect-1b

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOARD="mps2/an521/cpu0"
MODE="${1:-all}"

run_case() {
    local label="$1"
    local conf="$2"
    local bdir="/tmp/build_01_mpu_${label}"

    echo ""
    echo "--- case ${label} (${conf}) ---"
    west build -p always -b "$BOARD" "$APP_DIR" -d "$bdir" -- -DEXTRA_CONF_FILE="$conf"
    timeout -k 2s 12s west build -t run -d "$bdir" < /dev/null || true
}

inspect_1b() {
    local elf="/tmp/build_01_mpu_1b/zephyr/zephyr.elf"
    if [[ ! -f "$elf" ]]; then
        echo "Run './run.sh 1b' first to build $elf"
        exit 1
    fi
    echo ""
    echo "--- readelf: sections (smem/bss/data) ---"
    arm-zephyr-eabi-readelf -S "$elf" | grep -E "Name|smem|bss|data" || true

    echo ""
    echo "--- nm: symbols ---"
    arm-zephyr-eabi-nm -n "$elf" | grep -E " (g_auth|rx_buf|parser_part|parse_packet|parser_entry)$" || true

    echo ""
    echo "--- objdump: parse_packet ---"
    arm-zephyr-eabi-objdump -d -S --disassemble=parse_packet "$elf"
}

case "$MODE" in
    1a) run_case "1a" "flat.conf" ;;
    1b) run_case "1b" "mpu.conf" ;;
    inspect-1b) inspect_1b ;;
    all)
        run_case "1a" "flat.conf"
        run_case "1b" "mpu.conf"
        inspect_1b
        ;;
    *)
        echo "Usage: $0 {all|1a|1b|inspect-1b}"
        exit 1
        ;;
esac
