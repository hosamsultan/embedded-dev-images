# syntax=docker/dockerfile:1
# ESP-IDF image: a pinned ESP-IDF release with the toolchain for ESP32 targets.
# Built on the "base" image. idf.py works in "docker run ... bash -c" and in
# interactive shells without sourcing export.sh by hand (see entrypoint.sh).
FROM base

ARG ESP_IDF_VERSION=v6.1.1
# Commit the release tag must point to (git rev-parse HEAD^{commit}). Update it
# together with ESP_IDF_VERSION; the build fails if the tag was moved.
ARG ESP_IDF_COMMIT=051e4c4eb20346e043cdd47bc388fde75ff8af63
# Targets to install toolchains for. Only esp32 by default: the RISC-V toolchain that ESP32-C3/S3 need adds ~2.8 GB.
ARG ESP_IDF_TARGETS=esp32

USER root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

# Host dependencies of ESP-IDF's tools (see the "Linux and macOS" prerequisites).
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
        bison dfu-util flex libffi-dev libssl-dev libusb-1.0-0 \
 && rm -rf /var/lib/apt/lists/*

ENV IDF_PATH=/opt/esp/esp-idf \
    IDF_TOOLS_PATH=/opt/esp/tools \
    IDF_COMPONENT_MANAGER=1 \
    PIP_NO_CACHE_DIR=1

RUN mkdir -p /opt/esp && chown dev:dev /opt/esp

# Installed as "dev" so the tools, venv and component cache are writable at runtime.
USER dev
RUN git clone --depth 1 --branch "${ESP_IDF_VERSION}" --recursive --shallow-submodules \
        --jobs 8 https://github.com/espressif/esp-idf.git "${IDF_PATH}" \
 && test "$(git -C "${IDF_PATH}" rev-parse HEAD)" = "${ESP_IDF_COMMIT}" \
 && "${IDF_PATH}/install.sh" "${ESP_IDF_TARGETS}" \
 # Size: drop download archives, docs and caches. The shallow .git is kept: idf.py
 # and the build use it for the version string (no "git unavailable" warnings).
 # The removed docs are marked skip-worktree so the version stays "vX.Y.Z", not "-dirty".
 && rm -rf "${IDF_TOOLS_PATH}/dist" "${IDF_TOOLS_PATH}/.cache" ~/.cache \
 && git -C "${IDF_PATH}" ls-files -z docs | xargs -0 git -C "${IDF_PATH}" update-index --skip-worktree \
 && rm -rf "${IDF_PATH}/docs" \
 && test -z "$(git -C "${IDF_PATH}" status --porcelain --untracked-files=no)"

COPY --chmod=0755 entrypoint.sh /usr/local/bin/idf-entrypoint.sh

# Interactive shells (docker run -it, dev containers) get the environment too.
USER root
RUN printf '\n# ESP-IDF environment\n[ -n "${IDF_ENV_LOADED:-}" ] || . /usr/local/bin/idf-env.sh\n' >> /etc/bash.bashrc \
 && ln -s /usr/local/bin/idf-entrypoint.sh /usr/local/bin/idf-env.sh
USER dev

ENTRYPOINT ["/usr/local/bin/idf-entrypoint.sh"]
CMD ["/bin/bash"]
