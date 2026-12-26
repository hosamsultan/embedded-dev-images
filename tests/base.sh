#!/usr/bin/env bash
# Smoke test for the base image: tools present, cppcheck MISRA addon works, Python
# venv writable, non-root user.
set -euo pipefail

for tool in cmake ninja make gcc g++ git curl dtc ccache python3 pip cppcheck; do
    command -v "$tool" >/dev/null || { echo "missing: $tool"; exit 1; }
done

cmake --version | head -1
ninja --version
python3 --version
dtc --version
cppcheck --version

# MISRA addon: --enable=style is required, MISRA findings have severity "style" and are
# silently dropped without it. The build dir keeps cppcheck's dump files out of the
# read-only source tree.
misra() {
    local build_dir
    build_dir="$(mktemp -d)"
    cppcheck --quiet --std=c99 --addon=misra --enable=style --suppress=missingIncludeSystem \
        --error-exitcode=2 --cppcheck-build-dir="$build_dir" --template='{id}:{line}' "$1" 2>&1
}

status=0
report="$(misra "$(dirname "$0")/misra/violations.c")" || status=$?
echo "$report"
[ "$status" -eq 2 ] || { echo "violations.c: expected cppcheck exit 2, got $status"; exit 1; }
for rule in 7.1 15.1 15.6 16.4 17.2 21.3; do
    grep -q "^misra-c2012-${rule}:" <<<"$report" || { echo "MISRA rule $rule not reported"; exit 1; }
done

status=0
report="$(misra "$(dirname "$0")/misra/clean.c")" || status=$?
[ "$status" -eq 0 ] || { echo "clean.c: expected no findings, got exit $status:"; echo "$report"; exit 1; }

[ "$(id -un)" = "dev" ] && [ "$(id -u)" = "1000" ] || { echo "expected user dev (1000), got $(id -un) ($(id -u))"; exit 1; }
[ "$(command -v python3)" = "/opt/venv/bin/python3" ] || { echo "python3 is not the venv one"; exit 1; }
pip install --quiet --dry-run west >/dev/null   # venv is usable by the dev user
[ -w /workdir ] || { echo "/workdir not writable by dev"; exit 1; }
sudo -n true                                    # passwordless sudo

echo "base: OK"
