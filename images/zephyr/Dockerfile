# syntax=docker/dockerfile:1
# Zephyr RTOS image: west, Zephyr SDK (ARM + ESP32 toolchains, host tools) and the
# Python requirements of a pinned Zephyr release. Built on the "base" image.
FROM base

ARG ZEPHYR_VERSION=4.5.1
ARG ZEPHYR_SDK_VERSION=1.0.1
# SHA-256 of the release files (from sha256.sum of the SDK release). Update them
# together with ZEPHYR_SDK_VERSION.
ARG SDK_MINIMAL_SHA256=ca9bc0ff66fafca1dac9d592a36d953cf16d096a9d09b1c0357f021cf9f6a7eb
ARG SDK_ARM_SHA256=21b85981cb5a1818d9bc53d82af80f208946ec038b982ff1907287572ed3a634
ARG SDK_ESP32_SHA256=39f6bc4cd6d542b41a5189fb71869eea19bd54e73733d16f58d6615f3f7d66ae
# Renode (portable Linux build, bundles its own runtime): simulated firmware tests.
ARG RENODE_VERSION=1.17.1
# SHA-256 of renode-<version>.linux-portable.tar.gz, as published by GitHub on the
# release asset (github.com/renode/renode/releases). Update together with RENODE_VERSION.
ARG RENODE_SHA256=ac94177678f0ad8f76f0a95bb1b8ad666b448d9a71545b1a06c80b3a847f8d9c

USER root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

RUN apt-get update \
 && apt-get install -y --no-install-recommends libmagic1 libusb-1.0-0 \
 && rm -rf /var/lib/apt/lists/*

ENV ZEPHYR_SDK_INSTALL_DIR=/opt/zephyr-sdk-${ZEPHYR_SDK_VERSION}

# Zephyr SDK: minimal bundle + only the toolchains we use, every archive checked
# against a pinned SHA-256 before it is unpacked.
RUN base_url="https://github.com/zephyrproject-rtos/sdk-ng/releases/download/v${ZEPHYR_SDK_VERSION}" \
 && minimal="zephyr-sdk-${ZEPHYR_SDK_VERSION}_linux-x86_64_minimal.tar.xz" \
 && arm="toolchain_gnu_linux-x86_64_arm-zephyr-eabi.tar.xz" \
 && esp32="toolchain_gnu_linux-x86_64_xtensa-espressif_esp32_zephyr-elf.tar.xz" \
 && cd /tmp \
 && for f in "${minimal}" "${arm}" "${esp32}"; do \
        curl -fsSL --retry 5 --retry-all-errors --retry-delay 3 -o "${f}" "${base_url}/${f}"; \
    done \
 && printf '%s  %s\n' \
        "${SDK_MINIMAL_SHA256}" "${minimal}" \
        "${SDK_ARM_SHA256}" "${arm}" \
        "${SDK_ESP32_SHA256}" "${esp32}" | sha256sum -c - \
 && tar -xf "${minimal}" -C /opt \
 && mkdir -p "${ZEPHYR_SDK_INSTALL_DIR}/gnu" \
 && tar -xf "${arm}" -C "${ZEPHYR_SDK_INSTALL_DIR}/gnu" \
 && tar -xf "${esp32}" -C "${ZEPHYR_SDK_INSTALL_DIR}/gnu" \
 && rm -f /tmp/*.tar.xz \
 && cd "${ZEPHYR_SDK_INSTALL_DIR}" && ./setup.sh -h \
 && rm -f hosttools/zephyr-sdk-*-hosttools-standalone-*.sh

# Renode: unpack to /opt/renode and put it on PATH; the archive is deleted in the same layer.
RUN f="renode-${RENODE_VERSION}.linux-portable.tar.gz" \
 && curl -fsSL --retry 5 --retry-all-errors --retry-delay 3 -o "/tmp/${f}" \
        "https://github.com/renode/renode/releases/download/v${RENODE_VERSION}/${f}" \
 && echo "${RENODE_SHA256}  /tmp/${f}" | sha256sum -c - \
 && mkdir -p /opt/renode \
 && tar -xzf "/tmp/${f}" -C /opt/renode --strip-components=1 \
 && rm -f "/tmp/${f}" \
 && ln -s /opt/renode/renode /usr/local/bin/renode

# west + Python requirements of the pinned Zephyr release, plus esptool (needed
# by ESP32 builds, not listed in Zephyr's requirements files). Installed as "dev", who
# owns the venv, so no extra chown layer duplicates it.
USER dev
RUN req_url="https://raw.githubusercontent.com/zephyrproject-rtos/zephyr/v${ZEPHYR_VERSION}/scripts" \
 && mkdir -p /tmp/req && cd /tmp/req \
 && for f in requirements-base.txt requirements-build-test.txt requirements-run-test.txt; do \
        curl -fsSL --retry 5 --retry-all-errors --retry-delay 3 -o "${f}" "${req_url}/${f}"; \
    done \
 && pip install --no-cache-dir west "esptool>=5.0.2" -r requirements-base.txt -r requirements-build-test.txt -r requirements-run-test.txt \
 && rm -rf /tmp/req

# Secure boot / FOTA tools: MCUboot imgtool (sign, verify, keygen) and smpmgr
# (SMP client for mcumgr image management over serial, BLE or UDP).
RUN pip install --no-cache-dir imgtool smpmgr
