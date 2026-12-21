#!/usr/bin/env bash
# build.sh — build (and optionally push) the image.
#   bash build.sh                       # build locally as sciagent-27b:1.0
#   DOCKERHUB_USER=alice bash build.sh  # build + tag + push to Docker Hub
set -euo pipefail
IMAGE="${IMAGE:-sciagent-27b:1.0}"
USER="${DOCKERHUB_USER:-}"

if [ ! -d snapshot ] || [ -z "$(ls -A snapshot 2>/dev/null)" ]; then
    echo "ERROR: snapshot/ is empty. Run 'bash snapshot.sh' on the original machine first,"
    echo "       then copy ./snapshot/ here."
    exit 1
fi

if [ ! -f agent/harness/sciflow_cli.py ]; then
    echo ">>> packing the runnable agent (code + benchmark tasks)"
    bash pack_agent.sh
fi

echo ">>> docker build -t $IMAGE ."
docker build -t "$IMAGE" .

if [ -n "$USER" ]; then
    docker tag "$IMAGE" "$USER/sciagent-27b:1.0"
    docker tag "$IMAGE" "$USER/sciagent-27b:latest"
    echo ">>> docker push $USER/sciagent-27b:1.0"
    docker push "$USER/sciagent-27b:1.0"
    docker push "$USER/sciagent-27b:latest"
fi
echo ">>> done: $IMAGE"
