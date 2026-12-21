#!/usr/bin/env python3
"""Exact copy of the paper's rejudge() from yarn1m/scripts/make_paper_summary.py,
run inside the image environment (no GPU needed)."""
import json
import re

TASKS = '/root/autodl-tmp/agent/data/eval/sciflow_test800/tasks.jsonl'
_NUM = re.compile(r'[-+]?\d*\.?\d+(?:[eE][-+]?\d+)?')


def to_num(x):
    if x is None:
        return None
    s = str(x)
    if s.strip().lower() in ('none', 'null', ''):
        return None
    m = _NUM.search(s.replace(',', ''))
    return float(m.group()) if m else None


def match(p, g, k, rtol, atol):
    if p is None or g is None:
        return False
    if str(k) == 'numeric':
        pv, gv = to_num(p), to_num(g)
        if pv is None or gv is None:
            return False
        return abs(pv - gv) <= max(abs(gv) * rtol, atol)
    a = re.sub(r'\s+', '', str(p)).lower()
    b = re.sub(r'\s+', '', str(g)).lower()
    return bool(b) and (a == b or b in a)


def load(p):
    out = []
    for line in open(p, encoding='utf-8'):
        if line.strip():
            try:
                out.append(json.loads(line))
            except Exception:
                pass
    return out


GOLD = {t['id']: t for t in load(TASKS)}


def rejudge(f, rtol, atol):
    ex = {r['id']: r for r in load(f)}
    res = {}
    for i, e in ex.items():
        g = GOLD.get(i)
        if not g:
            continue
        if not e.get('ok'):
            res[i] = False
            continue
        res[i] = match(e.get('ans'), g.get('gold'), g.get('answer_kind', 'numeric'), rtol, atol)
    return res


RUNS = [
    ('基座 Qwen3.8-27B', '/root/autodl-tmp/qwen38_27b/eval/27b_base_t07_tasks.jsonl.exec.jsonl'),
    ('LoRA s=0.6 (历史 11-16)', '/root/autodl-tmp/qwen38_27b/eval/27b_merge60_s1_tasks.jsonl.exec.jsonl'),
    ('LoRA s=0.6 (复现 11-28)', '/root/autodl-tmp/qwen38_27b/yarn1m/eval/lora_repro_tasks.jsonl.exec.jsonl'),
    ('bf16 合并权重 Final', '/root/autodl-tmp/qwen38_27b/yarn1m/eval/27b_orig_full_tasks.jsonl.exec.jsonl'),
    ('合并权重 + YaRN 1M', '/root/autodl-tmp/qwen38_27b/yarn1m/eval/27b_yarn1m_full_tasks.jsonl.exec.jsonl'),
    ('★ 最终发布形态 base+adapter+YaRN 1M', '/root/autodl-tmp/qwen38_27b/yarn1m/eval/final_lora_yarn1m_tasks.jsonl.exec.jsonl'),
]
for name, f in RUNS:
    r5 = rejudge(f, 5e-2, 1e-3)
    r1 = rejudge(f, 1e-3, 1e-6)
    n5, n1, n = sum(r5.values()), sum(r1.values()), len(r5)
    print(f'{name:38s} n={n}  5%={100*n5/max(n,1):6.2f}%   0.1%={100*n1/max(n,1):6.2f}%')
