# embedded-dev-images

Reproducible Docker images with embedded toolchains, for local development (VS Code Dev Containers) and CI.

> **Status:** work in progress. See the [milestones](../../milestones) and [issues](../../issues).

## Planned images

| Image | Contents |
|---|---|
| `base` | Ubuntu LTS, CMake, Ninja, Python, Git, non-root user |
| `zephyr` | west, Zephyr SDK (ARM + ESP32 toolchains), imgtool, mcumgr, Renode |
| `arm-gnu` | Arm GNU Toolchain, OpenOCD, stlink (bare-metal / HAL projects) |
| `esp-idf` | ESP-IDF |

Images are layered (`base` → toolchain images), pinned by version tag and published to GitHub Container Registry.

## License

Apache-2.0
