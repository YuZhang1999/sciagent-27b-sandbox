#!/usr/bin/env bash
# verify.sh — confirm that all 26 Python libraries and 32 codes are present and runnable.
#   bash /opt/sciagent/verify.sh
set -u
source /opt/sciagent/activate.sh >/dev/null 2>&1 || true

echo "=================================================================="
echo " 1. Python libraries (26)"
echo "=================================================================="
python3 - <<'PY'
import sys
sys.path.insert(0, '/opt/sciagent/code')
try:
    from sandbox.registry import PY_LIBS
except Exception as e:
    print('cannot import registry:', e); sys.exit(1)
ok = bad = 0
for name, cfg in sorted(PY_LIBS.items()):
    for m in cfg.get('imports', []):
        try:
            __import__(m); print(f'  OK   {name:12s} ({m})'); ok += 1
        except Exception as e:
            print(f'  FAIL {name:12s} ({m}) {e!r}'); bad += 1
print(f'  -> PY_LIBS: {ok} ok, {bad} fail')
PY

echo
echo "=================================================================="
echo " 2. Software binaries (32)"
echo "=================================================================="
python3 - <<'PY'
import sys, os
sys.path.insert(0, '/opt/sciagent/code')
from sandbox.registry import SOFTWARE
ok = miss = 0
for name, cfg in sorted(SOFTWARE.items()):
    b = cfg.get('bin') if isinstance(cfg, dict) else None
    if b == '/bin/bash':
        print(f'  OK   {name:12s} (wrapper -> bash)'); ok += 1
    elif b and os.path.exists(b):
        print(f'  OK   {name:12s} {b}'); ok += 1
    else:
        print(f'  MISS {name:12s} {b}'); miss += 1
print(f'  -> SOFTWARE: {ok} present, {miss} missing'
      + (' (ORCA missing is expected; licence — see README)' if any(
          n == "orca" and not os.path.exists((c or {}).get("bin", ""))
          for n, c in SOFTWARE.items()) else ''))
PY

echo
echo "=================================================================="
echo " 3. Agent-path smoke tests (real sandbox tool calls)"
echo "=================================================================="
# These go through tools.sim_tools.dispatch / sandbox.runner.run_python,
# i.e. exactly the interface any LLM agent uses. No GPU is required for them.
python3 - <<'SMOKE_PY'
import sys
sys.path.insert(0, '/root/autodl-tmp/agent')
from tools.sim_tools import TOOLS, dispatch
from sandbox.runner import run_python

print(f'  tool schemas exposed to any LLM: {len(TOOLS)}')

r = run_python("print('sandbox python ok')", timeout=60)
print(f"  {'OK  ' if r.ok else 'FAIL'} run_python            -> {r.stdout.strip()}")

water = ("3\nwater\n"
         "O 0.000000 0.000000 0.117000\n"
         "H 0.000000 0.757000 -0.468000\n"
         "H 0.000000 -0.757000 -0.468000\n")
r = dispatch('run_xtb', {'input_text': water, 'timeout': 300})
print(f"  {'OK  ' if r.get('ok') else 'FAIL'} run_xtb (GFN2 water) -> {r.get('key_lines')}")

r = dispatch('run_rdkit', {'code': (
    "from rdkit import Chem\n"
    "from rdkit.Chem import Descriptors\n"
    "print(Descriptors.MolWt(Chem.MolFromSmiles('O')))")})
print(f"  {'OK  ' if r.get('ok') else 'FAIL'} run_rdkit (MolWt water) -> {r.get('stdout', '').strip()}")

r = dispatch('run_ase', {'code': (
    "from ase.build import molecule\n"
    "a = molecule('H2O')\n"
    "print(len(a), a.get_chemical_formula())")})
print(f"  {'OK  ' if r.get('ok') else 'FAIL'} run_ase (build H2O)     -> {r.get('stdout', '').strip()}")

r = dispatch('run_pyscf', {'code': (
    "from pyscf import gto, scf\n"
    "m = gto.M(atom='H 0 0 0; H 0 0 0.74', basis='sto-3g')\n"
    "print(scf.RHF(m).kernel())")})
print(f"  {'OK  ' if r.get('ok') else 'FAIL'} run_pyscf (H2 RHF)       -> {r.get('stdout', '').strip()}")

print("  NOTE run_qe and other GPU codes need the NVIDIA driver injected by `docker run --gpus all`.")
SMOKE_PY

echo
echo "Verification finished."
