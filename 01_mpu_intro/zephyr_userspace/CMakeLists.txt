cmake_minimum_required(VERSION 3.28.0)

find_package(Zephyr REQUIRED HINTS $ENV{ZEPHYR_BASE})
project(lab01_mpu_vs_kernel_bug)

target_sources(app PRIVATE
    src/main.c
    src/auth.c
    src/parser.c
)
