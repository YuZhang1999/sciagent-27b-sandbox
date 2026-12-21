#!/usr/bin/env bash
# run.sh — start an interactive container with GPU and helpful mounts.
#   MODELS_DIR=/path/to/models bash run.sh
set -euo pipefail
IMAGE="${IMAGE:-sciagent-27b:1.0}"
MODELS_DIR="${MODELS_DIR:-$HOME/models}"

docker run --gpus all -it --rm \
    --shm-size 32g \
    -v "${MODELS_DIR}:/models" \
    -v "$(pwd)/../..:/workspace/paper" \
    "$IMAGE" \
    bash -lc "source /opt/sciagent/activate.sh && bash"
