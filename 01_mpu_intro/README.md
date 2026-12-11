# 01: MPU Userspace Isolation

Zephyr RTOS lab comparing a flat, all-privileged Cortex-M33 firmware against an ARMv8-M MPU userspace sandbox (`CONFIG_USERSPACE`, `K_USER`) on QEMU (`mps2/an521/cpu0`).

## Directory Layout

- `zephyr_userspace/`: Zephyr RTOS app targeting Cortex-M33 (`mps2/an521/cpu0` on QEMU):
  - `src/auth.c`, `src/auth.h`: kernel-owned authentication state (`g_auth.unlocked`)
  - `src/parser.c`, `src/parser.h`: untrusted packet parser (`rx_buf[32]`) with an 8-bit truncation bug
  - `src/main.c`: spawns `parser_thread` either privileged (`flat.conf`) or unprivileged in an MPU domain (`mpu.conf`)
  - `flat.conf` / `mpu.conf`: the two Kconfig overlays (flat RTOS vs. MPU userspace)
  - `run.sh`: builds, runs in QEMU, and dumps `readelf`, `nm`, and `objdump`
  - `gdb_commands.gdb`: GDB helper to inspect `CONTROL`, `MPU->CTRL`, `MPU[0..7]`, `CFSR`, and `MMFAR`
- `captures/`: pre-captured serial, ELF/disassembly, and GDB logs from QEMU
- `assets/`: SVG architecture and memory-map diagrams
- `scripts/capture.sh`: rebuilds and captures both scenarios into `captures/lab01_serial_and_elf.log`
- `scripts/check_warnings.sh`: tests `parse_packet()` against GCC 14.3 (`-fanalyzer` + OpenSSF flags) and Clang (`ArrayBoundV2`)

## Running the Lab

Start the container from the repo root:

```bash
docker compose up -d
```

Run both scenarios and inspect the compiled ELF and disassembly:

```bash
docker exec -it embedded-sec-lab /workspace/labs/01_mpu_intro/zephyr_userspace/run.sh all
```

Or run individual steps:

```bash
docker exec -it embedded-sec-lab /workspace/labs/01_mpu_intro/zephyr_userspace/run.sh 1a         # Flat RTOS (corrupted)
docker exec -it embedded-sec-lab /workspace/labs/01_mpu_intro/zephyr_userspace/run.sh 1b         # MPU sandbox (MemManage Fault)
docker exec -it embedded-sec-lab /workspace/labs/01_mpu_intro/zephyr_userspace/run.sh inspect-1b # readelf, nm, objdump
```

## Live GDB MPU Inspection (Scenario 1B)

In two terminals (after building `1b`):

```bash
# Terminal 1: start QEMU GDB server
docker exec -it embedded-sec-lab west build -t debugserver -d /tmp/build_01_mpu_1b

# Terminal 2: attach GDB with helper commands
docker exec -it embedded-sec-lab arm-zephyr-eabi-gdb /tmp/build_01_mpu_1b/zephyr/zephyr.elf \
  -x /workspace/labs/01_mpu_intro/zephyr_userspace/gdb_commands.gdb
```

At `parser_entry`, inspect `p/x $control` (`0x00000003`, `nPRIV=1`), then `continue` to the MemManage fault (`z_arm_fault`) and run `dump_mpu` and `dump_fault`.
