#!/usr/bin/env bash
# serve_model.sh — start an OpenAI-compatible vLLM server for the 27B agent.
#
#   MODEL_DIR=/models/Qwen3.8-27B-Photocatalysis-Final bash /opt/sciagent/serve_model.sh
#   BASE=/models/Qwen3.8-27B-Photocatalysis-Final-YaRN1M-base \
#     LORA=/models/Qwen3.8-27B-Photocatalysis-Final-YaRN1M-base/adapter \
#     bash /opt/sciagent/serve_model.sh
#
# The agent (sciflow) can also load the model in-process; this server is for the
# OpenAI-compatible API used by web27b/app.py and by eval scripts.
set -euo pipefail
MODEL_ROOT=${MODEL_ROOT:-/models}
MODEL_DIR=${MODEL_DIR:-$MODEL_ROOT/Qwen3.8-27B-Photocatalysis-Final}
BASE=${BASE:-$MODEL_ROOT/Qwen3.8-27B}
LORA=${LORA:-$MODEL_ROOT/Qwen3.8-27B-Photocatalysis-Final-YaRN1M-base/adapter}
PORT=${PORT:-8000}
TP=${TP:-1}
MAXLEN=${MAXLEN:-65536}
GMU=${GMU:-0.90}

source /opt/sciagent/activate.sh >/dev/null 2>&1 || true
ARGS=(--model "$MODEL_DIR" --host 0.0.0.0 --port "$PORT"
      --served-model-name photocatalysis-agent teacher27b
      --tensor-parallel-size "$TP" --gpu-memory-utilization "$GMU"
      --max-model-len "$MAXLEN" --trust-remote-code)
if [ -f "$LORA/adapter_config.json" ] && [ -f "$BASE/config.json" ]; then
    echo "[serve] lossless form: base=$BASE lora=$LORA"
    ARGS=(--model "$BASE" --host 0.0.0.0 --port "$PORT"
          --served-model-name photocatalysis-agent teacher27b
          --tensor-parallel-size "$TP" --gpu-memory-utilization "$GMU"
          --max-model-len "$MAXLEN" --trust-remote-code
          --enable-lora --max-lora-rank 32 --lora "$LORA")
else
    echo "[serve] merged form: $MODEL_DIR"
fi
# vllm 0.19.1 (the exact stack the paper's evaluation used) when available
if [ -x /root/autodl-tmp/venv_grpo/bin/python ]; then
    VLLM_PY=/root/autodl-tmp/venv_grpo/bin/python
else
    VLLM_PY=/root/miniconda3/bin/python
fi
exec "$VLLM_PY" -m vllm.entrypoints.openai.api_server "${ARGS[@]}"
