#!/bin/bash
# Build one variant of sae-cv-base locally.
# Usage: scripts/build.sh <cuda|openvino|cpu> [tag]
#   tag defaults to "$(cat VERSION)-<variant>"
# Needs poetry with poetry-plugin-export installed.
set -euo pipefail

IMAGE_REPOSITORY=starwitorg/sae-cv-base
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

VARIANT="${1:-}"
case "$VARIANT" in
    cuda|openvino|cpu) ;;
    *) echo "Usage: $0 <cuda|openvino|cpu> [tag]" >&2; exit 1 ;;
esac

VERSION="$(tr -d '[:space:]' < "$ROOT_DIR/VERSION")"
IMAGE_TAG="${2:-$VERSION-$VARIANT}"
IMAGE="$IMAGE_REPOSITORY:$IMAGE_TAG"

poetry -C "$ROOT_DIR/variants/$VARIANT" export --without-hashes -o requirements.txt

docker build \
    --target "$VARIANT" \
    --build-arg VERSION="$VERSION" \
    -t "$IMAGE" \
    "$ROOT_DIR"

SIZE_BYTES="$(docker image inspect --format '{{.Size}}' "$IMAGE")"
echo
echo "Built $IMAGE ($(numfmt --to=iec --suffix=B "$SIZE_BYTES"))"
