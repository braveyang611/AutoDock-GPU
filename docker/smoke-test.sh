#!/usr/bin/env bash
set -euo pipefail

say() { printf "\n=== %s ===\n" "$*"; }

say "OpenCL platforms and devices (expect POCL CPU)"
clinfo | grep -E "Platform Name|Device Name|ICD loader"

if clinfo | grep -qi pocl; then
  echo "POCL ICD detected"
else
  echo "WARNING: POCL ICD not detected in clinfo output" >&2
fi

say "Vina version"
if command -v vina >/dev/null 2>&1; then
  vina --version || true
else
  echo "vina not found" >&2
fi

say "OpenBabel version"
if command -v obabel >/dev/null 2>&1; then
  obabel -V || true
else
  echo "openbabel/obabel not found" >&2
fi

say "RDKit and ODDT imports"
python - <<'PY'
from rdkit import Chem
from rdkit import RDLogger
RDLogger.DisableLog('rdApp.*')
from rdkit.Chem import AllChem
import oddt
print('RDKit OK:', Chem.MolFromSmiles('CCO') is not None)
print('ODDT OK:', hasattr(oddt, '__version__'))
PY

say "fpocket and autogrid availability"
command -v fpocket >/dev/null 2>&1 && fpocket -h >/dev/null || echo "fpocket missing or not runnable"
command -v autogrid4 >/dev/null 2>&1 && autogrid4 -h >/dev/null || command -v autogrid >/dev/null 2>&1 && autogrid -h >/dev/null || echo "autogrid/autogrid4 missing or not runnable"

say "AutoDock-GPU binary"
if compgen -G "/opt/AutoDock-GPU/bin/autodock_*" > /dev/null; then
  bin=$(ls -1 /opt/AutoDock-GPU/bin/autodock_* | head -n1)
  echo "Found: ${bin}"
  "$bin" -h | head -n 20 || true
else
  echo "AutoDock-GPU binary not found" >&2
fi

say "Mini pipeline dry-run"
# Convert a simple SMILES to MOL using OpenBabel
obabel -:"CCO" -omol -O /tmp/ethanol.mol
# RDKit load and make 3D conformer
python - <<'PY'
from rdkit import Chem
from rdkit.Chem import AllChem
mol = Chem.MolFromMolFile('/tmp/ethanol.mol', removeHs=False)
if mol is None:
    raise SystemExit('Failed to read MOL')
AllChem.EmbedMolecule(mol, randomSeed=0xf00d)
print('Conformer embedded')
PY

echo "Smoke test completed"
