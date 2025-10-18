# AutoDock-GPU Makefile

# ------------------------------------------------------
# Note that environment variables must be defined
# before compiling
# DEVICE?
# if DEVICE=CPU: CPU_INCLUDE_PATH?, CPU_LIBRARY_PATH?
# if DEVICE=GPU: GPU_INCLUDE_PATH?, GPU_LIBRARY_PATH?
#
# Cuda will be automatically detect and used as the
# when these conditions are true:
#      - DEVICE=CUDA *XOR*
#      - DEVICE=GPU *AND*
#      - nvcc exists *AND*
#      - GPU_INCLUDE_PATH =<path to Cuda includes> *AND*
#      - GPU_LIBRARRY_PATH=<path to Cuda libraries> *AND*
#      - a test code (including cuda_runtime_api.h,
#        and linking to -lcuda and -lcudart) is
#        succesfully compiled
# in any other case, OpenCL will be used
# OpenCL GPU path can be explicitly used with
# DEVICE=OCLGPU
# ------------------------------------------------------
# Choose OpenCL device
# Valid values: CPU, GPU, CUDA, OCLGPU, OPENCL

OVERLAP = ON

ifeq ($(DEVICE), $(filter $(DEVICE),GPU CUDA))
MIN_COMPUTE:=50
ifeq ($(TENSOR), ON)
MIN_COMPUTE:=80
endif
TARGETS_SUPPORTED := $(shell ./test_cuda.sh nvcc "$(GPU_INCLUDE_PATH)" "$(GPU_LIBRARY_PATH)" "$(TARGETS)" "$(MIN_COMPUTE)")
# if user specifies DEVICE=GPU the test result determines wether CUDA will be used or not
ifeq ($(TARGETS_SUPPORTED),)
ifeq ($(DEVICE),CUDA)
$(error Cuda verification failed)
else
$(info Cuda is not available, using OpenCL)
$(info )
override DEVICE:=GPU
export
endif
else
override TARGETS:=$(TARGETS_SUPPORTED)
export
override DEVICE:=CUDA
endif
endif
ifeq ($(DEVICE),CUDA)
override DEVICE:=GPU
export
include Makefile.Cuda
else
ifeq ($(DEVICE),$(filter $(DEVICE),OCLGPU OPENCL))
override DEVICE:=GPU
export
$(info Using OpenCL)
$(info )
endif
$(info Please make sure to set environment variables)
$(info GPU_INCLUDE_PATH and GPU_LIBRARY_PATH)
$(info )
include Makefile.OpenCL
endif

# -----------------------------
# Docker buildx helper targets
# -----------------------------
DOCKER_FILE ?= docker/Dockerfile.cpu
IMAGE ?= autodock-gpu/cpu:latest
IMAGE_ARM64 ?= autodock-gpu/cpu:arm64
BUILDER ?= adgpu-multi

.PHONY: docker-buildx-setup docker-buildx-build-multi docker-buildx-build-arm64-local docker-smoke-test-arm64 docker-run-arm64

# Create and use a buildx builder and install binfmt for QEMU emulation
# Safe to re-run
docker-buildx-setup:
	    @docker buildx ls | grep -q "$(BUILDER)" || docker buildx create --name "$(BUILDER)" --use --driver docker-container
	    @docker buildx use "$(BUILDER)"
	    @docker run --privileged --rm tonistiigi/binfmt --install all

# Build and push a multi-arch image (set IMAGE to a registry/repo you can push to)
docker-buildx-build-multi: docker-buildx-setup
	    docker buildx build -f "$(DOCKER_FILE)" \
	      --platform linux/amd64,linux/arm64 \
	      -t "$(IMAGE)" \
	      --push \
	      .

# Build linux/arm64 locally and load it into the Docker engine (useful on Apple Silicon)
docker-buildx-build-arm64-local: docker-buildx-setup
	    docker buildx build -f "$(DOCKER_FILE)" \
	      --platform linux/arm64 \
	      -t "$(IMAGE_ARM64)" \
	      --load \
	      .

# Run the arm64 smoke test under emulation (on Intel) or natively (on Apple Silicon)
docker-smoke-test-arm64:
	    docker run --rm --platform linux/arm64 "$(IMAGE_ARM64)" /usr/local/bin/smoke-test.sh

# Convenience: run an interactive shell for the arm64 image
docker-run-arm64:
	    docker run -it --rm --platform linux/arm64 "$(IMAGE_ARM64)" bash
