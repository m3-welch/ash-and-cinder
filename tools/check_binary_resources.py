#!/usr/bin/env python3
"""Fails on binary Godot resources (.res, .scn) or text resources that are not text.

Scenes and resources stay in text form so they can be reviewed and merged (tech-stack §5).
Usage: check_binary_resources.py [root]
"""

import os
import sys

from checks_common import ROOT, walk


def check(root: str) -> list:
    problems = []
    for rel in walk(root, (".res", ".scn")):
        problems.append(f"{rel}: binary resource; save it as .tres or .tscn")
    for rel in walk(root, (".tres", ".tscn")):
        with open(os.path.join(root, rel), "rb") as f:
            head = f.read(64)
        if not head.startswith(b"[gd_"):
            problems.append(f"{rel}: not a text resource")
    return problems


def main(argv: list) -> int:
    root = argv[1] if len(argv) > 1 else ROOT
    problems = check(root)
    for p in problems:
        print(p)
    print(f"check_binary_resources: {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
