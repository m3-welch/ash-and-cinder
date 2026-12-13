#!/usr/bin/env python3
"""Fails if simulation code uses floats, engine nodes, clocks, OS calls or global randomness.

Every folder named sim/ must stay pure and deterministic (BR-DET-01 to 03, PAT-DET-01).
Usage: check_sim_purity.py [root]
"""

import os
import re
import sys

from checks_common import ROOT, strip_gd_line, walk

BANNED = [
    (re.compile(r"\bfloat\b"), "float"),
    (re.compile(r"\bVector[234]\b"), "float vectors (use ints or Vector2i)"),
    (re.compile(r"\bRect2\b"), "Rect2 (float)"),
    (re.compile(r"\b(sin|cos|tan|sqrt|pow|atan2|lerp|fmod)\s*\("), "float maths"),
    (re.compile(r"\b(randi|randf|randi_range|randf_range|randomize|RandomNumberGenerator)\b"), "global randomness"),
    (re.compile(r"\bTime\s*\."), "Time"),
    (re.compile(r"\bOS\s*\."), "OS"),
    (re.compile(r"\bNode(2D|3D)?\b"), "Node"),
    (re.compile(r"\bget_tree\b"), "get_tree"),
    (re.compile(r"\bInput\s*\."), "Input"),
    (re.compile(r"\bFileAccess\b"), "FileAccess"),
    (re.compile(r"\b\d+\.\d*|\.\d+\b"), "float literal"),
]


def check(root: str) -> list:
    problems = []
    for rel in walk(root, (".gd",)):
        parts = rel.split(os.sep)
        if "sim" not in parts[:-1] or parts[0] == "tests":
            continue
        with open(os.path.join(root, rel), encoding="utf-8") as f:
            for n, line in enumerate(f, 1):
                code = strip_gd_line(line)
                for pattern, what in BANNED:
                    if pattern.search(code):
                        problems.append(f"{rel}:{n}: {what} is not allowed in simulation code")
    return problems


def main(argv: list) -> int:
    root = argv[1] if len(argv) > 1 else ROOT
    problems = check(root)
    for p in problems:
        print(p)
    print(f"check_sim_purity: {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
