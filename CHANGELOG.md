# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).
Images are published as `starwitorg/sae-cv-base:<version>-<variant>` (variants: `cuda`, `openvino`, `cpu`).

## [Unreleased]

## [1.0.0] - 2026-12-08

First release from this repository. All library versions are the same as in the legacy all-in-one image `0.3.0`.
Only the split into variants removes packages, and the `openvino`/`cpu` variants use the CPU build of the same PyTorch release.

### Added
- Three image variants, built from one multi-target `Dockerfile`, each with its own locked dependencies under `variants/`:
  - `cuda`: PyTorch 2.7.1+cu128, TorchVision 0.22.1+cu128, TensorRT 10.13.2.6
  - `openvino`: OpenVINO 2025.4.1, Intel GPU runtime (IGC 2.22.2, compute-runtime 25.44.36015.8), PyTorch 2.7.1+cpu, TorchVision 0.22.1+cpu
  - `cpu`: OpenVINO 2025.4.1 (CPU inference only), PyTorch 2.7.1+cpu, TorchVision 0.22.1+cpu
- Shared by all variants: `python:3.13.10-slim-trixie` base image, Ultralytics 8.3.191
- Release workflow: bumps `VERSION`, cuts this changelog, creates the GitHub release, and builds, tests and pushes all variants
- PR build workflow that builds and smoke-tests all variants
- `scripts/build.sh` and `scripts/smoke_test.sh` for local builds
- This changelog

### Changed
- Moved from `starwit/build-containers` (`sae-cv-base/`) to this repository
- New tag scheme `<version>-<variant>`, replacing the single `<version>` tag
- The image version now lives in `VERSION` rather than `pyproject.toml`

### Removed
- The all-in-one image combining CUDA, TensorRT, OpenVINO and the Intel GPU runtime. Pick the variant that fits the target hardware. The legacy tags `0.1.0` to `0.3.0` stay available on Docker Hub.

## 0.x (legacy)

Versions `0.1.0` to `0.3.0` were single all-in-one images built by hand from
[starwit/build-containers](https://github.com/starwit/build-containers/tree/main/sae-cv-base).

[Unreleased]: https://github.com/starwit/sae-cv-base/compare/1.0.0...HEAD
[1.0.0]: https://github.com/starwit/sae-cv-base/releases/tag/1.0.0
