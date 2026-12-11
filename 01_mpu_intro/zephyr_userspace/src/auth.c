#include "auth.h"

/*
 * Zero-initialized so it lives in kernel .bss (higher SRAM than rx_buf in both
 * flat.conf and mpu.conf).
 */
struct auth_session g_auth;
