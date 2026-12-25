# syntax=docker/dockerfile:1
# Base image for embedded development: common build tools, Python venv, non-root user.
ARG UBUNTU_VERSION=24.04
FROM ubuntu:${UBUNTU_VERSION}

ARG DEBIAN_FRONTEND=noninteractive
ARG USERNAME=dev

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        build-essential ca-certificates ccache cmake curl device-tree-compiler \
        file git gperf less locales make nano ninja-build openssh-client \
        python3 python3-dev python3-venv sudo unzip wget xz-utils \
 && locale-gen en_US.UTF-8 \
 && rm -rf /var/lib/apt/lists/*

ENV LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8 \
    VIRTUAL_ENV=/opt/venv \
    PATH=/opt/venv/bin:${PATH}

# Python packages go into a venv (Ubuntu 24.04 blocks system-wide pip, PEP 668).
RUN python3 -m venv "${VIRTUAL_ENV}" \
 && pip install --no-cache-dir --upgrade pip setuptools wheel

# Ubuntu images ship a "ubuntu" user with UID 1000: rename it so files created in
# bind mounts keep the host user's UID.
RUN usermod -l "${USERNAME}" -d "/home/${USERNAME}" -m ubuntu \
 && groupmod -n "${USERNAME}" ubuntu \
 && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/${USERNAME}" \
 && chmod 0440 "/etc/sudoers.d/${USERNAME}" \
 && chown -R "${USERNAME}:${USERNAME}" "${VIRTUAL_ENV}" \
 && mkdir -p /workdir \
 && chown "${USERNAME}:${USERNAME}" /workdir

# /workdir belongs to dev, so a named volume mounted there (dev containers) starts
# out writable for the non-root user.
USER ${USERNAME}
WORKDIR /workdir
CMD ["/bin/bash"]
