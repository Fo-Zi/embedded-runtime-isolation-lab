#ifndef LAB01_PARSER_H
#define LAB01_PARSER_H

#include <stdint.h>
#include <zephyr/app_memory/app_memdomain.h>

#ifdef CONFIG_USERSPACE
extern struct k_mem_partition parser_part;
#define PARSER_DMEM K_APP_DMEM(parser_part)
#define PARSER_BMEM K_APP_BMEM(parser_part)
#else
#define PARSER_DMEM
#define PARSER_BMEM
#endif

extern uint8_t rx_buf[32];

/*
 * Vulnerable packet parser:
 *   Packet format: [uint16_t offset][uint8_t len][payload...]
 *   Bug: uint8_t end = offset + len silently truncates to 8 bits, bypassing
 *   the bounds check while writing to rx_buf + offset.
 */
void parse_packet(uint16_t offset, uint8_t len, const uint8_t *payload);

#endif /* LAB01_PARSER_H */
