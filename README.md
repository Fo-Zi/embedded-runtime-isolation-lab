# Embedded Runtime Isolation Lab

Reproducible QEMU + Zephyr RTOS experiments demonstrating hardware-enforced runtime isolation on ARM Cortex-M microcontrollers.

## Labs

- **[`01_mpu_intro/`](01_mpu_intro/README.md)**: Flat all-privileged RTOS vs. ARMv8-M MPU userspace sandbox (`CONFIG_USERSPACE`, `K_USER`) on Cortex-M33 (`mps2/an521/cpu0`). Includes:
  - Source and Kconfig overlays (`flat.conf`, `mpu.conf`)
  - Helper script for building, running in QEMU, and inspecting ELF sections, symbols, and disassembly
  - GDB helper script for dumping `CONTROL`, `MPU->CTRL`, `MPU[0..7]`, `CFSR`, and `MMFAR`
  - Pre-captured serial, ELF, and GDB logs
  - Compiler and static analyzer check script (GCC `-fanalyzer` + OpenSSF flags, Clang `ArrayBoundV2`)

## Environment

- Target: ARM Cortex-M33 (`mps2/an521/cpu0` on QEMU)
- RTOS: Zephyr `v4.4.1` (short-support release; pinned for reproducibility)
- Toolchain: Zephyr SDK `1.0.1` (`arm-zephyr-eabi-gcc`)
- Requirements: Docker and Docker Compose (no local Zephyr SDK install needed)

## Quickstart

```bash
# Build and start the Zephyr + QEMU container (first build takes a few minutes)
docker compose up -d --build

# Build, run flat vs. MPU scenarios in QEMU, and dump ELF/disassembly
docker exec -it embedded-sec-lab /workspace/labs/01_mpu_intro/zephyr_userspace/run.sh all
```

See [`01_mpu_intro/README.md`](01_mpu_intro/README.md) for individual scenarios and GDB inspection steps.

## License

MIT (see [LICENSE](LICENSE)).
