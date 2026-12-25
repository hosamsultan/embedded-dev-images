# embedded-dev-images

Reproducible Docker images with embedded toolchains, for local development (VS Code Dev Containers) and CI.

> **Status:** work in progress. See the [milestones](../../milestones) and [issues](../../issues).

## Planned images

| Image | Contents |
|---|---|
| `base` | Ubuntu LTS, CMake, Ninja, Python, Git, non-root user |
| `zephyr` | west, Zephyr SDK (ARM + ESP32 toolchains), imgtool, mcumgr, Renode |
| `arm-gnu` | Arm GNU Toolchain, OpenOCD, stlink (bare-metal / HAL projects) |
| `esp-idf` | ESP-IDF v6.1.1 with `idf.py` and toolchain for ESP32 (no manual `export.sh`) |

Images are layered (`base` → toolchain images), pinned by version tag and published to GitHub Container Registry.

## Using the images

Images are published to `ghcr.io/hosamsultan/embedded-dev-images/<image>` with three kinds of tags:

| Tag | Example | Changes? | Use it for |
|---|---|---|---|
| `<versions>` | `base:ubuntu-24.04`, `zephyr:4.5.1-sdk1.0.1` | rebuilt with OS updates, same toolchain versions | projects (recommended) |
| `sha-<commit>` | `base:sha-609fe90` | never | exact, reproducible builds (release branches, client deliveries) |
| `latest` | `base:latest` | follows `main` | quick experiments only |

Pin the version tag in a project's CI and dev container:

```yaml
# .github/workflows/ci.yml
jobs:
  build:
    runs-on: ubuntu-latest
    container: ghcr.io/hosamsultan/embedded-dev-images/base:ubuntu-24.04
```

```bash
docker run --rm -it -v "$PWD:/workdir" ghcr.io/hosamsultan/embedded-dev-images/base:ubuntu-24.04
```

## Building locally

```bash
docker buildx bake --load    # build all images
bash tests/run.sh            # run the smoke tests
```

## License

Apache-2.0
