# Lean, 100% Reproducible Zephyr v4.5.0 + TF-M + QEMU ARMv8-M Security Lab
# (~10x smaller & faster to build than the full multi-arch Zephyr CI image)
FROM ubuntu:24.04

ARG ZEPHYR_SDK_VERSION=1.0.1
ENV DEBIAN_FRONTEND=noninteractive
ENV ZEPHYR_BASE=/workspace/zephyrproject/zephyr
ENV ZEPHYR_TOOLCHAIN_VARIANT=zephyr
ENV ZEPHYR_SDK_INSTALL_DIR=/opt/toolchains/zephyr-sdk-${ZEPHYR_SDK_VERSION}
ENV PATH="/opt/zephyr-venv/bin:${ZEPHYR_SDK_INSTALL_DIR}/gnu/arm-zephyr-eabi/bin:${ZEPHYR_SDK_INSTALL_DIR}/sysroots/x86_64-pokysdk-linux/usr/bin:${PATH}"

# 1. Install official Zephyr + QEMU + GDB host dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    git cmake ninja-build gperf ccache dfu-util device-tree-compiler \
    wget curl ca-certificates xz-utils file make gcc g++ \
    libsdl2-dev libmagic1 \
    python3 python3-dev python3-pip python3-venv python3-setuptools python3-wheel \
    bsdmainutils xxd sudo \
    && rm -rf /var/lib/apt/lists/*

# 2. Reuse UID 1000 ('ubuntu' in Ubuntu 24.04) or rename to 'user' for clean bind-mount ownership
RUN usermod -l user -d /home/user -m ubuntu && \
    groupmod -n user ubuntu && \
    echo "user ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/user

# 3. Install minimal Zephyr SDK v1.0.1 (ONLY arm-zephyr-eabi + hosttools/QEMU ~172 MB)
RUN mkdir -p /opt/toolchains && \
    wget -q -O /tmp/zephyr-sdk.tar.xz \
      "https://github.com/zephyrproject-rtos/sdk-ng/releases/download/v${ZEPHYR_SDK_VERSION}/zephyr-sdk-${ZEPHYR_SDK_VERSION}_linux-x86_64_minimal.tar.xz" && \
    tar -xf /tmp/zephyr-sdk.tar.xz -C /opt/toolchains && \
    rm -f /tmp/zephyr-sdk.tar.xz && \
    "${ZEPHYR_SDK_INSTALL_DIR}/setup.sh" -t arm-zephyr-eabi -h -c && \
    chown -R user:user /opt/toolchains

# 4. Create Python venv with west + workspace directory
RUN python3 -m venv /opt/zephyr-venv && \
    /opt/zephyr-venv/bin/pip install --no-cache-dir --upgrade pip west && \
    mkdir -p /workspace/zephyrproject /workspace/labs && \
    chown -R user:user /opt/zephyr-venv /workspace

USER user
WORKDIR /workspace/zephyrproject

# Register Zephyr SDK CMake package for 'user'
RUN "${ZEPHYR_SDK_INSTALL_DIR}/setup.sh" -c

# 5. Copy narrow west manifest and fetch ARM/TF-M modules at the selected Zephyr ref.
#    ZEPHYR_REF selects the tree: v4.5.0 (default, patched) or e.g. v4.4.1 (CVE-2026-9771 vulnerable).
ARG ZEPHYR_REF=v4.5.0
COPY --chown=user:user west.yml /workspace/zephyrproject/manifest/west.yml
RUN sed -i "s|revision: .*|revision: ${ZEPHYR_REF}|" /workspace/zephyrproject/manifest/west.yml && \
    west init -l /workspace/zephyrproject/manifest && \
    west update --narrow -o=--depth=1

# 6. Install Python deps for Zephyr + TF-M + MCUboot BEFORE running west zephyr-export
RUN west packages pip --install && \
    west zephyr-export

WORKDIR /workspace/labs
CMD ["/bin/bash"]
