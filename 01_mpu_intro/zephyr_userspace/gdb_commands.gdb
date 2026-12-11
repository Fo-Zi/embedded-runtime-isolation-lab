# Usage inside Docker (2 terminals):
#   Terminal 1: west build -t debugserver -d /tmp/build_01_mpu_1b
#   Terminal 2: arm-zephyr-eabi-gdb /tmp/build_01_mpu_1b/zephyr/zephyr.elf -x gdb_commands.gdb

target remote :1234

define dump_mpu
    printf "CONTROL     = 0x%08x  (bit 0 nPRIV=%d: 0=Priv, 1=Unpriv | bit 1 SPSEL=%d)\n", $control, ($control & 1), (($control >> 1) & 1)
    printf "MPU->CTRL   = 0x%08x  (ENABLE=%d, PRIVDEFENA=%d)\n", *(uint32_t *)0xE000ED94, (*(uint32_t *)0xE000ED94 & 1), ((*(uint32_t *)0xE000ED94 >> 2) & 1)
    set $i = 0
    while $i < 8
        set *(uint32_t *)0xE000ED98 = $i
        set $rbar = *(uint32_t *)0xE000ED9C
        set $rlar = *(uint32_t *)0xE000EDA0
        printf "  MPU[%d]: RBAR=0x%08x (base=0x%08x AP=%d XN=%d) | RLAR=0x%08x (limit=0x%08x EN=%d)\n", \
            $i, $rbar, ($rbar & ~0x1f), (($rbar >> 1) & 3), ($rbar & 1), \
            $rlar, ($rlar | 0x1f), ($rlar & 1)
        set $i = $i + 1
    end
end

define dump_fault
    set $cfsr = *(uint32_t *)0xE000ED28
    set $mmfar = *(uint32_t *)0xE000ED34
    printf "SCB->CFSR   = 0x%08x  (IACCVIOL=%d, DACCVIOL=%d, MMARVALID=%d)\n", \
        $cfsr, ($cfsr & 1), (($cfsr >> 1) & 1), (($cfsr >> 7) & 1)
    printf "SCB->MMFAR  = 0x%08x\n", $mmfar
end

b parser_entry
b z_arm_fault
continue
echo \n--- Stopped at parser_entry (unprivileged): inspect 'p/x $control' and 'x/12i $pc', then 'c' to hit MemManage fault and run 'dump_mpu' + 'dump_fault' (privileged Handler mode) ---\n
