#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""SciAgent tool server — expose the 32 scientific codes and 26 Python libraries
as a **model-agnostic** HTTP tool backend.

Any LLM application (OpenAI, DeepSeek, Qwen, Claude, a local vLLM/Ollama model,
LangChain/LlamaIndex, or the 27B agent shipped in this image) can call these
endpoints to run real scientific software inside this container.

Run inside the container:
    python /opt/sciagent/tool_server.py            # listens on 0.0.0.0:8321
    SCIFLOW_TOOL_API_KEY=secret python /opt/sciagent/tool_server.py

Endpoints:
    GET  /health                       -> {"status":"ok","software":32,"python_libs":26}
    GET  /tools                        -> OpenAI function-calling tool schemas
    POST /call        {"name": "run_xtb", "arguments": {...}}
    POST /run_python  {"code": "print(1+1)", "timeout": 60}
    POST /run_sw      {"software": "xtb", "input_text": "...", "extra_files": {...}}

Authentication: if SCIFLOW_TOOL_API_KEY is set, every request must carry
`Authorization: Bearer <key>`.

Dump the schemas without starting a server:
    python /opt/sciagent/tool_server.py --dump-schemas > tools.json
"""
from __future__ import annotations

import argparse
import json
import os
import sys

AGENT = os.environ.get("SCIFLOW_AGENT_ROOT", "/root/autodl-tmp/agent")
if AGENT not in sys.path:
    sys.path.insert(0, AGENT)

from fastapi import FastAPI, Request          # noqa: E402
from fastapi.responses import JSONResponse     # noqa: E402

from tools.sim_tools import TOOLS, dispatch    # noqa: E402
from sandbox.registry import SOFTWARE, PY_LIBS  # noqa: E402
from sandbox.runner import run_python          # noqa: E402

app = FastAPI(title="SciAgent tool server", version="1.0")
API_KEY = os.environ.get("SCIFLOW_TOOL_API_KEY", "")


def _check(req: Request):
    if not API_KEY:
        return None
    auth = req.headers.get("authorization", "")
    if auth != f"Bearer {API_KEY}":
        return JSONResponse({"error": "unauthorized"}, status_code=401)
    return None


def _truncate(obj, limit=20000):
    text = json.dumps(obj, ensure_ascii=False, default=str)
    if len(text) <= limit:
        return obj
    return {"truncated": True, "text": text[:limit] + " …[truncated]"}


@app.get("/health")
def health(req: Request):
    denied = _check(req)
    if denied:
        return denied
    return {"status": "ok", "software": len(SOFTWARE), "python_libs": len(PY_LIBS),
            "software_names": sorted(SOFTWARE), "python_lib_names": sorted(PY_LIBS)}


@app.get("/tools")
def tools(req: Request):
    denied = _check(req)
    if denied:
        return denied
    return {"count": len(TOOLS), "tools": TOOLS}


@app.post("/call")
async def call(req: Request):
    denied = _check(req)
    if denied:
        return denied
    body = await req.json()
    name = body.get("name") or body.get("tool") or ""
    args = body.get("arguments") or body.get("args") or {}
    if isinstance(args, str):
        args = json.loads(args or "{}")
    result = dispatch(name, args)
    return _truncate(result)


@app.post("/run_python")
async def run_python_ep(req: Request):
    denied = _check(req)
    if denied:
        return denied
    body = await req.json()
    r = run_python(str(body.get("code", "")),
                   timeout=int(body.get("timeout", 600)))
    out = {"ok": bool(getattr(r, "ok", False)),
           "returncode": getattr(r, "returncode", None),
           "timed_out": getattr(r, "timed_out", None),
           "duration": getattr(r, "duration", None),
           "stdout": getattr(r, "stdout", ""),
           "stderr": getattr(r, "stderr", "")}
    return _truncate(out)


@app.post("/run_sw")
async def run_sw_ep(req: Request):
    denied = _check(req)
    if denied:
        return denied
    body = await req.json()
    sw = body.get("software") or body.get("name") or ""
    args = {"input_text": body.get("input_text", ""),
            "extra_files": body.get("extra_files") or {},
            "timeout": body.get("timeout"),
            "module": body.get("module")}
    return _truncate(dispatch(f"run_{sw}", args))


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--host", default=os.environ.get("SCIFLOW_TOOL_HOST", "0.0.0.0"))
    ap.add_argument("--port", type=int, default=int(os.environ.get("SCIFLOW_TOOL_PORT", "8321")))
    ap.add_argument("--dump-schemas", action="store_true",
                    help="print the OpenAI tool schemas as JSON and exit")
    a = ap.parse_args()
    if a.dump_schemas:
        print(json.dumps(TOOLS, ensure_ascii=False, indent=2))
        return
    import uvicorn
    print(f"[tool-server] {len(SOFTWARE)} codes + {len(PY_LIBS)} python libs "
          f"on http://{a.host}:{a.port}  (auth={'on' if API_KEY else 'off'})", flush=True)
    uvicorn.run(app, host=a.host, port=a.port, log_level="info")


if __name__ == "__main__":
    main()
