#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

echo ">>> Starting embedded-sec-lab container from $REPO_ROOT..."
docker rm -f embedded-sec-lab >/dev/null 2>&1 || true
docker compose up -d

echo ">>> Building, running, and capturing 01_mpu_intro (1a, 1b, ELF/disassembly)..."
docker exec embedded-sec-lab bash -c \
    "/workspace/labs/01_mpu_intro/zephyr_userspace/run.sh all 2>&1 | tee /workspace/labs/01_mpu_intro/captures/lab01_serial_and_elf.log"

echo ">>> Done! Updated capture:"
ls -lh "$REPO_ROOT/01_mpu_intro/captures/lab01_serial_and_elf.log"
