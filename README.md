# embedded-dev-images

Reproducible Docker images with embedded toolchains, for local development (VS Code Dev Containers) and CI.

> **Status:** work in progress. See the [milestones](../../milestones) and [issues](../../issues).

## Planned images

| Image | Contents |
|---|---|
| `base` | Ubuntu LTS, CMake, Ninja, Python, Git, cppcheck, non-root user |
| `zephyr` | west, Zephyr SDK (ARM + ESP32 toolchains), imgtool, mcumgr, Renode |
| `arm-gnu` | Arm GNU Toolchain 15.2.Rel1 (arm-none-eabi), OpenOCD, stlink tools (bare-metal / HAL projects) |
| `esp-idf` | ESP-IDF v6.1.1 with `idf.py` and toolchain for ESP32 (no manual `export.sh`) |

Images are layered (`base` → toolchain images), pinned by version tag and published to GitHub Container Registry.

## Using the images

Images are published to `ghcr.io/hosamsultan/embedded-dev-images/<image>` with three kinds of tags:

| Tag | Example | Changes? | Use it for |
|---|---|---|---|
| `<versions>` | `base:ubuntu-24.04`, `zephyr:4.5.1-sdk1.0.1`, `arm-gnu:15.2.rel1` | rebuilt with OS updates, same toolchain versions | projects (recommended) |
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

## Static analysis (MISRA C:2012)

All images include cppcheck and its MISRA C:2012 addon. See [docs/static-analysis.md](docs/static-analysis.md) to run it on a Zephyr application.

## Building locally

```bash
docker buildx bake --load    # build all images
bash tests/run.sh            # run the smoke tests
```

## Upkeep

- **Weekly rebuild:** the `build` workflow also runs every Monday (03:17 UTC). That run busts the apt layer cache (`CACHE_BUST`) and re-pulls the base, so all images are rebuilt with current OS security updates and re-pushed under the same version tags.
- **Vulnerability scanning:** after every push to `main` and every weekly rebuild, the `security` workflow scans each pushed image (all bake targets, discovered automatically) with Trivy and uploads the results to the repository Security tab (one category per image). Only fixable findings are reported. Findings never block a build; the scan job turns red only for a CRITICAL vulnerability that already has a fix.
- **Dependency updates:** Dependabot opens one grouped weekly PR each for GitHub Actions and for the Docker base image. The Ubuntu `FROM` is pinned by digest; Dependabot refreshes the digest, while a new Ubuntu release is a manual change.

## License

Apache-2.0
