#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Generic, model-agnostic scientific-computing agent.

Use **any** OpenAI-compatible LLM to drive the 32 scientific codes and 26 Python
libraries shipped in this image. Nothing in this file depends on our 27B model.

Examples (inside the container):

    # OpenAI
    export SCIFLOW_LLM_BASE_URL=https://api.openai.com/v1
    export SCIFLOW_LLM_API_KEY=sk-...
    export SCIFLOW_LLM_MODEL=gpt-4o
    python /opt/sciagent/generic_agent.py --task "用 xTB 计算水分子的能量"

    # DeepSeek
    export SCIFLOW_LLM_BASE_URL=https://api.deepseek.com/v1
    export SCIFLOW_LLM_MODEL=deepseek-chat
    python /opt/sciagent/generic_agent.py --task "计算锐钛矿 TiO2 的 PBE 带隙"

    # Qwen / DashScope (OpenAI-compatible endpoint)
    export SCIFLOW_LLM_BASE_URL=https://dashscope.aliyuncs.com/compatible-mode/v1
    export SCIFLOW_LLM_MODEL=qwen-max
    python /opt/sciagent/generic_agent.py --task "用 ASE 构建 Si(111) 表面"

    # Our 27B model served in this image (or any local vLLM/Ollama server)
    export SCIFLOW_LLM_BASE_URL=http://127.0.0.1:8000/v1
    export SCIFLOW_LLM_API_KEY=dummy
    export SCIFLOW_LLM_MODEL=photocatalysis-agent
    python /opt/sciagent/generic_agent.py --task "用 xTB 计算水分子的能量"

Two modes:
    --mode tools  (default) OpenAI function calling: the model emits tool_calls,
                  we execute them with the sandbox and return the real output.
    --mode code   The model writes a Python code block, we run it in the sandbox
                  and feed back stdout/stderr (works with models without tools).

Execution backend:
    local sandbox by default; or a remote tool server started with tool_server.py:
    export SCIFLOW_TOOL_URL=http://127.0.0.1:8321
"""
from __future__ import annotations

import argparse
import json
import os
import re
import sys
import time

import requests
from openai import OpenAI

AGENT = os.environ.get("SCIFLOW_AGENT_ROOT", "/root/autodl-tmp/agent")
if AGENT not in sys.path:
    sys.path.insert(0, AGENT)

SYSTEM = (
    "你是一个严谨的科学计算智能体。镜像中已安装 32 个专业科学软件与 26 个 Python 科学库。\n"
    "规则：\n"
    "1) 必须通过真实执行获得数值结果，禁止凭空编造数字。\n"
    "2) 专业软件用 run_<软件名> 工具（例如 run_qe、run_xtb、run_gromacs），"
    "Python 科学库用 run_<库名>（例如 run_ase、run_pymatgen、run_pyscf）。\n"
    "3) 软件返回 error 时，阅读真实报错并修正输入后重试。\n"
    "4) 最终用简洁中文总结方法、关键参数与结果，并注明结果来自哪次真实执行。"
)

CODE_SYSTEM = SYSTEM + (
    "\n5) 每一轮只输出一个 ```python ... ``` 代码块。沙箱以隔离模式运行代码，"
    "因此调用工具前必须先写：\n"
    "   import sys; sys.path.insert(0, '/root/autodl-tmp/agent')\n"
    "   from tools.sim_tools import dispatch\n"
    "   r = dispatch('run_xtb', {'input_text': '...xyz 坐标...'})\n"
    "   print(r)\n"
    "   也可以直接使用 Python 科学库（ase/pymatgen/pyscf/rdkit/...，无需上述导入）。\n"
    "6) 得到最终数值后打印一行：print('ANSWER:', <结果>)。"
)


def _truncate(text, limit=12000):
    text = text if isinstance(text, str) else json.dumps(text, ensure_ascii=False, default=str)
    return text if len(text) <= limit else text[:limit] + " …[truncated]"


class Backend:
    """Local sandbox or remote tool server."""

    def __init__(self, tool_url: str = ""):
        self.tool_url = tool_url.rstrip("/")
        if not self.tool_url:
            from tools.sim_tools import TOOLS, dispatch  # noqa
            from sandbox.runner import run_python       # noqa
            self._tools, self._dispatch, self._run_python = TOOLS, dispatch, run_python

    def tools(self):
        if self.tool_url:
            return requests.get(self.tool_url + "/tools", timeout=60).json()["tools"]
        return self._tools

    def call(self, name, args):
        if self.tool_url:
            r = requests.post(self.tool_url + "/call",
                              json={"name": name, "arguments": args}, timeout=3600)
            return r.json()
        return self._dispatch(name, args)

    def run_python(self, code, timeout=600):
        if self.tool_url:
            r = requests.post(self.tool_url + "/run_python",
                              json={"code": code, "timeout": timeout}, timeout=timeout + 60)
            return r.json()
        r = self._run_python(code, timeout=timeout)
        return {"ok": bool(getattr(r, "ok", False)),
                "returncode": getattr(r, "returncode", None),
                "stdout": getattr(r, "stdout", ""), "stderr": getattr(r, "stderr", ""),
                "timed_out": getattr(r, "timed_out", None)}


def run_tools_mode(client, model, task, backend, args):
    tools = backend.tools()
    messages = [{"role": "system", "content": SYSTEM},
                {"role": "user", "content": task}]
    traj = []
    for rnd in range(1, args.max_rounds + 1):
        print(f"\n===== 第 {rnd} 轮：请求模型 {model} =====", flush=True)
        resp = client.chat.completions.create(
            model=model, messages=messages, tools=tools, tool_choice="auto",
            temperature=args.temperature, max_tokens=args.max_tokens,
            extra_body={"chat_template_kwargs": {"enable_thinking": args.think}})
        msg = resp.choices[0].message
        messages.append(msg.model_dump(exclude_none=True))
        if not msg.tool_calls:
            print("\n===== 最终回答 =====\n" + (msg.content or ""))
            traj.append({"round": rnd, "final": msg.content})
            return msg.content, traj
        for tc in msg.tool_calls:
            try:
                targs = json.loads(tc.function.arguments or "{}")
            except json.JSONDecodeError:
                targs = {}
            print(f"  → 调用 {tc.function.name}({_truncate(targs, 300)})", flush=True)
            t0 = time.time()
            result = backend.call(tc.function.name, targs)
            print(f"    执行 {time.time() - t0:.1f}s -> {_truncate(result, 600)}", flush=True)
            traj.append({"round": rnd, "tool": tc.function.name,
                         "args": targs, "result": result})
            messages.append({"role": "tool", "tool_call_id": tc.id,
                             "name": tc.function.name,
                             "content": _truncate(result)})
    print(f"\n已达最大轮数 {args.max_rounds}")
    return None, traj


def run_code_mode(client, model, task, backend, args):
    messages = [{"role": "system", "content": CODE_SYSTEM},
                {"role": "user", "content": task}]
    traj = []
    for rnd in range(1, args.max_rounds + 1):
        print(f"\n===== 第 {rnd} 轮：请求模型 {model} =====", flush=True)
        resp = client.chat.completions.create(
            model=model, messages=messages, temperature=args.temperature,
            max_tokens=args.max_tokens,
            extra_body={"chat_template_kwargs": {"enable_thinking": args.think}})
        text = resp.choices[0].message.content or ""
        print(_truncate(text, 1500), flush=True)
        m = re.search(r"```python\s*(.*?)```", text, re.S)
        if not m:
            print("\n===== 最终回答 =====\n" + text)
            traj.append({"round": rnd, "final": text})
            return text, traj
        code = m.group(1)
        result = backend.run_python(code, timeout=args.exec_timeout)
        print(f"  执行结果: {_truncate(result, 1200)}", flush=True)
        traj.append({"round": rnd, "code": code, "result": result})
        stdout = result.get("stdout") or ""
        if "ANSWER:" in stdout:
            ans = stdout.strip().splitlines()[-1]
            print("\n===== 执行成功 =====\n" + ans)
            return ans, traj
        obs = ("沙箱真实输出：\n" + _truncate(result, 8000) +
               "\n请根据输出修正代码；若已成功请打印 ANSWER 行。")
        messages += [{"role": "assistant", "content": text},
                     {"role": "user", "content": obs}]
    print(f"\n已达最大轮数 {args.max_rounds}")
    return None, traj


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--task", required=True, help="自然语言科研任务")
    ap.add_argument("--model", default=os.environ.get("SCIFLOW_LLM_MODEL", ""))
    ap.add_argument("--base-url", default=os.environ.get(
        "SCIFLOW_LLM_BASE_URL", "http://127.0.0.1:8000/v1"))
    ap.add_argument("--api-key", default=os.environ.get("SCIFLOW_LLM_API_KEY", "dummy"))
    ap.add_argument("--mode", choices=["tools", "code"], default="tools")
    ap.add_argument("--tool-url", default=os.environ.get("SCIFLOW_TOOL_URL", ""))
    ap.add_argument("--max-rounds", type=int, default=8)
    ap.add_argument("--max-tokens", type=int, default=4096)
    ap.add_argument("--temperature", type=float, default=0.2)
    ap.add_argument("--exec-timeout", type=int, default=900)
    ap.add_argument("--save", default="", help="保存完整轨迹 JSON")
    args = ap.parse_args()
    if not args.model:
        ap.error("请用 --model 或 SCIFLOW_LLM_MODEL 指定模型（任意 OpenAI 兼容模型均可）")

    backend = Backend(args.tool_url)
    client = OpenAI(base_url=args.base_url, api_key=args.api_key,
                    timeout=max(args.exec_timeout, 600))
    # The paper protocol runs the 27B agent with thinking disabled. Override with
    # SCIFLOW_THINK=true for models/providers where thinking is wanted.
    think = os.environ.get("SCIFLOW_THINK", "false").lower() in ("1", "true", "yes")
    args.think = think
    print(f"[agent] model={args.model} base_url={args.base_url} "
          f"mode={args.mode} backend={args.tool_url or 'local sandbox'} "
          f"thinking={think}", flush=True)
    if args.mode == "tools":
        answer, traj = run_tools_mode(client, args.model, args.task, backend, args)
    else:
        answer, traj = run_code_mode(client, args.model, args.task, backend, args)
    if args.save:
        with open(args.save, "w", encoding="utf-8") as f:
            json.dump({"task": args.task, "model": args.model,
                       "answer": answer, "trajectory": traj}, f,
                      ensure_ascii=False, indent=2, default=str)
        print(f"\n轨迹已保存：{args.save}")
    return 0 if answer else 1


if __name__ == "__main__":
    sys.exit(main())

