#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$REPO_ROOT"

echo ">>> Ensuring embedded-sec-lab container is running..."
docker compose up -d

echo ">>> Testing arm-zephyr-eabi-gcc (OpenSSF hardening flags + -fanalyzer)..."
docker exec embedded-sec-lab bash -c '
set -euo pipefail
GCC=$(find /opt -name "arm-zephyr-eabi-gcc" 2>/dev/null | head -n 1)
echo "Compiler: $($GCC --version | head -n 1)"

cat << "EOF" > /tmp/test_parse_implicit.c
#include <stdint.h>
#include <stddef.h>

static uint8_t rx_buf[32];

void parse_packet(uint16_t offset, uint8_t len, const uint8_t *payload)
{
    uint8_t end = offset + len;
    if (end <= sizeof(rx_buf)) {
        for (uint8_t i = 0; i < len; i++) {
            rx_buf[offset + i] = payload[i];
        }
    }
}
EOF

cat << "EOF" > /tmp/test_parse_cast.c
#include <stdint.h>
#include <stddef.h>

static uint8_t rx_buf[32];

void parse_packet(uint16_t offset, uint8_t len, const uint8_t *payload)
{
    uint8_t end = (uint8_t)(offset + len);
    if (end <= sizeof(rx_buf)) {
        for (uint8_t i = 0; i < len; i++) {
            rx_buf[offset + i] = payload[i];
        }
    }
}
EOF

OPENSSF_GCC_FLAGS="-O2 -Wall -Wextra -Wformat -Wformat=2 -Wconversion -Wsign-conversion \
  -Wimplicit-fallthrough -Werror=format-security -Warray-bounds=2 \
  -fstrict-flex-arrays=3 -fstack-protector-strong -ftrivial-auto-var-init=zero \
  -fno-delete-null-pointer-checks -fno-strict-overflow -fno-strict-aliasing -fanalyzer"

echo ""
echo "=== [GCC 1] OpenSSF flags + -fanalyzer (implicit narrowing, §1.2) ==="
$GCC $OPENSSF_GCC_FLAGS -c /tmp/test_parse_implicit.c -o /tmp/test_parse.o || true

echo ""
echo "=== [GCC 2] OpenSSF flags + -fanalyzer (explicit (uint8_t) cast, parser.c) ==="
$GCC $OPENSSF_GCC_FLAGS -c /tmp/test_parse_cast.c -o /tmp/test_parse.o || true

rm -f /tmp/test_parse_implicit.c /tmp/test_parse_cast.c /tmp/test_parse.o
'

if command -v clang >/dev/null 2>&1; then
    echo ""
    echo ">>> Running host Clang (OpenSSF flags + strict Static Analyzer checkers)..."
    TMPDIR_HOST="$(mktemp -d)"
    cat << "EOF" > "$TMPDIR_HOST/test_parse_implicit.c"
#include <stdint.h>
#include <stddef.h>

static uint8_t rx_buf[32];

void parse_packet(uint16_t offset, uint8_t len, const uint8_t *payload)
{
    uint8_t end = offset + len;
    if (end <= sizeof(rx_buf)) {
        for (uint8_t i = 0; i < len; i++) {
            rx_buf[offset + i] = payload[i];
        }
    }
}
EOF
    cat << "EOF" > "$TMPDIR_HOST/test_parse_cast.c"
#include <stdint.h>
#include <stddef.h>

static uint8_t rx_buf[32];

void parse_packet(uint16_t offset, uint8_t len, const uint8_t *payload)
{
    uint8_t end = (uint8_t)(offset + len);
    if (end <= sizeof(rx_buf)) {
        for (uint8_t i = 0; i < len; i++) {
            rx_buf[offset + i] = payload[i];
        }
    }
}
EOF
    echo "Compiler: $(clang --version | head -n 1)"

    OPENSSF_CLANG_FLAGS="-O2 -Wall -Wextra -Wformat -Wformat=2 -Wconversion -Wsign-conversion \
      -Wimplicit-fallthrough -Werror=format-security -Warray-bounds \
      -fstack-protector-strong -ftrivial-auto-var-init=zero \
      -fno-delete-null-pointer-checks -fno-strict-overflow -fno-strict-aliasing"

    echo ""
    echo "=== [Clang 1] OpenSSF flags (implicit narrowing, §1.2) ==="
    clang $OPENSSF_CLANG_FLAGS -c "$TMPDIR_HOST/test_parse_implicit.c" -o "$TMPDIR_HOST/test.o" || true

    echo ""
    echo "=== [Clang 2] OpenSSF flags (explicit (uint8_t) cast, parser.c) ==="
    clang $OPENSSF_CLANG_FLAGS -c "$TMPDIR_HOST/test_parse_cast.c" -o "$TMPDIR_HOST/test.o" || true

    echo ""
    echo "=== [Clang 3] clang --analyze + alpha.security.ArrayBoundV2 (implicit narrowing) ==="
    clang --analyze -Xanalyzer -analyzer-output=text \
      -Xanalyzer -analyzer-checker=core,security,optin,alpha.security.ArrayBoundV2 \
      "$TMPDIR_HOST/test_parse_implicit.c" -o /dev/null || true

    echo ""
    echo "=== [Clang 4] clang --analyze + alpha.security.ArrayBoundV2 (explicit cast) ==="
    clang --analyze -Xanalyzer -analyzer-output=text \
      -Xanalyzer -analyzer-checker=core,security,optin,alpha.security.ArrayBoundV2 \
      "$TMPDIR_HOST/test_parse_cast.c" -o /dev/null || true

    rm -rf "$TMPDIR_HOST"
else
    echo ">>> clang not found on host"
fi
