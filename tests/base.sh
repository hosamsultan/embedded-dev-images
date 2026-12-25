#!/usr/bin/env bash
# Smoke test for the base image: tools present, Python venv writable, non-root user.
set -euo pipefail

for tool in cmake ninja make gcc g++ git curl dtc ccache python3 pip; do
    command -v "$tool" >/dev/null || { echo "missing: $tool"; exit 1; }
done

cmake --version | head -1
ninja --version
python3 --version
dtc --version

[ "$(id -un)" = "dev" ] && [ "$(id -u)" = "1000" ] || { echo "expected user dev (1000), got $(id -un) ($(id -u))"; exit 1; }
[ "$(command -v python3)" = "/opt/venv/bin/python3" ] || { echo "python3 is not the venv one"; exit 1; }
pip install --quiet --dry-run west >/dev/null   # venv is usable by the dev user
[ -w /workdir ] || { echo "/workdir not writable by dev"; exit 1; }
sudo -n true                                    # passwordless sudo

echo "base: OK"
