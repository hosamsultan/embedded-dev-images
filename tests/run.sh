#!/usr/bin/env bash
# Run the smoke test of every image built by docker-bake.hcl (or the ones given).
#   tests/run.sh            # all default targets
#   tests/run.sh base       # selected targets
set -euo pipefail
cd "$(dirname "$0")/.."

# python3 on Linux/CI, python on Windows (where python3 may be a Store stub)
PY=python3; $PY -c "" 2>/dev/null || PY=python

targets=("$@")
if [ ${#targets[@]} -eq 0 ]; then
    mapfile -t targets < <(docker buildx bake --print 2>/dev/null | $PY -c 'import json,sys; print("\n".join(json.load(sys.stdin)["target"]))' | tr -d '\r')
fi

for t in "${targets[@]}"; do
    image=$(docker buildx bake --print "$t" 2>/dev/null | $PY -c 'import json,sys; print(json.load(sys.stdin)["target"][sys.argv[1]]["tags"][0])' "$t" | tr -d '\r')
    echo "::group::test $t ($image)"
    docker run --rm -v "$PWD/tests:/tests:ro" "$image" bash "/tests/$t.sh"
    echo "::endgroup::"
done
