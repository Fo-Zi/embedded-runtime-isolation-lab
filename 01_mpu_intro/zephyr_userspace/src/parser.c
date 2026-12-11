#include "parser.h"

#ifdef CONFIG_USERSPACE
K_APPMEM_PARTITION_DEFINE(parser_part);
#endif

/* Non-zero initialized so it lives in .data (flat.conf) or app_smem (mpu.conf). */
PARSER_DMEM uint8_t rx_buf[32] = { 0x55 };

/*
 * Keep noinline so objdump / GDB clearly shows the exact faulting STRB
 * inside parse_packet() rather than inlining it.
 */
__attribute__((noinline))
void parse_packet(uint16_t offset, uint8_t len, const uint8_t *payload)
{
	uint8_t end = (uint8_t)(offset + len); /* Bug: silently truncates to 8 bits */

	if (end <= sizeof(rx_buf)) {
		for (uint8_t i = 0; i < len; i++) {
			rx_buf[offset + i] = payload[i];
		}
	}
}
