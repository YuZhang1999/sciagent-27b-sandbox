# ============================================================================
# Dockerfile — Qwen3.8-27B-Photocatalysis scientific-software sandbox
#
# Build (from this docker/ directory, AFTER running snapshot.sh):
#     docker build -t <user>/sciagent-27b:1.0 .
#
# The image reproduces the exact environment in which the paper's 828-task
# benchmark was executed: Ubuntu 22.04.5, CUDA 12.8 (driver-agnostic), Python
# 3.12, 26 scientific Python libraries, and 32 professional codes.
#
# Design: system packages come from apt (identical Ubuntu-22.04 versions);
# the source-built and conda parts come from snapshot/*.tgz produced by
# snapshot.sh on the original machine, restored to the SAME absolute paths so
# that sandbox/registry.py runs unchanged.
# ============================================================================
FROM nvidia/cuda:12.8.0-cudnn-devel-ubuntu22.04

ARG DEBIAN_FRONTEND=noninteractive

# ---- 1. system scientific software (apt) -----------------------------------
# cp2k, nwchem, gpaw, openmx, packmol, openmolcas, wannier90, openfoam11, R
# openfoam11 lives in the upstream OpenFOAM repository, not in the Ubuntu
# archive, so add that repo and its signing key first (same as on the
# training machine; files are kept in env/ for reproducibility).
COPY env/openfoam.list /etc/apt/sources.list.d/openfoam.list
COPY env/openfoam.gpg /etc/apt/trusted.gpg.d/openfoam.gpg
RUN apt-get update && apt-get install -y --no-install-recommends \
        cp2k gpaw openmx packmol openmolcas wannier90 openfoam11 r-base \
        nwchem nwchem-openmpi libopenmpi-dev openmpi-bin \
        libopenblas-dev libscalapack-openmpi-dev gfortran cmake \
        zstd ca-certificates wget git bzip2 file less vim \
    && rm -rf /var/lib/apt/lists/*

# ---- 2. restore the validated environment snapshots ------------------------
# Paths are preserved exactly so that registry.py's absolute paths resolve.
COPY snapshot/ /snapshot/
RUN mkdir -p /root/autodl-tmp/conda /root/autodl-tmp/build /opt \
 && tar --zstd -xf /snapshot/root_miniconda3.tgz      -C /root \
 && tar --zstd -xf /snapshot/root_idaes.tgz           -C /root \
 && tar --zstd -xf /snapshot/autodl_conda_envs.tgz    -C /root/autodl-tmp/conda \
 && tar --zstd -xf /snapshot/autodl_apps.tgz          -C /root/autodl-tmp \
 && tar --zstd -xf /snapshot/autodl_nvhpc.tgz         -C /root/autodl-tmp \
 && tar --zstd -xf /snapshot/autodl_build_qe.tgz      -C /root/autodl-tmp/build \
 && tar --zstd -xf /snapshot/autodl_venvs.tgz         -C /root/autodl-tmp \
 && tar --zstd -xf /snapshot/autodl_venv_grpo.tgz    -C /root/autodl-tmp \
 && tar --zstd -xf /snapshot/opt_openfoam11.tgz       -C /opt \
 && tar --zstd -xf /snapshot/autodl_data.tgz          -C /root/autodl-tmp \
 && rm -rf /snapshot \
 && ldconfig

# ---- 3. runtime environment ------------------------------------------------
ENV CONDA_ROOT=/root/miniconda3
ENV NVHPC=/root/autodl-tmp/nvhpc_sdk/Linux_x86_64/25.9
ENV ESPSRESSO_PSEUDO=/root/autodl-tmp/agent/data/qe/pseudo_merged
ENV OMPI_ALLOW_RUN_AS_ROOT=1
ENV OMPI_ALLOW_RUN_AS_ROOT_CONFIRM=1
ENV PATH=/root/miniconda3/bin:\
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
/opt/openfoam11/platforms/linux64GccDPInt32Opt/bin:\
/root/miniconda3/bin:$PATH

# ---- 4. agent + sandbox + benchmarks + entry points ------------------------
# code/   : reproducibility scripts (corpus / SFT / fusion / eval / YaRN)
# agent/  : the *runnable* agent — multiturn_agent.py, sandbox, rewards, tools,
#           harness CLI (sciflow), eval entry points and the 800/500-task
#           benchmark definitions (produced by pack_agent.sh).
COPY code/ /opt/sciagent/code/
COPY agent/ /root/autodl-tmp/agent/
COPY activate.sh /opt/sciagent/activate.sh
COPY verify.sh /opt/sciagent/verify.sh
COPY entrypoint.sh /opt/sciagent/entrypoint.sh
COPY sciflow /usr/local/bin/sciflow
COPY fetch_model.sh /opt/sciagent/fetch_model.sh
COPY serve_model.sh /opt/sciagent/serve_model.sh
COPY tool_server.py /opt/sciagent/tool_server.py
COPY generic_agent.py /opt/sciagent/generic_agent.py
COPY serve_tools.sh /opt/sciagent/serve_tools.sh
COPY README.md /opt/sciagent/README.md
RUN chmod +x /opt/sciagent/*.sh /usr/local/bin/sciflow

WORKDIR /workspace
SHELL ["/bin/bash", "-lc"]
ENTRYPOINT ["/opt/sciagent/entrypoint.sh"]
