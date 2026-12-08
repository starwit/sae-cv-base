#!/bin/bash
# Check that a built sae-cv-base image contains what its variant promises.
# Usage: scripts/smoke_test.sh <image> <cuda|openvino|cpu>
# Runs without a GPU (only imports and versions are checked).
set -euo pipefail

IMAGE="${1:-}"
VARIANT="${2:-}"
if [ -z "$IMAGE" ] || [ -z "$VARIANT" ]; then
    echo "Usage: $0 <image> <cuda|openvino|cpu>" >&2
    exit 1
fi

docker run --rm -i -e VARIANT="$VARIANT" "$IMAGE" python - <<'PY'
import os
import sys

variant = os.environ["VARIANT"]

from importlib.metadata import version

import torch
import torchvision

print(f"python      {sys.version.split()[0]}")
print(f"torch       {torch.__version__} (cuda: {torch.version.cuda})")
print(f"torchvision {torchvision.__version__}")
# opencv (and therefore ultralytics) cannot be imported in the bare base image: it needs libGL/libglib,
# which components install themselves (as in 0.x). So only check that they are installed.
print(f"ultralytics {version('ultralytics')}")
print(f"opencv      {version('opencv-python')}")

if variant == "cuda":
    import tensorrt
    print(f"tensorrt    {tensorrt.__version__}")
    assert torch.version.cuda == "12.8", f"expected CUDA 12.8 torch, got {torch.version.cuda}"
elif variant in ("openvino", "cpu"):
    import openvino
    print(f"openvino    {openvino.__version__}")
    assert torch.version.cuda is None, f"expected CPU-only torch, got CUDA {torch.version.cuda}"
    for unwanted in ("tensorrt", "triton"):
        try:
            __import__(unwanted)
        except ImportError:
            pass
        else:
            raise AssertionError(f"{unwanted} must not be installed in the {variant} variant")
    icd = "/etc/OpenCL/vendors/intel.icd"
    if variant == "openvino":
        assert os.path.exists(icd), f"Intel GPU runtime missing ({icd} not found)"
    else:
        assert not os.path.exists(icd), f"Intel GPU runtime must not be in the cpu variant ({icd})"
else:
    raise SystemExit(f"unknown variant {variant}")

print(f"OK: {variant}")
PY
