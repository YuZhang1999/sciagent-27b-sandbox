# sciagent-27b：带 32 个计算软件的科学计算环境

这是一个可以直接 `docker load` 的容器镜像，里面装好了量子化学、材料模拟、分子动力学和化工过程计算常用的 32 个专业软件，以及 26 个 Python 科学库。平时装这些软件要处理的编译、MPI、赝势路径这类麻烦事都做完了，容器里可以直接调用。

镜像里也放了调用这些软件的执行框架：沙箱、工具分派、多轮修正和多轮 agent。科研人员可以自己用自然语言驱动，也可以把自己常用的模型（本地部署的、API 的、别家的开源模型）接进来，让模型去写计算脚本、跑软件、读输出，结果不对就重跑。

## 里面装了什么

| 方向 | 软件 |
|---|---|
| 电子结构 | Quantum ESPRESSO 7.5（GPU 版）、CP2K 9.1、ABINIT、GPAW、OpenMX、NWChem、Psi4、OpenMolcas、SIESTA、ELK、DFTB+ |
| 分子动力学与采样 | LAMMPS、GROMACS、PLUMED、AmberTools、Packmol、RASPA2、GOMC、Cassandra、OpenMM |
| 半经验 / 构象搜索 | xTB、CREST |
| 激发态与多体 | Yambo、Octopus |
| 化工与流程 | OpenFOAM 11、OpenLB、OpenMKM、OpenModelica、Cantera、CoolProp |
| 其他 | Wannier90、Matminer、R、Bash |
| Python 科学库（26 个） | ase、pymatgen、pyscf、gpu4pyscf、rdkit、spglib、phonopy、mdanalysis、mdtraj、cantera、coolprop、pybamm、pyomo、idaes、alchemlyb、openmm、parmed、qcengine、sella、seekpath、mordred、openbabel、i-pi、pycalphad、geometric、cclib |

每个软件的可执行路径和调用约定都写在 `/root/autodl-tmp/agent/sandbox/registry.py` 里，进容器后 `sciflow list-tools` 可以直接看当前可用的工具清单和说明。

ORCA 的许可证不允许再分发，所以没有放进镜像。需要的话，把自己的 ORCA 放到 `/root/autodl-tmp/apps/orca`，registry 会自动识别。

## 拿到镜像

ModelScope 仓库：<https://www.modelscope.cn/models/yuzhang1999/sciagent-27b-sandbox>

镜像包分成了 8 卷（每卷 4GB 左右），下载后按顺序拼回去：

```bash
modelscope download --model yuzhang1999/sciagent-27b-sandbox --local_dir .
cat sciagent-27b_1.0.tar.part-* > sciagent-27b_1.0.tar
sha256sum -c SHA256SUMS.txt

docker load -i sciagent-27b_1.0.tar
```

镜像 24 层、约 32.8GB，基于 `nvidia/cuda:12.8.0-cudnn-devel-ubuntu22.04`，Python 3.12。

启动（把放模型权重的目录挂到容器里的 `/models`）：

```bash
docker run --gpus all -it --rm --shm-size 32g -v $PWD/models:/models sciagent-27b:1.0
```

GPU 软件需要 `--gpus all` 和 NVIDIA 驱动 ≥ 520；只跑 CPU 软件时不需要。

## 在容器里直接用

`sciflow` 是统一入口。模型权重不在镜像里（52GB），用脚本下到 `/models`：

```bash
bash /opt/sciagent/fetch_model.sh        # 下载配套的 27B 模型（base + adapter）
bash /opt/sciagent/verify.sh             # 检查 26 个库和 32 个软件，跑几个真实调用
sciflow doctor                           # 环境自检
sciflow list-tools                       # 有哪些软件可以调用
sciflow run "用 QE 计算锐钛矿 TiO2 的 PBE 带隙" --rounds 4
sciflow eval --bench 800                 # 跑 800 题基准
```

配套模型发布的是无损形态：bf16 基座 + LoRA adapter（r=32，s=0.6 融合），需要长上下文时再套 YaRN 配置（1,010,000 tokens）。加载时用 `--lora` 叠加，不建议先合并进 bf16 权重——融合增量很小，合并时会被 bf16 的舍入抹掉大半。

## 接自己的大模型

不限定模型。只要是 OpenAI 兼容接口，都可以拿来驱动这套软件：

```bash
export SCIFLOW_LLM_BASE_URL=https://api.deepseek.com/v1
export SCIFLOW_LLM_API_KEY=sk-...
export SCIFLOW_LLM_MODEL=deepseek-chat
python /opt/sciagent/generic_agent.py --task "用 xTB 计算水分子的能量"
```

- 模型支持 function calling 时用默认的 `--mode tools`；不支持时用 `--mode code`：模型输出 Python 代码，沙箱里执行，把真实输出回喂给它继续改。
- 默认关闭 thinking（`enable_thinking=false`），需要的话设 `SCIFLOW_THINK=true`。
- OpenAI、DeepSeek、通义千问（DashScope）、本地 vLLM/Ollama 的配置示例写在 `generic_agent.py` 的文件头。

## 把容器当作工具后端

已经有自己的 agent 框架，或者只想在别的机器上调用这些软件，可以把容器起成一个 HTTP 服务：

```bash
bash /opt/sciagent/serve_tools.sh          # 监听 0.0.0.0:8321
# 可选鉴权：SCIFLOW_TOOL_API_KEY=your-key bash /opt/sciagent/serve_tools.sh
```

| 端点 | 说明 |
|---|---|
| `GET /health` | 当前可用的软件和库 |
| `GET /tools` | 58 个工具的 OpenAI function schema |
| `POST /call` | 调一个工具，如 `{"name":"run_xtb","arguments":{"input_text":"..."}}` |
| `POST /run_python` | 在沙箱里执行一段 Python |
| `POST /run_sw` | 直接运行某个软件 |

也可以在自己的 Python 代码里直接调用：

```python
import sys; sys.path.insert(0, "/root/autodl-tmp/agent")
from tools.sim_tools import TOOLS, dispatch
from sandbox.runner import run_python

r = dispatch("run_xtb", {"input_text": open("water.xyz").read()})
print(r["ok"], r.get("key_lines"))
```

## 镜像里的目录

| 路径 | 内容 |
|---|---|
| `/root/autodl-tmp/agent/` | 多轮 agent、沙箱、工具、评测脚本、800/500 题基准 |
| `/root/autodl-tmp/apps/`、`/root/autodl-tmp/conda/envs/`、`/root/autodl-tmp/build/qe-7.5-build-gpu/` | 各软件安装前缀 |
| `/root/miniconda3/` | Python 3.12 与科学计算栈 |
| `/root/autodl-tmp/venv_grpo/` | 配套模型用的 vLLM 环境（vllm 0.19.1，torch 2.10） |
| `/opt/sciagent/` | 入口脚本与文档：`activate.sh`、`verify.sh`、`serve_model.sh`、`tool_server.py`、`generic_agent.py` 等 |
| `/usr/local/bin/sciflow` | 命令行入口 |

## 硬件与性能参考

单张 A800-80G、TP=1、bf16 权重加 fp8 KV 缓存的实测：并发 1 约 26 tok/s，并发 32 约 530 tok/s，并发 64 约 740 tok/s。

上下文：1M 窗口需要两张 80G 卡；单卡上受显存限制，实际可用 64K 左右（启动脚本里 `MAXLEN` 可调）。

## 许可

镜像里各软件遵循各自的开源许可，ORCA 不包含。镜像内的脚本和文档可按 Apache-2.0 使用。
