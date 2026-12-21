---
license: apache-2.0
language:
  - en
  - zh
tags:
  - container-image
  - docker
  - scientific-computing
  - computational-chemistry
  - materials-science
  - quantum-chemistry
  - molecular-dynamics
  - scientific-software
  - sandbox
  - reproducibility
---

# sciagent-27b — Scientific Computing Sandbox Image / 科学计算沙箱镜像

| Document control / 文档信息 | Value / 内容 |
|---|---|
| Document ID / 文档编号 | `SCIAGENT-27B-IMG-1.0` |
| Revision / 版本 | 1.0, 2026-12-21 |
| Applies to / 适用对象 | `sciagent-27b:1.0`, `sciagent-27b:latest` |
| Archive / 归档包 | `sciagent-27b_1.0.tar`, 32,774,553,600 bytes (32.8 GB), 24 layers / 24 层 |
| SHA-256 of archive / 归档包校验值 | `87aa8b5c69a8443f8b21ee6896645728b991d08a85e3822f2a02cece59ef2c3c` |
| Base image / 基础镜像 | `nvidia/cuda:12.8.0-cudnn-devel-ubuntu22.04` (linux/amd64) |
| Distribution / 发布位置 | ModelScope `yuzhang1999/sciagent-27b-sandbox`; GitHub `YuZhang1999/sciagent-27b-sandbox`, release `v1.0` |

## 0. Abstract / 摘要

**EN** — This document specifies a container image that provides the execution environment of the 828-task SciAgent benchmark in photocatalysis and computational chemistry. The image contains 31 of the 32 professional scientific codes supported by the benchmark (ORCA is excluded for licence reasons), 26 Python scientific libraries, the execution sandbox, a tool dispatch layer and a multi-turn agent loop. The container runs offline. Model weights are not included and are obtained separately. The image reproduces the environment in which the benchmark results of the base model, of the cold-start SFT + LoRA-fusion model (s = 0.6) and of its 1,010,000-token YaRN extension were obtained.

**中文** — 本文档规定一个容器镜像，用于提供光催化与计算化学 SciAgent 828 题基准的执行环境。镜像包含基准所支持的 32 个专业科学软件中的 31 个（ORCA 因许可限制未包含）、26 个 Python 科学库、执行沙箱、工具分派层以及多轮智能体循环。容器可离线运行。模型权重不在镜像内，需另行获取。镜像可复现基座模型、冷启动 SFT + LoRA 融合模型（s = 0.6）及其 1,010,000 token YaRN 扩展版本的基准结果所依赖的环境。

## 1. Scope and intended use / 适用范围

**EN** — The image is intended for (i) reproduction of the benchmark values reported in the accompanying paper, including per-task re-scoring of stored execution records; (ii) direct use of the 31 bundled professional codes and of the 26 Python libraries without manual installation; and (iii) operation as a tool backend that any OpenAI-compatible language model can drive. It is not a general-purpose scientific distribution: the binaries are those validated on the authors' server, several of them built from source with specific MPI and CUDA settings (see §8).

**中文** — 本镜像用于：（i）复现配套论文报告的基准数值，包括对存档执行记录的逐题重判；（ii）无需手工安装即可直接调用随镜像提供的 31 个专业软件与 26 个 Python 科学库；（iii）作为工具后端，由任意 OpenAI 兼容语言模型驱动。本镜像不是通用的科学计算发行版：其中的二进制文件为作者服务器上经校验的版本，部分系按特定 MPI 与 CUDA 参数从源码编译（见 §8）。

## 2. Image specification / 镜像规格

| Property / 属性 | Value / 值 |
|---|---|
| Tags / 标签 | `sciagent-27b:1.0`, `sciagent-27b:latest` |
| Image ID / 镜像 ID | `sha256:65a3b15fa99b08a2c77a249309e331f4fb091acde0d36466512456ddcd2f2f70` |
| Archive / 归档包 | 32,774,553,600 bytes (32.8 GB), 24 layers / 24 层 |
| Architecture / 架构 | linux/amd64 |
| Operating system / 操作系统 | Ubuntu 22.04.5 LTS, glibc 2.35 |
| CUDA | Runtime 12.8; NVIDIA driver ≥ 520 / 需 NVIDIA 驱动 ≥ 520 |
| Python | 3.12 (`/root/miniconda3`) |
| Base ML stack / 基础机器学习栈 | torch 2.8.0+cu128, transformers 5.17.0, peft 0.20.0, vllm 0.11.0 |
| Evaluation stack / 论文评测栈 | `venv_grpo`: vllm 0.19.1, torch 2.10.0+cu128 |
| Entry point / 入口 | `/opt/sciagent/entrypoint.sh` |
| CLI entry / 命令行入口 | `/usr/local/bin/sciflow` |
| Tool schemas / 工具 schema | 58 (OpenAI function-calling format / OpenAI 函数调用格式) |

### 2.1 Layer composition / 镜像层组成

The base image supplies 12 layers (`nvidia/cuda:12.8.0-cudnn-devel-ubuntu22.04`, imported layer by layer with digest verification / 基础镜像提供 12 层，逐层导入并校验 digest). The remaining 12 layers / 其余 12 层：

| Layer / 层 | Contents / 内容 | Uncompressed / 解压后 (GB) |
|---|---|---:|
| `apt` | CP2K 9.1, GPAW 22.1.0, OpenMX 3.8.5, Packmol 20.010, OpenMolcas 21.10, Wannier90 3.1.0, OpenFOAM 11, R 4.1.2, NWChem 7.0.2, OpenMPI | 2.59 |
| `miniconda` | Python 3.12, 26 scientific libraries, torch / transformers / peft / vllm | 17.13 |
| `condaenvs` | ABINIT, `phyapps` (SIESTA, DFTB+, PLUMED, AmberTools), `psi4new`, `omedit` | 12.84 |
| `apps` | xtb, CREST, LAMMPS, GROMACS, Octopus, Yambo, RASPA2, GOMC, Cassandra, OpenMKM, OpenLB, Elk | 1.75 |
| `nvhpc` | NVHPC 25.9 MPI runtime, required by Quantum ESPRESSO / Quantum ESPRESSO 依赖 | 13.47 |
| `qegpu` | Quantum ESPRESSO 7.5 GPU prefix / GPU 安装前缀 | 1.85 |
| `venvs` | Matminer virtual environment / 独立虚拟环境 | 0.93 |
| `openfoam` | `/opt/openfoam11` | 0.48 |
| `data` | QE pseudopotentials, SIESTA PSF, DFTB Slater–Koster tables / 赝势与参数表 | 0.15 |
| `idaes` | `/root/.idaes` (ipopt, cbc, bonmin) | 0.21 |
| `agent` | Agent loop, sandbox, tools, rewards, harness CLI, benchmarks, `/opt/sciagent` | 0.02 |
| `venv_grpo` | Evaluation interpreter / 评测解释器 (vllm 0.19.1, torch 2.10.0+cu128) | 14.52 |

### 2.2 Professional scientific software (32) / 专业科学软件（32 个）

31 codes are bundled; `orca` is registered in the sandbox registry but is not redistributed (§9.1). Executable paths and calling conventions are defined in `/root/autodl-tmp/agent/sandbox/registry.py`; `sciflow list-tools` lists them inside the container.

31 个软件随镜像提供；`orca` 已在沙箱注册表中登记，但不随镜像分发（见 §9.1）。可执行路径与调用约定定义于 `/root/autodl-tmp/agent/sandbox/registry.py`；进入容器后可用 `sciflow list-tools` 查看。

| ID | Software | Version / build | Function / 功能 |
|---|---|---|---|
| `qe` | Quantum ESPRESSO | 7.5, source (NVHPC MPI, GPU) | Plane-wave DFT, DFPT / 平面波密度泛函、DFPT |
| `cp2k` | CP2K | 9.1, apt | DFT / MM / AIMD / DFT、MM 与从头算分子动力学 |
| `abinit` | ABINIT | 10.0.3, conda | Plane-wave DFT, many-body perturbation / 平面波密度泛函与多体微扰 |
| `gpaw` | GPAW | 22.1.0, apt | Plane-wave and real-space DFT / 平面波与实空间密度泛函 |
| `openmx` | OpenMX | 3.8.5, apt | LCAO DFT for nanoscale systems / 纳米体系 LCAO 密度泛函 |
| `nwchem` | NWChem | 7.0.2, apt | Quantum chemistry, multiscale / 量子化学与多尺度模拟 |
| `psi4` | Psi4 | conda (`psi4new`) | Quantum chemistry / 量子化学 |
| `openmolcas` | OpenMolcas | 21.10, apt | Multiconfigurational quantum chemistry / 多组态与多参考量子化学 |
| `siesta` | SIESTA | conda (`phyapps`) | LCAO DFT for large systems / 大体系 LCAO 密度泛函 |
| `elk` | Elk | source, serial | All-electron FP-LAPW DFT / 全电子 FP-LAPW 密度泛函 |
| `dftbplus` | DFTB+ | conda (`phyapps`) | Density-functional tight-binding / 密度泛函紧束缚 |
| `lammps` | LAMMPS | source, GPU | Large-scale molecular dynamics / 大规模分子动力学 |
| `gromacs` | GROMACS | 2021.4, source, GPU | Molecular dynamics / 分子动力学 |
| `plumed` | PLUMED | conda (`phyapps`) | Enhanced sampling, free energy / 增强采样与自由能 |
| `ambertools` | AmberTools | conda (`phyapps`) | Molecular mechanics, AMBER toolchain / 分子力学与 AMBER 工具链 |
| `packmol` | Packmol | 20.010, apt | System packing and initialisation / 体系填充与初始化 |
| `raspa2` | RASPA2 | source | Adsorption and molecular simulation / 吸附与分子模拟 |
| `gomc` | GOMC | source | GPU Monte Carlo / GPU 蒙特卡洛 |
| `cassandra` | Cassandra | source | Monte Carlo molecular simulation / 蒙特卡洛分子模拟 |
| `xtb` | xtb | prebuilt | Semi-empirical GFN-xTB / 半经验 GFN-xTB |
| `crest` | CREST | prebuilt | Conformer and ensemble search / 构象与构象系综搜索 |
| `yambo` | Yambo | source | Many-body perturbation, GW / BSE / 多体微扰 GW、BSE |
| `octopus` | Octopus | 13.0, source | Real-space TDDFT / 实空间含时密度泛函 |
| `openfoam` | OpenFOAM | 11, OpenFOAM repository | Computational fluid dynamics / 计算流体力学 |
| `openlb` | OpenLB | source | Lattice Boltzmann method / 格子玻尔兹曼方法 |
| `openmkm` | OpenMKM | 0.6.1, source | Microkinetic modelling / 微观反应动力学建模 |
| `openmodelica` | OpenModelica | conda (`omedit`) | Equation-based modelling and simulation / 面向方程建模与仿真 |
| `matminer` | Matminer | venv | Materials data mining and featurisation / 材料数据挖掘与特征化 |
| `rlang` | R | 4.1.2, apt | Statistical computing / 统计计算 |
| `shell` | Bash | system | Command-line scripting environment / 命令行脚本环境 |
| `wannier90` | Wannier90 | 3.1.0, apt | Maximally localised Wannier functions / 最大局域化 Wannier 函数 |
| `orca` | ORCA | user-supplied, not redistributed / 用户自备，不再分发 | Quantum chemistry, DFT / MP2 / CC / 量子化学 |

### 2.3 Python scientific libraries (26) / Python 科学库（26 个）

Versions are those recorded in `env/pip-freeze-base.txt`. All libraries import in the conda base environment except `gpu4pyscf`, which requires an injected CUDA driver (§7).

版本取自 `env/pip-freeze-base.txt`。除 `gpu4pyscf` 需注入 CUDA 驱动外（见 §7），所有库均可在 conda 基础环境导入。

| ID | Distribution / 包名 | Version | Function / 功能 |
|---|---|---|---|
| `alchemlyb` | alchemlyb | 2.5.0 | Free-energy estimation (BAR / MBAR / TI) / 自由能估计 |
| `ase` | ase | 3.29.0 | Atomic Simulation Environment / 原子模拟环境 |
| `cantera` | cantera | 3.2.0 | Chemical kinetics and reactors / 化学动力学与反应器 |
| `cclib` | cclib | 1.8.1 | Quantum-chemistry output parsing / 量子化学输出解析 |
| `coolprop` | CoolProp | 8.0.0 | Thermophysical properties / 流体热力学物性 |
| `geometric` | geometric | 1.1.1 | Geometry optimisation / 几何优化 |
| `gpu4pyscf` | gpu4pyscf | 1.8.1 (CUDA 12) | GPU quantum chemistry / GPU 量子化学 |
| `i-pi` | i-PI | 2.4.1 | Path-integral molecular dynamics / 路径积分分子动力学 |
| `idaes` | idaes-pse | 2.13.0 | Process systems engineering / 过程系统工程 |
| `mdanalysis` | MDAnalysis | 2.10.0 | MD trajectory analysis / 分子动力学轨迹分析 |
| `mdtraj` | mdtraj | 1.11.2 | MD trajectory analysis / 分子动力学轨迹分析 |
| `mordred` | mordredcommunity | 2.0.7 | Molecular descriptors / 分子描述符 |
| `openbabel` | openbabel-wheel | 3.1.1.23 | Cheminformatics, format conversion / 化学信息学与格式转换 |
| `openmm` | OpenMM | 8.6.1 | Molecular dynamics (GPU) / 分子动力学（GPU） |
| `parmed` | ParmEd | 4.3.1 | Topology and coordinate handling / 拓扑与坐标处理 |
| `phonopy` | phonopy | 4.8.3 | Phonons and thermal properties / 声子与热学性质 |
| `pybamm` | PyBaMM | 26.10.0.0 | Battery models and electrochemistry / 电池模型与电化学 |
| `pycalphad` | pycalphad | 0.11.2 | CALPHAD phase diagrams / CALPHAD 相图与热力学 |
| `pymatgen` | pymatgen | 2026.9.24 | Materials structure analysis / 材料结构分析 |
| `pyomo` | pyomo | 6.10.1 | Optimisation modelling / 优化建模 |
| `pyscf` | pyscf | 2.14.0 | Quantum chemistry / 量子化学 |
| `qcengine` | qcengine | 0.51.0 | Quantum-chemistry driver layer / 统一量子化学驱动层 |
| `rdkit` | rdkit | 2026.3.6 | Cheminformatics / 化学信息学 |
| `seekpath` | seekpath | 2.2.2 | Brillouin-zone k-paths / 布里渊区 k 路径 |
| `sella` | sella | 2.6.0 | Transition-state search / 过渡态搜索 |
| `spglib` | spglib | 2.7.0 | Symmetry and space groups / 对称性与空间群 |

### 2.4 Components not included / 未包含内容

| Component / 组件 | Reason / 原因 | Provision / 获取方式 |
|---|---|---|
| ORCA | Licence prohibits redistribution / 许可禁止再分发 | Mount a user installation at `/root/autodl-tmp/apps/orca`; the registry detects it automatically / 自行挂载至该路径，注册表自动识别 |
| Model weights, 52 GB / 模型权重 | Distributed separately from the tool environment / 与工具环境分开分发 | `bash /opt/sciagent/fetch_model.sh` (ModelScope or HuggingFace / ModelScope 或 HuggingFace) |

## 3. Acquisition / 获取镜像

The image is distributed as a tar archive, split into parts on both platforms. The assembled archive is identical on both: 24 layers, 32.8 GB, SHA-256 `87aa8b5c69a8443f8b21ee6896645728b991d08a85e3822f2a02cece59ef2c3c`. Per-part hashes are listed in `SHA256SUMS_parts.txt`; because the split sizes differ between platforms, the per-part hashes also differ. Verify the reassembled archive against `SHA256SUMS.txt`, which is platform-independent.

镜像以 tar 归档包形式分发，两个平台均按卷拆分。两平台的完整归档包相同：24 层、32.8 GB，SHA-256 为 `87aa8b5c69a8443f8b21ee6896645728b991d08a85e3822f2a02cece59ef2c3c`。逐卷校验值见 `SHA256SUMS_parts.txt`；由于两平台的分卷大小不同，逐卷校验值也不同。拼接完成后，请以与平台无关的 `SHA256SUMS.txt` 校验完整归档包。

### 3.1 ModelScope — 8 parts / 8 卷

Repository / 仓库：<https://www.modelscope.cn/models/yuzhang1999/sciagent-27b-sandbox>

Parts `part-00` … `part-06` are 4 GiB (4,294,967,296 bytes) each; `part-07` is 2.52 GiB (2,709,782,528 bytes). `reassemble.sh` runs the concatenation, checksum and `docker load` steps shown below.

`part-00` 至 `part-06` 每卷 4 GiB（4,294,967,296 字节），`part-07` 为 2.52 GiB（2,709,782,528 字节）。`reassemble.sh` 执行下列拼接、校验与 `docker load` 三步。

```bash
modelscope download --model yuzhang1999/sciagent-27b-sandbox --local_dir sciagent-27b
cd sciagent-27b
sha256sum -c SHA256SUMS_parts.txt                       # per-part check / 逐卷校验
cat sciagent-27b_1.0.tar.part-* > sciagent-27b_1.0.tar
sha256sum -c SHA256SUMS.txt                             # 87aa8b5c…
docker load -i sciagent-27b_1.0.tar
```

### 3.2 GitHub — 17 parts / 17 卷

Repository / 仓库：<https://github.com/YuZhang1999/sciagent-27b-sandbox>；Release `v1.0`：<https://github.com/YuZhang1999/sciagent-27b-sandbox/releases/tag/v1.0>

Parts `part-00` … `part-15` are 1.855 GiB (1,992,294,400 bytes) each and `part-16` is 0.836 GiB (897,843,200 bytes), below the 2 GiB limit per release asset. `SHA256SUMS_parts.txt` is attached to the same release. Reassembly is the same `cat` command as in §3.1.

`part-00` 至 `part-15` 每卷 1.855 GiB（1,992,294,400 字节），`part-16` 为 0.836 GiB（897,843,200 字节），均低于 GitHub 单个 Release 附件 2 GiB 的上限。`SHA256SUMS_parts.txt` 随同一 Release 提供。拼接方式与 §3.1 的 `cat` 命令相同。

```bash
# after downloading the 17 parts and SHA256SUMS_parts.txt from the release page
sha256sum -c SHA256SUMS_parts.txt
cat sciagent-27b_1.0.tar.part-* > sciagent-27b_1.0.tar
sha256sum -c SHA256SUMS.txt
docker load -i sciagent-27b_1.0.tar
```

## 4. Deployment / 部署

**EN** — The container starts an interactive shell with the environment activated (`/opt/sciagent/entrypoint.sh` sources `activate.sh`). GPU codes require `--gpus all` and a driver ≥ 520; CPU codes run without a GPU. Mount a host directory at `/models` to hold model weights.

**中文** — 容器默认启动已激活环境的交互式 shell（`/opt/sciagent/entrypoint.sh` 会加载 `activate.sh`）。GPU 软件需 `--gpus all` 且驱动 ≥ 520；CPU 软件无需 GPU。可将宿主机存放模型权重的目录挂载到 `/models`。

```bash
docker load -i sciagent-27b_1.0.tar
docker run --gpus all -it --rm --shm-size 32g -v $PWD/models:/models sciagent-27b:1.0
```

| Command inside the container / 容器内命令 | Function / 功能 |
|---|---|
| `bash /opt/sciagent/verify.sh` | 26-library import check, code presence and smoke calls / 26 库导入检查、软件存在性与调用冒烟 |
| `bash /opt/sciagent/fetch_model.sh` | Download the companion 27B model to `/models` (`FORM=lossless` for base + adapter) / 下载配套 27B 模型（`FORM=lossless` 为基座 + adapter） |
| `sciflow doctor` | Environment self-check / 环境自检 |
| `sciflow list-tools` | List the 32 codes and their calling conventions / 列出 32 个软件及调用约定 |
| `sciflow run "<task>" --rounds 4` | Multi-turn agent loop: code → sandbox execution → observation → correction / 多轮循环：写代码 → 沙箱执行 → 观察 → 修正 |
| `sciflow eval --bench 800` | Run the 828-task benchmark (task files are inside the image) / 运行 828 题基准（题库在镜像内） |
| `MODEL_ROOT=/models bash /opt/sciagent/serve_model.sh` | OpenAI-compatible vLLM server on port 8000 / 在 8000 端口启动 vLLM 服务 |
| `bash /opt/sciagent/serve_tools.sh` | HTTP tool backend on port 8321 (§5.1) / 在 8321 端口启动 HTTP 工具后端（见 §5.1） |
| `python /opt/sciagent/generic_agent.py --task "…"` | Agent loop for any OpenAI-compatible model (§5.2) / 任意 OpenAI 兼容模型的智能体循环（见 §5.2） |

**EN** — The companion 27B model is distributed in lossless form: bf16 base weights plus a LoRA adapter (r = 32, s = 0.6). It is loaded with `--lora` at runtime; merging the adapter into bf16 weights rounds a large fraction (56–83%) of the fusion component to zero, as documented in the model card.

**中文** — 配套 27B 模型以无损形态发布：bf16 基座权重加 LoRA adapter（r = 32，s = 0.6）。运行时以 `--lora` 加载；将其合并进 bf16 权重会使融合分量的 56%–83% 被舍入为零，详见模型卡片。

## 5. Interfaces / 接口

### 5.1 HTTP tool server / HTTP 工具服务

Start with `bash /opt/sciagent/serve_tools.sh`; optional Bearer authentication via `SCIFLOW_TOOL_API_KEY`. / 通过 `bash /opt/sciagent/serve_tools.sh` 启动；可用 `SCIFLOW_TOOL_API_KEY` 启用 Bearer 鉴权。

| Method and path / 方法与路径 | Function / 功能 |
|---|---|
| `GET /health` | Installed software and libraries (`software: 32`, `python_libs: 26`) / 可用软件与库清单 |
| `GET /tools` | 58 tool schemas in OpenAI function-calling format / 58 个工具 schema |
| `POST /call` | `{"name": "run_xtb", "arguments": {...}}` |
| `POST /run_python` | `{"code": "...", "timeout": 600}` |
| `POST /run_sw` | `{"software": "xtb", "input_text": "..."}` |

### 5.2 Agent loop for arbitrary models / 任意模型的智能体循环

| Variable / 环境变量 | Meaning / 含义 |
|---|---|
| `SCIFLOW_LLM_BASE_URL` | OpenAI-compatible endpoint / OpenAI 兼容接口地址 |
| `SCIFLOW_LLM_API_KEY` | API key / 接口密钥 |
| `SCIFLOW_LLM_MODEL` | Model name / 模型名 |
| `SCIFLOW_TOOL_URL` | Remote tool server; overrides local dispatch / 远程工具服务地址，可覆盖本地分派 |
| `SCIFLOW_THINK` | `true` enables thinking mode; default `false` / 设为 `true` 开启思考模式，默认关闭 |

`--mode tools` (default) uses function calling; `--mode code` has the model emit Python that is executed in the sandbox, with the real output returned as the observation. Configuration examples for OpenAI, DeepSeek, DashScope, and local vLLM/Ollama are in the file header of `generic_agent.py`.

`--mode tools`（默认）使用函数调用；`--mode code` 由模型输出 Python 代码、在沙箱中执行并将真实输出作为观察回传。OpenAI、DeepSeek、DashScope 及本地 vLLM/Ollama 的配置示例见 `generic_agent.py` 文件头。

### 5.3 Python API

```python
import sys; sys.path.insert(0, "/root/autodl-tmp/agent")
from tools.sim_tools import TOOLS, dispatch
from sandbox.runner import run_python

r = dispatch("run_xtb", {"input_text": open("water.xyz").read()})
print(r["ok"], r.get("key_lines"))
```

## 6. Directory layout in the image / 镜像内目录结构

| Path / 路径 | Contents / 内容 |
|---|---|
| `/root/autodl-tmp/agent/` | Agent loop, sandbox, tools, rewards, evaluation scripts, 800/500-task benchmarks / 智能体循环、沙箱、工具、奖励、评测脚本与 800/500 题基准 |
| `/root/autodl-tmp/apps/`, `/root/autodl-tmp/conda/envs/`, `/root/autodl-tmp/build/qe-7.5-build-gpu/` | Software installation prefixes / 各软件安装前缀 |
| `/root/miniconda3/` | Python 3.12 and the scientific stack / Python 3.12 与科学计算栈 |
| `/root/autodl-tmp/venv_grpo/` | Evaluation interpreter (vllm 0.19.1, torch 2.10.0+cu128) / 评测解释器 |
| `/root/.idaes/` | ipopt / cbc / bonmin solvers / 求解器 |
| `/opt/sciagent/` | Entry scripts and documentation (`activate.sh`, `verify.sh`, `serve_model.sh`, `tool_server.py`, `generic_agent.py`, …) / 入口脚本与文档 |
| `/usr/local/bin/sciflow` | Command-line entry / 命令行入口 |

## 7. Verification summary / 验证结果摘要

All checks below were executed on the delivered archive or on the image root filesystem; the full report is `BUILD_STATUS.md`, the per-layer record is `validate_final.log`.

下列检查均在交付的归档包或镜像根文件系统上执行；完整报告见 `BUILD_STATUS.md`，逐层校验记录见 `validate_final.log`。

| Check / 检查项 | Result / 结果 |
|---|---|
| Archive structure / 归档结构 | 24 / 24 layers match their recorded diffID; PASS / 24 层全部通过 |
| Python libraries / Python 库 | 25 of 26 import successfully. `gpu4pyscf` raises `cudaErrorInsufficientDriver` when the CUDA driver is not injected into the verification root; with host driver libraries bound, `import gpu4pyscf` succeeds and RHF/STO-3G on H₂ gives −1.11675930739644 Ha, against −1.11675930739643 Ha from CPU PySCF / 26 个库中 25 个导入通过；未注入驱动时 `gpu4pyscf` 报驱动不足，绑定宿主驱动库后 RHF/STO-3G H₂ 能量为 −1.11675930739644 Ha，与 CPU PySCF 的 −1.11675930739643 Ha 一致 |
| Professional codes / 专业软件 | 31 bundled codes present; ORCA absent as declared / 31 个随镜像提供的软件均存在；ORCA 按声明未包含 |
| Tool schemas / 工具 schema | 58 schemas exposed to the agent / 向智能体暴露 58 个 schema |
| Smoke calls / 冒烟调用 | `run_python`: ok; `run_xtb` (GFN2 water): total energy −5.070373608369 Eh; `run_rdkit` (MolWt H₂O): 18.015; `run_ase`: 3 atoms, H₂O; `run_pyscf` (H₂ RHF): SCF converged, −1.11675930739643 Ha |
| HTTP service / HTTP 服务 | `GET /health`: software 32, python_libs 26; `POST /run_python`: 3.12.3; `POST /call run_xtb`: ok, verdict success / 通过 |
| End-to-end run / 端到端 | The 27B model, served by vLLM over the OpenAI interface, emitted `dispatch('run_xtb', …)`; the sandbox executed xTB and returned −5.070373608369 Eh; the model answered `ANSWER: -5.070373608369`. Trajectory: `results/agent_e2e_xtb_in_image.json` / 27B 模型经 OpenAI 接口调用 xTB，沙箱返回真实能量后模型给出 `ANSWER: -5.070373608369`；轨迹见该文件 |
| Benchmark re-scoring / 基准复算 | Re-scoring the stored execution records inside the image with the unified 5% tolerance reproduces the six rows of the main table exactly: 25.60, 31.28, 28.86, 27.05, 29.59, 29.47 %. Script: `rejudge_official.py` / 以统一 5% 容差重判存档执行记录，主表 6 行逐行复现（脚本 `rejudge_official.py`） |

## 8. Build from source / 从源码重建

```bash
cd reproducibility/docker
bash snapshot.sh     # package the validated install prefixes into snapshot/*.tgz (~16 GB) / 打包已验证的安装前缀
bash pack_agent.sh   # collect the runnable agent and the 800/500-task files into agent/ / 收集可运行智能体与题库
bash build.sh        # docker build -t sciagent-27b:1.0 .    (DOCKERHUB_USER=<user> to also push)
```

**EN** — The delivered image was assembled on a host without a Docker daemon (no `CAP_SYS_ADMIN`; `buildah` user namespaces blocked by seccomp). The official base image layers were imported layer by layer and the 12 custom layers were appended and validated. `Dockerfile` uses the same `snapshot/`, `agent/` and entry-point files; a rebuild on a host with Docker yields the same content. Declarative records of the environment are in `env/apt-science-packages.txt`, `env/dpkg-all.txt` and `env/pip-freeze-base.txt`.

**中文** — 本镜像在无 Docker 守护进程的宿主机上组装（无 `CAP_SYS_ADMIN`，`buildah` 所需用户命名空间被 seccomp 拒绝）。官方基础镜像层逐层导入，其后追加 12 个自定义层并完成校验。`Dockerfile` 使用同一份 `snapshot/`、`agent/` 与入口文件；在具备 Docker 的机器上重建可得到相同内容。环境声明记录见 `env/apt-science-packages.txt`、`env/dpkg-all.txt` 与 `env/pip-freeze-base.txt`。

## 9. Known limitations / 已知限制

1. **ORCA is not redistributed / ORCA 不再分发.** Its licence prohibits redistribution. The `orca` entry remains in the registry; mount a user installation at `/root/autodl-tmp/apps/orca`. Nine of the 828 tasks use ORCA; omitting it costs at most 0.12–0.36 percentage points (see `BUILD_STATUS.md` §3.5). / ORCA 许可禁止再分发。注册表保留 `orca` 条目，可自行挂载至 `/root/autodl-tmp/apps/orca`。828 题中 9 题使用 ORCA，缺失影响上限为 0.12–0.36 个百分点。
2. **Model weights are external / 模型权重在镜像之外.** 52 GB, downloaded with `fetch_model.sh`; tool execution and benchmark re-scoring do not require weights. / 权重 52 GB，由 `fetch_model.sh` 下载；仅调用工具或重判基准不需要权重。
3. **GPU requirement / GPU 依赖.** GPU codes require `--gpus all` and a driver ≥ 520. Without a GPU, `gpu4pyscf` and the GPU build of Quantum ESPRESSO are unavailable; CPU paths are unaffected. / GPU 软件需 `--gpus all` 与驱动 ≥ 520；无 GPU 时 `gpu4pyscf` 与 Quantum ESPRESSO 的 GPU 版本不可用，CPU 路径不受影响。
4. **QE-GPU binary target / QE-GPU 二进制目标架构.** The GPU build is an `sm_80` cubin without PTX; on `sm_90` / `sm_100` devices it must be rebuilt from source. This is a property of the original environment. / GPU 版本为 `sm_80` cubin 且不含 PTX；在 `sm_90` / `sm_100` 设备上需从源码重编。此为原环境的既有属性。
5. **Distribution channel / 分发渠道.** The image is delivered as a tar archive (8 parts on ModelScope, 17 parts on GitHub); it has not been pushed to Docker Hub or GHCR. `DOCKERHUB_USER=<user> bash build.sh` tags and pushes the local build. / 镜像以 tar 归档包交付（ModelScope 8 卷，GitHub 17 卷），未推送至 Docker Hub 或 GHCR；`DOCKERHUB_USER=<user> bash build.sh` 可为本地构建打标签并推送。
6. **Context window on one card / 单卡上下文窗口.** On a single 80 GB card the usable window is about 64K tokens; a 1,010,000-token window requires two 80 GB cards. `MAXLEN` in `serve_model.sh` sets the window. / 单张 80 GB 卡的实际可用窗口约 64K token；1,010,000 token 窗口需两张 80 GB 卡。窗口由 `serve_model.sh` 的 `MAXLEN` 设置。

## 10. Hardware and performance reference / 硬件与性能参考

**EN** — Measured with one A800-80G (TP = 1, bf16 weights, fp8 KV cache): 26 tok/s at concurrency 1, 530 tok/s at concurrency 32, 740 tok/s at concurrency 64. Runtime RAM ≥ 32 GB. Disk needed after `docker load`: about 50 GB; a full build needs about 70 GB (16 GB snapshot + image).

**中文** — 单张 A800-80G（TP = 1，bf16 权重，fp8 KV 缓存）实测：并发 1 时约 26 tok/s，并发 32 时约 530 tok/s，并发 64 时约 740 tok/s。运行时内存 ≥ 32 GB。`docker load` 后占用磁盘约 50 GB；完整重建约需 70 GB（16 GB 快照加镜像）。

## 11. Licence and citation / 许可与引用

**EN** — Each bundled code and library remains under its own licence; ORCA is not included. The scripts and documentation in this image are released under Apache-2.0. The companion model follows the licence of `Qwen3.8-27B` (Apache-2.0). Generated input files and code must be executed in a controlled sandbox and reviewed before use in production computations. Citations should reference the accompanying paper (to be added).

**中文** — 镜像内各软件与库遵循各自许可，ORCA 未包含。镜像内的脚本与文档以 Apache-2.0 发布。配套模型遵循 `Qwen3.8-27B` 的许可（Apache-2.0）。模型生成的输入文件与代码须在受控沙箱中执行并经人工复核后方可用于生产性计算。引用请参见配套论文（待补充）。

## Appendix A. Files in this repository / 附录 A：本仓库文件

| File / 文件 | Purpose / 用途 | ModelScope | GitHub |
|---|---|:---:|:---:|
| `README.md` | This document / 本文档 | ✓ | ✓ |
| `BUILD_STATUS.md` | Build and verification report / 构建与验证报告 | ✓ | ✓ |
| `Dockerfile` | Image build definition / 镜像构建定义 | ✓ | ✓ |
| `SHA256SUMS.txt` | SHA-256 of the reassembled tar / 完整归档包校验值 | ✓ | ✓ |
| `SHA256SUMS_parts.txt` | Per-part SHA-256 / 逐卷校验值 | ✓ (8 parts) | ✓ (release, 17 parts) |
| `reassemble.sh` | Reassembly and verification script / 拼接与校验脚本 | ✓ | — |
| `validate_final.log` | Per-layer diffID validation log / 逐层校验日志 | ✓ | — |
| `verify.sh` | Environment verification / 环境验证 | ✓ | ✓ |
| `activate.sh` | Environment activation / 环境激活 | ✓ | ✓ |
| `entrypoint.sh` | Container entry point / 容器入口 | ✓ | ✓ |
| `sciflow` | Command-line entry / 命令行入口 | ✓ | ✓ |
| `fetch_model.sh`, `serve_model.sh` | Model download and serving / 模型下载与服务 | ✓ | ✓ |
| `tool_server.py`, `serve_tools.sh` | HTTP tool backend / HTTP 工具后端 | ✓ | ✓ |
| `generic_agent.py` | Agent loop for any OpenAI-compatible model / 通用智能体循环 | ✓ | ✓ |
| `rejudge_official.py` | Benchmark re-scoring / 基准重判 | ✓ | ✓ |
| `snapshot.sh`, `pack_agent.sh`, `build.sh`, `run.sh` | Snapshot, packing, build, run / 快照、打包、构建、运行 | ✓ | ✓ |

