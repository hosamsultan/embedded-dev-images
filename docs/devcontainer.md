# Using the images from a project

## VS Code Dev Containers

1. Install Docker (Windows: WSL2 + Docker Desktop) and the VS Code **Dev Containers** extension.
2. Copy [`devcontainer/zephyr/devcontainer.json`](../devcontainer/zephyr/devcontainer.json) to `<your-app>/.devcontainer/devcontainer.json`.
3. Open the app folder in VS Code and run **Dev Containers: Reopen in Container**.
4. On first start the container runs `west init -l` + `west update` from your app's `west.yml`.
5. Build inside the container:

   ```bash
   west build -b nucleo_f411re --sysbuild .
   ```

The app repository is bind-mounted at `/workdir/<app>`. Zephyr and its modules live in a named
Docker volume at `/workdir`, so they are not re-downloaded when the container is rebuilt and file
access stays fast on Windows. To start from scratch, delete the volume `zephyr-ws-<app>`.

## Without VS Code

```bash
docker run --rm -it \
  -v zephyr-ws-myapp:/workdir \
  -v "$PWD:/workdir/myapp" \
  ghcr.io/hosamsultan/embedded-dev-images/zephyr:4.5.1-sdk1.0.1
```

## Flashing from Windows

USB devices are not passed into Docker containers on Windows by default. The simple, reliable
workflow is: **build in the container, flash from Windows.** The build directory is in your repo
folder, so Windows sees the output files directly.

With MCUboot (sysbuild), flash the merged image:

```powershell
# STM32CubeProgrammer CLI
STM32_Programmer_CLI -c port=SWD -w build\merged.hex -v -rst
```

or flash MCUboot and the signed app separately (`build\mcuboot\zephyr\zephyr.hex`,
`build\<app>\zephyr\zephyr.signed.hex`). ESP32: `esptool --port COM5 write-flash ...` on the host
(`pip install esptool`).

Advanced, not covered by CI: [usbipd-win](https://github.com/dorssel/usbipd-win) can attach a USB
device (ST-Link, ESP32 UART) to WSL2, after which `west flash` can run inside the container with the
device passed through.

## CI (GitHub Actions)

```yaml
jobs:
  build:
    runs-on: ubuntu-latest
    container: ghcr.io/hosamsultan/embedded-dev-images/zephyr:4.5.1-sdk1.0.1
    steps:
      - uses: actions/checkout@v7
        with:
          path: app
      - run: |
          west init -l app
          west update --narrow -o=--depth=1
          west build -b nucleo_f411re --sysbuild app
```
