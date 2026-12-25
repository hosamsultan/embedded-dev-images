# syntax=docker/dockerfile:1
# Arm GNU Toolchain image for bare-metal / HAL projects (STM32 and other Cortex-M):
# arm-none-eabi toolchain, OpenOCD and stlink tools. Built on the "base" image, which
# already provides CMake, Ninja and make.
FROM base

ARG ARM_GNU_VERSION=15.2.rel1
# SHA-256 of the x86_64 Linux host archive, from the .sha256asc file published next to
# it on developer.arm.com. Update together with ARM_GNU_VERSION.
ARG ARM_GNU_SHA256=597893282ac8c6ab1a4073977f2362990184599643b4c5ee34870a8215783a16

USER root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# OpenOCD (0.12) and stlink-tools (1.8) from Ubuntu 24.04: recent enough for STM32
# F/L/G/H/U families via ST-LINK, and they bring the udev rules and board configs.
RUN apt-get update \
 && apt-get install -y --no-install-recommends openocd stlink-tools libusb-1.0-0 \
 && rm -rf /var/lib/apt/lists/*

ENV ARM_GNU_TOOLCHAIN_DIR=/opt/arm-gnu-toolchain-${ARM_GNU_VERSION}
ENV PATH=${ARM_GNU_TOOLCHAIN_DIR}/bin:${PATH}

# Arm GNU Toolchain, checked against the pinned SHA-256 before it is unpacked.
RUN archive="arm-gnu-toolchain-${ARM_GNU_VERSION}-x86_64-arm-none-eabi.tar.xz" \
 && cd /tmp \
 && curl -fsSL --retry 5 --retry-all-errors --retry-delay 3 -o "${archive}" \
        "https://developer.arm.com/-/media/Files/downloads/gnu/${ARM_GNU_VERSION}/binrel/${archive}" \
 && printf '%s  %s\n' "${ARM_GNU_SHA256}" "${archive}" | sha256sum -c - \
 && mkdir -p "${ARM_GNU_TOOLCHAIN_DIR}" \
 && tar -xf "${archive}" -C "${ARM_GNU_TOOLCHAIN_DIR}" --strip-components=1 \
 && rm -f "/tmp/${archive}" \
 && rm -rf "${ARM_GNU_TOOLCHAIN_DIR}/share/doc"

USER dev
