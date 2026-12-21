#!/usr/bin/env bash
# fetch_model.sh — download the 27B model weights into $MODEL_ROOT (default /models).
#
#   bash /opt/sciagent/fetch_model.sh            # merged weights (convenient, 52 GB)
#   FORM=lossless bash /opt/sciagent/fetch_model.sh   # base + LoRA adapter (paper's lossless form)
#
# Sources: ModelScope (fast inside China) and HuggingFace (international mirror).
set -euo pipefail
MODEL_ROOT=${MODEL_ROOT:-/models}
FORM=${FORM:-merged}
mkdir -p "$MODEL_ROOT"
export PATH=/root/miniconda3/bin:$PATH

download_ms() {   # $1 = repo, $2 = destination directory
    echo "[fetch] ModelScope: $1 -> $2"
    modelscope download --model "$1" --local_dir "$2"
}
download_hf() {   # $1 = repo, $2 = destination directory
    echo "[fetch] HuggingFace: $1 -> $2"
    hf download "$1" --local-dir "$2" || huggingface-cli download "$1" --local-dir "$2"
}

if command -v modelscope >/dev/null 2>&1; then DL=download_ms; else DL=download_hf; fi

case "$FORM" in
  merged)
      "$DL" yuzhang1999/Qwen3.8-27B-Photocatalysis-Final \
            "$MODEL_ROOT/Qwen3.8-27B-Photocatalysis-Final"
      ;;
  lossless)
      "$DL" yuzhang1999/Qwen3.8-27B-Photocatalysis-Final-YaRN1M-base \
            "$MODEL_ROOT/Qwen3.8-27B-Photocatalysis-Final-YaRN1M-base"
      ;;
  both)
      "$DL" yuzhang1999/Qwen3.8-27B-Photocatalysis-Final \
            "$MODEL_ROOT/Qwen3.8-27B-Photocatalysis-Final"
      "$DL" yuzhang1999/Qwen3.8-27B-Photocatalysis-Final-YaRN1M-base \
            "$MODEL_ROOT/Qwen3.8-27B-Photocatalysis-Final-YaRN1M-base"
      ;;
  *) echo "FORM must be merged | lossless | both"; exit 2 ;;
esac

echo
echo "Weights ready under $MODEL_ROOT."
echo "  merged  : export SCIFLOW_MODEL=$MODEL_ROOT/Qwen3.8-27B-Photocatalysis-Final"
echo "  lossless: export SCIFLOW_BASE=$MODEL_ROOT/Qwen3.8-27B-Photocatalysis-Final-YaRN1M-base"
echo "            export SCIFLOW_LORA=$MODEL_ROOT/Qwen3.8-27B-Photocatalysis-Final-YaRN1M-base/adapter"
