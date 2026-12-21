#!/usr/bin/env bash
# pack_agent.sh — collect the *runnable* agent (code + benchmark tasks) into
# ./agent/ so that the image can run the agent, not just the scientific codes.
#
#   bash pack_agent.sh
#
# Output (≈5 MB):
#   agent/harness/            sciflow CLI (sciflow, sciflow_cli.py)
#   agent/multiturn_agent.py  multi-turn ReAct solver (the agent loop)
#   agent/sandbox/            runner + registry (32 codes + 26 Python libs)
#   agent/rewards/            prompt templates / reward helpers
#   agent/tools/              run_sw tool wrappers
#   agent/scripts/sciflow/    evaluation entry points (eval_agent_capability.py ...)
#   agent/data/eval/...       800-task and 500-task benchmark definitions
#
# Large artefacts (corpora, trajectories, per-task results) are deliberately
# excluded: the image must stay small and the benchmark *inputs* are all the
# reviewer needs to re-run the evaluation.
set -euo pipefail
SRC=/root/autodl-tmp/agent
DST="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/agent"
mkdir -p "$DST/data/eval/sciflow_test800" "$DST/data/eval/sciflow_test500"

cp -a "$SRC/harness"          "$DST/"
cp -a "$SRC/multiturn_agent.py" "$DST/"
cp -a "$SRC/sandbox"          "$DST/"
cp -a "$SRC/rewards"          "$DST/"
cp -a "$SRC/tools"            "$DST/"
mkdir -p "$DST/scripts"
cp -a "$SRC/scripts/sciflow"  "$DST/scripts/"
cp -a "$SRC/data/eval/sciflow_test800/tasks.jsonl" "$DST/data/eval/sciflow_test800/"
cp -a "$SRC/data/eval/sciflow_test500/tasks.jsonl" "$DST/data/eval/sciflow_test500/"

# remove byte-compiled caches: they pin absolute paths of the build machine
find "$DST" -name '__pycache__' -type d -prune -exec rm -rf {} +
find "$DST" -name '*.pyc' -delete

echo "agent tree ready: $DST"
du -sh "$DST"
