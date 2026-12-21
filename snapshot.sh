#!/usr/bin/env bash
# ============================================================================
# snapshot.sh — package the *working* scientific-software environment of
# Qwen3.8-27B-Photocatalysis into tarballs that Dockerfile then re-hydrates.
#
# Run this ON THE ORIGINAL MACHINE (the one where all 32 codes work), from
# inside this docker/ directory:
#
#     bash snapshot.sh            # -> snapshot/*.tgz   (~20 GB compressed)
#
# Why snapshots instead of a from-scratch build: the 32 codes were brought up
# through a long debugging effort (see sandbox/registry.py). Some are
# source-built with machine-specific MPI/CUDA flags (QE-GPU, LAMMPS, GROMACS),
# so rebuilding them byte-for-byte is fragile. Packaging the validated
# install prefixes reproduces the exact binaries the paper used.
#
# What is packaged (paths preserved so registry.py works unchanged):
#   /root/miniconda3                     base env: Python 3.12 + 23 scientific libs + torch/vllm
#   /root/autodl-tmp/conda/envs          abinit / phyapps / psi4new / omedit / omkm ...
#   /root/autodl-tmp/apps                source-built + prebuilt codes (ORCA excluded: licence)
#   /root/autodl-tmp/nvhpc_sdk           NVHPC 25.9 MPI runtime used by QE
#   /root/autodl-tmp/build/qe-7.5-build-gpu   QE 7.5 install prefix
#   /root/autodl-tmp/venvs/matminer      matminer isolated venv
#   /opt/openfoam11                      OpenFOAM 11
#   autodl-tmp/agent/data + pseudopotentials
#   /root/.idaes                       IDAES solver binaries (ipopt etc.) used by the idaes/pyomo libraries
#
# ORCA is intentionally NOT packaged: its licence forbids redistribution.
# The registry keeps the ORCA entry; users drop their own ORCA into
# /root/autodl-tmp/apps/orca (see README §Licence).
# ============================================================================
set -euo pipefail

SRC=/root/autodl-tmp
OUT="$(pwd)/snapshot"
mkdir -p "$OUT"
TAR=(tar --numeric-owner --use-compress-program='zstd -T0 -3')

echo "[1/9] /root/miniconda3 (base env; excluding pkgs cache + pip cache)"
"${TAR[@]}" -cf "$OUT/root_miniconda3.tgz" -C /root \
    --exclude='miniconda3/pkgs' \
    --exclude='miniconda3/envs' \
    --exclude='miniconda3/.cache' \
    miniconda3

echo "[2/9] conda envs"
"${TAR[@]}" -cf "$OUT/autodl_conda_envs.tgz" -C "$SRC/conda" \
    --exclude='envs/*/pkgs' \
    envs

echo "[3/9] apps (source-built codes; ORCA and *.bak excluded)"
"${TAR[@]}" -cf "$OUT/autodl_apps.tgz" -C "$SRC" \
    --exclude='apps/orca' \
    --exclude='apps/*.bak*' \
    --exclude='apps/gomc_examples' \
    apps

echo "[4/9] NVHPC 25.9 MPI runtime"
"${TAR[@]}" -cf "$OUT/autodl_nvhpc.tgz" -C "$SRC" nvhpc_sdk

echo "[5/9] QE 7.5 install prefix"
"${TAR[@]}" -cf "$OUT/autodl_build_qe.tgz" -C "$SRC/build" qe-7.5-build-gpu

echo "[6/9] matminer venv"
"${TAR[@]}" -cf "$OUT/autodl_venvs.tgz" -C "$SRC" venvs

echo "[7/9] OpenFOAM 11"
"${TAR[@]}" -cf "$OUT/opt_openfoam11.tgz" -C /opt openfoam11

echo "[8/9] pseudopotentials + sandbox data"
"${TAR[@]}" -cf "$OUT/autodl_data.tgz" -C "$SRC" \
    agent/data/qe \
    apps/qe-pseudo \
    apps/siesta_psf \
    apps/skfiles \
    apps/pseudos 2>/dev/null || \
"${TAR[@]}" -cf "$OUT/autodl_data.tgz" -C "$SRC" agent/data/qe

echo "[9c/9] paper's evaluation interpreter (vllm 0.19.1 / torch 2.10)"
"${TAR[@]}" -cf "$OUT/autodl_venv_grpo.tgz" -C "$SRC" venv_grpo

echo "[9b/9] IDAES solver binaries (ipopt/cbc/bonmin; needed by the idaes/pyomo libraries)"
"${TAR[@]}" -cf "$OUT/root_idaes.tgz" -C /root .idaes

echo "[9/9] environment records (for audit / optional rebuild)"
cp -f env/pip-freeze-base.txt "$OUT/" 2>/dev/null || true
cp -f env/apt-science-packages.txt "$OUT/" 2>/dev/null || true

echo
echo "Done. Snapshot written to $OUT :"
du -sh "$OUT"/* 2>/dev/null
echo
echo "Next: docker build -t <user>/sciagent-27b:1.0 .   (see build.sh)"
