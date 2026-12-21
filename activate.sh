#!/usr/bin/env bash
# activate.sh — source this to put the 32 codes and the Python stack on PATH.
#   source /opt/sciagent/activate.sh
export CONDA_ROOT=/root/miniconda3
export NVHPC=/root/autodl-tmp/nvhpc_sdk/Linux_x86_64/25.9
export ESPSRESSO_PSEUDO=/root/autodl-tmp/agent/data/qe/pseudo_merged
export OMPI_ALLOW_RUN_AS_ROOT=1
export OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1
export OMPI_MCA_coll_hcoll_enable=0

export PATH=/root/miniconda3/bin:\
/root/autodl-tmp/conda/envs/phyapps/bin:\
/root/autodl-tmp/apps/xtb/bin:\
/root/autodl-tmp/apps/crest:\
/root/autodl-tmp/apps/raspa2/bin:\
/root/autodl-tmp/apps/gomc/bin:\
/root/autodl-tmp/apps/octopus/bin:\
/root/autodl-tmp/apps/yambo/bin:\
/root/autodl-tmp/apps/elk-serial/bin:\
/root/autodl-tmp/apps/openmkm/bin:\
/root/autodl-tmp/apps/cassandra/bin:\
/root/autodl-tmp/build/qe-7.5-build-gpu/bin:\
$PATH

# NVHPC MPI runtime (needed by Quantum ESPRESSO; also used by registry.py)
export LD_LIBRARY_PATH=$NVHPC/compilers/lib:$NVHPC/comm_libs/13.0/hpcx/hpcx-2.24/ompi/lib:${LD_LIBRARY_PATH:-}
export PATH=$NVHPC/comm_libs/mpi/bin:$PATH

echo "sciagent-27b environment activated. python -> $(command -v python)"
echo "  QE: pw.x $(command -v pw.x || echo MISSING)"
echo "  xtb: $(command -v xtb || echo MISSING)"
echo "For OpenFOAM use its own environment: source /opt/openfoam11/etc/bashrc"
