#!/usr/bin/env bash
# serve_tools.sh — expose the 32 scientific codes and 26 Python libraries as an
# HTTP tool backend that ANY LLM application can call.
#
#   bash /opt/sciagent/serve_tools.sh                  # http://0.0.0.0:8321
#   SCIFLOW_TOOL_API_KEY=secret bash /opt/sciagent/serve_tools.sh
#
# Client side (any machine, any model framework):
#   curl http://<host>:8321/health
#   curl http://<host>:8321/tools
#   curl -X POST http://<host>:8321/call \
#        -H 'Content-Type: application/json' \
#        -d '{"name":"run_xtb","arguments":{"input_text":"..."}}'
set -euo pipefail
source /opt/sciagent/activate.sh >/dev/null 2>&1 || true
exec /root/miniconda3/bin/python /opt/sciagent/tool_server.py "$@"
