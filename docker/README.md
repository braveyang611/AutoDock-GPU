Docker CPU/OpenCL image (multi-arch: linux/amd64, linux/arm64)

This Dockerfile builds an Ubuntu 24.04 based image with:
- POCL OpenCL ICD (CPU device)
- RDKit, OpenBabel, AutoDock Vina, AutoGrid4, fpocket, PLIP, ODDT via conda-forge/bioconda
- AutoDock-GPU built for the OpenCL backend (using POCL)

Build with docker buildx

1) Ensure buildx and QEMU are set up:

   docker buildx create --name adgpu-multi --use --driver docker-container || true
   docker run --privileged --rm tonistiigi/binfmt --install all

2) Build both amd64 and arm64 and push to a registry (recommended for multi-arch manifests):

   export IMAGE=autodock-gpu/cpu:latest
   docker buildx build -f docker/Dockerfile.cpu \
     --platform linux/amd64,linux/arm64 \
     -t ${IMAGE} \
     --push \
     .

3) Build only arm64 locally and load into the Docker engine (useful on Apple Silicon):

   docker buildx build -f docker/Dockerfile.cpu \
     --platform linux/arm64 \
     -t autodock-gpu/cpu:arm64 \
     --load \
     .

4) Run the smoke test under arm64 (emulated on Intel or native on Apple Silicon):

   docker run --rm --platform linux/arm64 autodock-gpu/cpu:arm64 /usr/local/bin/smoke-test.sh

Makefile targets

Convenience targets are available in the root Makefile:
- docker-buildx-setup: create/use a buildx builder and install binfmt for emulation
- docker-buildx-build-multi: build and push a multi-arch image (set IMAGE)
- docker-buildx-build-arm64-local: build linux/arm64 locally and load it
- docker-smoke-test-arm64: run the arm64 smoke test via buildx/qemu

Notes
- clinfo inside the image should list a POCL CPU device.
- AutoDock-GPU OpenCL binaries are installed under /opt/AutoDock-GPU/bin and symlinked into /usr/local/bin.
- To ensure POCL is used, the image sets OCL_ICD_VENDORS=/etc/OpenCL/vendors.
