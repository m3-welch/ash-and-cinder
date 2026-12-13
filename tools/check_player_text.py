#!/usr/bin/env python3
"""Fails on player-facing text written straight into UI code or scenes (BR-SET-05).

Player text must come from translation keys (Loc.t). Checked:
  - scenes and resources (.tscn, .tres) outside addons/ and tests/: any text property with letters;
  - GDScript under core/ui/, core/view/ and core/app/: string literals that read like prose
    (two words or more), unless the line calls Loc.t. Dotted keys such as "dummy.mode.stand"
    or "access.flash" are translation or setting keys, not prose.
Usage: check_player_text.py [root]
"""

import os
import re
import sys

from checks_common import ROOT, string_literals, walk

UI_DIRS = ("core/ui/", "core/view/", "core/app/")
SCENE_TEXT = re.compile(r'^(text|placeholder_text|tooltip_text|title)\s*=\s*"(.*)"\s*$')
PROSE = re.compile(r"[A-Za-z]{2,}[ ,.!?']+[A-Za-z]{2,}")
KEY = re.compile(r"^[a-z0-9_]+(\.[a-z0-9_]+)+$")
RESOURCE_PATH = re.compile(r"^(res|user)://\S+$")


def check(root: str) -> list:
    problems = []
    for rel in walk(root, (".tscn", ".tres")):
        if rel.split(os.sep)[0] == "tests":
            continue
        with open(os.path.join(root, rel), encoding="utf-8") as f:
            for n, line in enumerate(f, 1):
                m = SCENE_TEXT.match(line.strip())
                if m and re.search(r"[A-Za-z]", m.group(2)):
                    problems.append(f"{rel}:{n}: literal text in a scene; use a translation key")
    for rel in walk(root, (".gd",)):
        unix = rel.replace(os.sep, "/")
        if not unix.startswith(UI_DIRS):
            continue
        with open(os.path.join(root, rel), encoding="utf-8") as f:
            for n, line in enumerate(f, 1):
                if "Loc.t(" in line or line.lstrip().startswith("#"):
                    continue
                for text in string_literals(line):
                    if PROSE.search(text) and not KEY.match(text) and not RESOURCE_PATH.match(text):
                        problems.append(f"{rel}:{n}: literal player text {text!r}; use Loc.t")
    return problems


def main(argv: list) -> int:
    root = argv[1] if len(argv) > 1 else ROOT
    problems = check(root)
    for p in problems:
        print(p)
    print(f"check_player_text: {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
