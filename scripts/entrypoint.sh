#!/usr/bin/env bash
set -euo pipefail

# Default environment tuning for CPU-only OpenCL via POCL
: "${OMP_NUM_THREADS:=$(nproc)}"
export OMP_NUM_THREADS
export POCL_MAX_PTHREAD_COUNT="${POCL_MAX_PTHREAD_COUNT:-$OMP_NUM_THREADS}"
export OPENCL_CPU_MAX_THREADS="${OPENCL_CPU_MAX_THREADS:-$OMP_NUM_THREADS}"

# Ensure project binaries are on PATH (set by Dockerfile too)
if [[ -d /opt/AutoDock-GPU/bin ]]; then
  export PATH="/opt/AutoDock-GPU/bin:${PATH}"
fi

if [[ $# -eq 0 ]]; then
  echo "AutoDock-GPU CPU pipeline container"
  echo " "
  echo "Detected OpenCL devices:"
  if command -v clinfo >/dev/null 2>&1; then
    clinfo | grep -iE "Platform Name|Device Name" || true
  else
    echo "  clinfo not available"
  fi
  echo " "
  echo "Tools availability:"
  for t in autodock_vina vina fpocket autogrid4 obabel; do
    if command -v "$t" >/dev/null 2>&1; then
      echo "  $t: OK"
    else
      echo "  $t: missing"
    fi
  done
  echo " "
  python3 - <<'PY'
try:
    import rdkit
    from rdkit import Chem
    import meeko
    import openbabel
    print("Python deps: RDKit, Meeko, OpenBabel: OK")
except Exception as e:
    print("Python deps check reported an issue:", e)
PY
  echo " "
  echo "Usage: docker run --rm -it <image> <pipeline command> [args...]"
  echo "Example: docker run --rm -it <image> vina --help"
  exit 0
fi

# Execute provided command
exec "$@"
