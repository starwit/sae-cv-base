# sae-cv-base
Versioned base images for SAE components that run computer vision. Components build on top of
the variant that fits their target hardware, so a host only needs to download the heavy CV stack once.

Images are published as `starwitorg/sae-cv-base:<version>-<variant>`. See [CHANGELOG.md](CHANGELOG.md) for what changed in each release.

## Variants
All variants are based on `python:3.13.10-slim-trixie` and contain Ultralytics, PyTorch and TorchVision.

| Variant | Tag | Contents | Host requirements |
| --- | --- | --- | --- |
| `cuda` | `<version>-cuda` | PyTorch / TorchVision built for CUDA 12.8, TensorRT | NVIDIA driver >= 570, NVIDIA Container Toolkit, container started with `--gpus all` |
| `openvino` | `<version>-openvino` | OpenVINO, Intel GPU runtime (OpenCL + Level Zero), CPU-only PyTorch | for Intel GPUs: `/dev/dri` passed into the container (e.g. `--device /dev/dri`) |
| `cpu` | `<version>-cpu` | OpenVINO (CPU inference), CPU-only PyTorch | none |

Exact package versions are pinned in `variants/<variant>/poetry.lock` and listed in the changelog.

The CUDA 12.8 PyTorch builds support Blackwell GPUs (`sm_120`, e.g. RTX 50xx). Driver >= 570 is required for all NVIDIA GPUs, not only Blackwell.

## Using the image in a component
```dockerfile
ARG CV_BASE_TAG=1.0.0-cuda
FROM starwitorg/sae-cv-base:${CV_BASE_TAG}
```
Build a different variant with `docker build --build-arg CV_BASE_TAG=1.0.0-openvino ...`.

- Keep the base packages (torch, torchvision, ultralytics, openvino, tensorrt) out of the requirements your component installs, or pip may replace them. Put them in a dev group pinned to the variant's versions (object-detector does this) so local development matches the image.
- The model format must match the variant: TensorRT `.engine` → `cuda`; OpenVINO model → `openvino` or `cpu`; `.pt` → any variant. Ultralytics tries to pip-install a missing backend at runtime, which fails or bloats the container.
- The legacy all-in-one tags `0.1.0` to `0.3.0` stay available, so components that still use them keep building.

## Repository layout
| Path | Purpose |
| --- | --- |
| `VERSION` | Current image version (bumped by the release workflow) |
| `Dockerfile` | One build target per variant (`--target cuda\|openvino\|cpu`) |
| `variants/<variant>/` | Poetry project with the variant's pinned dependencies and lock file |
| `scripts/build.sh` | Local build of one variant |
| `scripts/smoke_test.sh` | Checks a built image contains what its variant promises |
| `scripts/prepare_release.py` | Bumps `VERSION` and cuts the changelog (used by the release workflow) |

## Building locally
Needs Docker and Poetry 2 with `poetry-plugin-export`.
```bash
scripts/build.sh cuda                      # -> starwitorg/sae-cv-base:<VERSION>-cuda, prints the image size
scripts/smoke_test.sh starwitorg/sae-cv-base:$(cat VERSION)-cuda cuda
```

## Updating dependencies
1. Change the pins in `variants/<variant>/pyproject.toml`. `openvino` and `cpu` have the same Python dependencies, so keep them in sync. `torch` and `torchvision` must stay a matching pair (e.g. 2.7.1 ↔ 0.22.1) and come from the PyTorch index of the variant (`cu128` or `cpu`).
2. Run `poetry -C variants/<variant> lock`. Don't use `--regenerate` or `poetry update` unless you really want to update every transitive dependency.
3. Build and smoke-test the affected variants locally.
4. Describe the change under `## [Unreleased]` in `CHANGELOG.md`.

## Releasing
1. Make sure `## [Unreleased]` in `CHANGELOG.md` describes every change (the release fails if it is empty).
2. Run the **Create release** workflow and pick `patch`, `minor` or `major`.

The workflow bumps `VERSION`, moves the Unreleased notes into a new version section, commits, tags, and creates the GitHub release with those notes. Then it builds, smoke-tests and pushes all three variants as `starwitorg/sae-cv-base:<version>-<variant>`. Every pull request builds and smoke-tests all variants without pushing. Both workflows report the image sizes in the run summary.
