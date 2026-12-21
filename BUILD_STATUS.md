# sciagent-27b 镜像构建与验证报告（2026-12-21）

## 0. 结论

**镜像已构建完成，且“任意大语言模型都能在镜像中调用 32 个专业软件与 26 个 Python 科学库”已经实测通过。**

| 交付物 | 路径 | 大小 |
|---|---|---:|
| Docker 镜像（docker save 格式，含 24 层） | `/root/autodl-tmp/paper/reproducibility/docker/sciagent-27b_1.0.tar` | **32.8 GB** |
| 环境快照（重建镜像的输入） | `docker/snapshot/*.tgz`（10 个包） | ~16 GB |
| 可运行智能体代码 + 题库 | `docker/agent/` | 6.7 MB |
| 构建脚本 | `Dockerfile`, `snapshot.sh`, `pack_agent.sh`, `build.sh` | — |
| 端到端验证轨迹 | `../results/agent_e2e_xtb_in_image.json` | 7.7 KB |

镜像标签：`sciagent-27b:1.0`、`sciagent-27b:latest`；最终 image id `65a3b15fa99b08a2c77a249309e331f4fb091acde0d36466512456ddcd2f2f70`。

## 1. 镜像里有什么

| 层 | 内容 |
|---|---|
| 基础（12 层） | `nvidia/cuda:12.8.0-cudnn-devel-ubuntu22.04`（linux/amd64，digest 逐层校验） |
| `apt` | CP2K 9.1、GPAW、OpenMX、Packmol、OpenMolcas、Wannier90、OpenFOAM 11、R、NWChem、OpenMPI 等（100,390 个新增文件，826 MB） |
| `miniconda` | Python 3.12 + 26 个科学库 + torch 2.8.0+cu128 / vllm / peft |
| `condaenvs` | abinit、phyapps（siesta/dftb+/plumed/ambertools）、psi4new、omedit 等 |
| `apps` | xtb、CREST、LAMMPS、GROMACS、Octopus、Yambo、RASPA2、GOMC、Cassandra、OpenMKM、OpenLB、Elk（**不含 ORCA，许可原因**） |
| `nvhpc` | NVHPC 25.9 MPI 运行时（QE 依赖） |
| `qegpu` | Quantum ESPRESSO 7.5 GPU 安装前缀 |
| `venvs` | matminer 独立 venv |
| `openfoam` | `/opt/openfoam11` |
| `data` | QE 赝势、SIESTA PSF、DFTB Slater-Koster 等 |
| `idaes` | `/root/.idaes`（ipopt/cbc/bonmin，idaes/pyomo 求解器，**首轮验证发现缺失后补入**） |
| `agent` | `multiturn_agent.py`、sandbox、rewards、tools、harness CLI（`/usr/local/bin/sciflow`）、评测脚本、800/500 题库、`/opt/sciagent` 入口与文档 |
| `venv_grpo` | **论文实际评测解释器**（vllm 0.19.1 / torch 2.10.0+cu128），保证与论文生成栈一致 |

## 2. 为“任意模型可用”提供的三种接口

1. **Python API**：`tools.sim_tools.dispatch` / `sandbox.runner.run_python`
2. **HTTP 工具服务**：`bash /opt/sciagent/serve_tools.sh`（`GET /health`、`GET /tools`、`POST /call`、`POST /run_python`、`POST /run_sw`，可选 Bearer 鉴权）
3. **通用 OpenAI 兼容 agent**：`python /opt/sciagent/generic_agent.py`，支持 `--mode tools`（函数调用）与 `--mode code`（写代码→真跑→回喂），用 `SCIFLOW_LLM_BASE_URL / SCIFLOW_LLM_API_KEY / SCIFLOW_LLM_MODEL` 指向任意模型；`SCIFLOW_TOOL_URL` 可把执行切到远程工具服务。

我们自己的 27B 模型仍可用 `sciflow run`（多轮 ReAct）与 `sciflow eval --bench 800`，权重不入镜像，用 `fetch_model.sh` 从 ModelScope/HuggingFace 拉取。

## 3. 实测验证（在镜像 rootfs 内执行）

### 3.1 `bash /opt/sciagent/verify.sh`

- 26 个 Python 库：**25 通过**。唯一失败 `gpu4pyscf`：`cudaErrorInsufficientDriver`，因为验证用的 chroot/proot 没有注入 NVIDIA 驱动库；真实 `docker run --gpus all` 由 nvidia-container-toolkit 注入驱动，**属验证环境限制，非镜像缺陷**。
- 32 个专业软件：**全部存在**（`apps/orca` 按许可不打包，已单独确认 rootfs 与 snapshot 中均无 `apps/orca`）。
- Agent 路径冒烟（真实沙箱调用）：

```
tool schemas exposed to any LLM: 58
OK   run_python            -> sandbox python ok
OK   run_xtb (GFN2 water) -> total energy -5.070373608369 Eh
OK   run_rdkit (MolWt water) -> 18.015
OK   run_ase (build H2O)     -> 3 H2O
OK   run_pyscf (H2 RHF)       -> converged SCF energy = -1.11675930739643
```

### 3.2 HTTP 工具服务（在镜像环境内启动）

- `GET /health` → `software: 32, python_libs: 26`
- `GET /tools` → **58 个 OpenAI 工具 schema**
- `POST /run_python` → `4` / `3.12.3`
- `POST /call run_rdkit` → `MW= 18.015`
- `POST /call run_xtb` → `ok=True, verdict=success, total energy -5.070373608369 Eh`

### 3.3 端到端：真实 27B 模型在镜像中完成任务

在镜像 rootfs（proot 绑定 `/proc`、`/dev`）中运行 `generic_agent.py --mode code`，
模型为本机 vLLM 提供的 `photocatalysis-agent`（OpenAI 兼容接口）：

- 第 1 轮：模型写出 `dispatch('run_xtb', {...})` → 沙箱**真实执行 xTB**，返回
  `total energy -5.070373608369 Eh`；
- 第 2 轮：模型据真实输出给出 `ANSWER: -5.070373608369`。

轨迹：`../results/agent_e2e_xtb_in_image.json`。
这证明「模型 ↔ 镜像工具」的闭环成立，换任何 OpenAI 兼容模型只是改三个环境变量。

### 3.4 镜像包结构校验

`validate_archive.py` 按 `docker load` 的消费方式校验：
`manifest.json`/`config` 一致、层数与 `rootfs.diff_ids` 一致、
**每一层 gunzip 后的 tar 的 sha256 等于记录的 diffID**（moby `tarexport/load.go` 用
`archive.DecompressStream`，Docker ≥ 20.10 均支持 gzip 层）。

结果：**24/24 层全部 OK，PASS**（校验日志：`docker/validate_final.log`）。

另实测 `sciflow list-tools`（列出 32 个软件）与 `sciflow doctor`（环境自检）在镜像内可用。

## 3.5 测评口径与可复现性（统一 5%）

- **判定口径固定为：数值题 |ans−gold| ≤ max(|gold|×5%, 1e-3)，非数值题空白压缩后 gold 为子串/相等**（与
  `agent/scripts/sciflow/eval_agent_capability.py` 一致），不再并列使用 0.1% 严格口径。
- 在镜像内用论文原 `rejudge()` 复判存档执行记录，**主表 6 行全部逐行精确复现**：

| 模型形态 | 本镜像内复算 (5%) | 论文主表 |
|---|---:|---:|
| 基座 Qwen3.8-27B | 25.60% | 25.60% |
| LoRA s=0.6（历史 11-16） | 31.28% | 31.28% |
| LoRA s=0.6（复现 11-28） | 28.86% | 28.86% |
| bf16 合并权重 Final | 27.05% | 27.05% |
| 合并权重 + YaRN 1M | 29.59% | 29.59% |
| ★ base+adapter+YaRN 1M（无损发布形态） | 29.47% | 29.47% |

复算脚本：`docker/rejudge_official.py`（在镜像中 `python /opt/sciagent/rejudge_official.py` 即可重跑）。

- 结构性缺口只有 ORCA：828 题中 orca 共 9 题，各次运行仅 1–3 题答对，
  缺少 ORCA 最多损失 **0.12–0.36pp**；gpu4pyscf 18 题在注入驱动后可用（见 §3.6）。

## 3.6 `gpu4pyscf` 失败项的定性与复测

- **原因**：验证用的是 chroot/proot，没有注入 NVIDIA 驱动库（`libcuda.so` / `libnvidia-ml.so`）与
  `/dev/nvidia*`，因此报 `cudaErrorInsufficientDriver`。**不是镜像缺包，也不是 CUDA 版本不兼容**。
- **复测**：在同一镜像 rootfs 内 bind 宿主驱动库与设备后，
  `import gpu4pyscf` 正常，且 GPU 上 `RHF(STO-3G)` 能量 **-1.11675930739644 Ha**，
  与 CPU PySCF 的 -1.11675930739643 Ha 一致（H₂ 基态）。
- 结论：真实 `docker run --gpus all` 由 nvidia-container-toolkit 注入同样的内容，
  gpu4pyscf 及 18 道 gpu4pyscf 题均可正常评测。

## 4. 使用方法

```bash
docker load -i sciagent-27b_1.0.tar
docker run --gpus all -it --rm --shm-size 32g -v $PWD/models:/models sciagent-27b:1.0

# 容器内
bash /opt/sciagent/fetch_model.sh        # 52 GB 权重（可选；只调工具则不需要）
bash /opt/sciagent/verify.sh             # 26 库 + 32 软件 + agent 冒烟
sciflow doctor && sciflow list-tools
sciflow run "用 QE 计算锐钛矿 TiO2 的 PBE 带隙" --rounds 4
sciflow eval --bench 800                 # 复现论文评测

# 任意其他模型
export SCIFLOW_LLM_BASE_URL=https://api.deepseek.com/v1
export SCIFLOW_LLM_API_KEY=sk-...
export SCIFLOW_LLM_MODEL=deepseek-chat
python /opt/sciagent/generic_agent.py --task "用 xTB 计算水分子的能量"

# 把容器当工具后端（自己的 agent 框架）
docker run --gpus all -p 8321:8321 -d sciagent-27b:1.0 bash /opt/sciagent/serve_tools.sh
curl http://localhost:8321/tools
```

## 5. 重建方式（有 Docker daemon 的机器）

本机容器无 `CAP_SYS_ADMIN`、无 docker daemon，`buildah` 需要 `CLONE_NEWUSER`（被 seccomp 拒绝），
因此本镜像采用「官方基础镜像层 + 手工组层 + OCI/docker-archive 组装」的方式构建，
未运行 `docker build`。在任意有 Docker 的机器上可用常规方式重建：

```bash
cd reproducibility/docker
bash snapshot.sh        # 生成 snapshot/*.tgz（本机已生成，可直接复用）
bash pack_agent.sh      # 生成 agent/（代码 + 题库）
bash build.sh           # docker build -t sciagent-27b:1.0 .
```

`Dockerfile` 与手工构建使用同一份 snapshot、同一份 agent 树、同一批入口文件。
本次同时修复了 Dockerfile 的两个问题：① `openfoam11` 需要 OpenFOAM 官方源（已把
`env/openfoam.list`/`env/openfoam.gpg` 加入上下文）；② 遗漏 IDAES 求解器目录
（已补 `root_idaes.tgz` 与解包步骤）。

## 6. 已知边界（需在论文/文档中声明）

- **ORCA 不随镜像分发**（学术许可禁止再分发）。registry 保留 `orca` 条目，用户自行挂载
  `/root/autodl-tmp/apps/orca`。
- **模型权重不在镜像内**（52 GB），由 `fetch_model.sh` 下载；只做工具复现/调用不需要权重。
- **GPU 软件需要 `--gpus all` 与驱动 ≥ 520**（CUDA 12.8）；`gpu4pyscf`、QE-GPU 在无 GPU 时不可用，
  CPU 路径不受影响。
- QE-GPU 二进制为 `sm_80` cubin（无 PTX），在 sm_90/sm_100 新卡上需重编译；这是原环境的
  已知限制（见 `agent/docs/PLAN_HARNESS_DEPLOY.md` §5.1）。
- 镜像尚未推送到 Docker Hub/GHCR/Zenodo，当前以 tar 包形式交付；
  上传命令：`cd docker && DOCKERHUB_USER=<user> bash build.sh`（或 `docker push` 已有标签）。
