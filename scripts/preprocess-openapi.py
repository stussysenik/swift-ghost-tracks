#!/usr/bin/env python3
"""Collapse FastAPI's OpenAPI 3.1 nullable pattern for swift-openapi-generator.

FastAPI emits optional fields as `anyOf: [<schema>, {"type": "null"}]`.
swift-openapi-generator (<=1.12) does not support the bare `"type": "null"`
branch and silently DROPS the whole property. This rewrites every
`anyOf: [X, {"type":"null"}]` into `X` (preserving title/description), so the
generator emits the field as an optional (it is not in `required`).

Usage: preprocess-openapi.py <in.json> <out.json>
"""
import json, sys

def is_null(s): return isinstance(s, dict) and s.get("type") == "null"

def transform(node):
    if isinstance(node, list):
        return [transform(n) for n in node]
    if not isinstance(node, dict):
        return node
    if "anyOf" in node and isinstance(node["anyOf"], list):
        branches = node["anyOf"]
        non_null = [b for b in branches if not is_null(b)]
        if len(non_null) == 1 and len(non_null) < len(branches):
            merged = dict(transform(non_null[0]))
            for k in ("title", "description"):
                if k in node and k not in merged:
                    merged[k] = node[k]
            return merged
    return {k: transform(v) for k, v in node.items()}

src, dst = sys.argv[1], sys.argv[2]
with open(src) as f: doc = json.load(f)
with open(dst, "w") as f: json.dump(transform(doc), f, indent=2)
print(f"wrote {dst}")
