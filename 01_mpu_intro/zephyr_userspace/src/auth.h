#ifndef LAB01_AUTH_H
#define LAB01_AUTH_H

#include <stdbool.h>
#include <stdint.h>

/*
 * Kernel-owned authentication state (lives in kernel .bss, privileged-only
 * when CONFIG_USERSPACE=y).
 *
 * session_buf sits after unlocked so that in flat mode (1A), a wraparound
 * copy starting at &g_auth.unlocked stays inside g_auth instead of clobbering
 * unrelated Zephyr kernel structures in .bss.
 */
struct auth_session {
	volatile bool unlocked;
	uint8_t session_buf[256];
};

extern struct auth_session g_auth;

#endif /* LAB01_AUTH_H */
