#!/usr/bin/env bash
# Smoke test for the built Docker image. Usage: scripts/docker_smoke_test.sh [image] [expected-arch]
set -euo pipefail

IMAGE="${1:-smartmeter-datacollector:test}"
EXPECTED_ARCH="${2:-}"

if [[ -n "$EXPECTED_ARCH" ]]; then
    actual_arch="$(docker image inspect -f '{{.Architecture}}' "$IMAGE")"
    [[ "$actual_arch" == "$EXPECTED_ARCH" ]] || { echo "Expected arch $EXPECTED_ARCH, got $actual_arch"; exit 1; }
fi

# The entrypoint must start and the default config must have been generated.
docker run --rm "$IMAGE" smartmeter-datacollector --help >/dev/null
docker run --rm "$IMAGE" test -s /data/datacollector.ini

echo "Smoke test passed for $IMAGE"
