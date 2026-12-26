# syntax=docker/dockerfile:1
# Base image for embedded development: common build tools, cppcheck, Python venv, non-root user.
# Tag and digest are literal so Dependabot can track and bump them. Keep the tag in
# sync with UBUNTU_VERSION in docker-bake.hcl (used for image tags only).
# The digest appears once; both stages below start from this one.
FROM ubuntu:24.04@sha256:541f4bc68ba6724c7bbf055e3f8e9fd1be134f690a5521a22e7904249ed82f09 AS os

# cppcheck (static analysis + MISRA C:2012 addon), built from source because the
# distribution package is far behind. This stage deliberately does not use
# CACHE_BUST, so the weekly rebuild reuses the cached build.
FROM os AS cppcheck

ARG CPPCHECK_VERSION=2.23.0
# Commit the release tag must point to (git rev-parse HEAD). Update it together
# with CPPCHECK_VERSION; the build fails if the tag was moved.
ARG CPPCHECK_COMMIT=a49ebecab666e1a8db3341277cb72edaff372d60

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates cmake g++ git ninja-build python3 \
 && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --branch "${CPPCHECK_VERSION}" https://github.com/danmar/cppcheck.git /tmp/cppcheck \
 && test "$(git -C /tmp/cppcheck rev-parse HEAD)" = "${CPPCHECK_COMMIT}" \
 && cmake -S /tmp/cppcheck -B /tmp/cppcheck/build -G Ninja \
        -DCMAKE_BUILD_TYPE=Release -DUSE_MATCHCOMPILER=ON \
        -DCMAKE_INSTALL_PREFIX=/usr/local \
 && cmake --build /tmp/cppcheck/build \
 && DESTDIR=/out cmake --install /tmp/cppcheck/build --strip \
 && rm -rf /tmp/cppcheck

FROM os

ARG DEBIAN_FRONTEND=noninteractive
ARG USERNAME=dev
# Changing this value invalidates the apt layer below. The scheduled CI rebuild sets it
# to the run id so a weekly rebuild always fetches fresh OS security updates.
ARG CACHE_BUST=

RUN echo "cache-bust: ${CACHE_BUST}" >/dev/null \
 && apt-get update \
 && apt-get upgrade -y \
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

# cppcheck binary, library configs and addons (/usr/local/share/Cppcheck). The
# addons only need the Python standard library.
COPY --from=cppcheck /out/usr/local/ /usr/local/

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
