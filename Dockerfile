# Multi-variant sae-cv-base image. Build one variant with `--target <cuda|openvino|cpu>`.
# Requires variants/<variant>/requirements.txt, which is exported from the variant's poetry.lock
# (scripts/build.sh and the CI workflows do this).

FROM python:3.13.10-slim-trixie AS base

ARG VERSION=dev
LABEL org.opencontainers.image.title="sae-cv-base" \
      org.opencontainers.image.description="Base image for SAE computer vision components" \
      org.opencontainers.image.source="https://github.com/starwit/sae-cv-base" \
      org.opencontainers.image.licenses="AGPL-3.0" \
      org.opencontainers.image.version="${VERSION}"


# Intel GPU runtime (OpenCL + Level Zero), only used by the openvino variant
FROM base AS intel-runtime

RUN mkdir temp_intel && cd temp_intel && \
    apt-get update && apt-get install -y --no-install-recommends ocl-icd-libopencl1 wget && \
    wget https://github.com/intel/intel-graphics-compiler/releases/download/v2.22.2/intel-igc-core-2_2.22.2+20121_amd64.deb && \
    wget https://github.com/intel/intel-graphics-compiler/releases/download/v2.22.2/intel-igc-opencl-2_2.22.2+20121_amd64.deb && \
    wget https://github.com/intel/compute-runtime/releases/download/25.44.36015.8/intel-ocloc_25.44.36015.8-0_amd64.deb && \
    wget https://github.com/intel/compute-runtime/releases/download/25.44.36015.8/intel-opencl-icd_25.44.36015.8-0_amd64.deb && \
    wget https://github.com/intel/compute-runtime/releases/download/25.44.36015.8/libigdgmm12_22.8.2_amd64.deb && \
    wget https://github.com/intel/compute-runtime/releases/download/25.44.36015.8/libze-intel-gpu1_25.44.36015.8-0_amd64.deb && \
    dpkg -i *.deb && \
    cd .. && rm -rf temp_intel && \
    apt-get purge -y --auto-remove wget && \
    rm -rf /var/lib/apt/lists/*


# NVIDIA: PyTorch (CUDA 12.8) + TensorRT
FROM base AS cuda
LABEL de.starwit.sae-cv-base.variant="cuda"
COPY variants/cuda/requirements.txt /requirements.txt
# Drop TensorRT's builder resource for Windows-target engines (~1.7 GB, unused on Linux).
# Must happen in the same layer as the install to actually reduce image size.
RUN pip install --no-cache-dir -r /requirements.txt && \
    rm -f "$(python -c 'import tensorrt_libs,os;print(os.path.dirname(tensorrt_libs.__file__))')"/libnvinfer_builder_resource_win.so.*


# Intel: OpenVINO + Intel GPU runtime, CPU-only PyTorch
FROM intel-runtime AS openvino
LABEL de.starwit.sae-cv-base.variant="openvino"
COPY variants/openvino/requirements.txt /requirements.txt
RUN pip install --no-cache-dir -r /requirements.txt


# CPU only: OpenVINO (CPU inference), CPU-only PyTorch
FROM base AS cpu
LABEL de.starwit.sae-cv-base.variant="cpu"
COPY variants/cpu/requirements.txt /requirements.txt
RUN pip install --no-cache-dir -r /requirements.txt
