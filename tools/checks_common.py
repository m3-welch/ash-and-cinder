"""Shared helpers for the repository check scripts (TOOL-03)."""

import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

_STRING = re.compile(r'&?"(?:[^"\\]|\\.)*"|\'(?:[^\'\\]|\\.)*\'')


def strip_gd_line(line: str) -> str:
    """Removes string literals and the comment from one GDScript line."""
    out = []
    i = 0
    while i < len(line):
        m = _STRING.match(line, i)
        if m:
            out.append('""')
            i = m.end()
            continue
        if line[i] == "#":
            break
        out.append(line[i])
        i += 1
    return "".join(out)


def string_literals(line: str) -> list:
    """String literals on one GDScript line, before any comment (StringNames excluded)."""
    found = []
    i = 0
    while i < len(line):
        m = _STRING.match(line, i)
        if m:
            text = m.group(0)
            if not text.startswith("&"):
                found.append(text[1:-1])
            i = m.end()
            continue
        if line[i] == "#":
            break
        i += 1
    return found


def walk(root: str, suffixes: tuple, skip_dirs: tuple = (".git", ".godot", "addons", "export")):
    """Paths under root (relative to root) with one of the suffixes."""
    for dirpath, dirnames, filenames in os.walk(root):
        rel_dir = os.path.relpath(dirpath, root)
        dirnames[:] = sorted(
            d for d in dirnames if d not in skip_dirs and not (rel_dir == "." and d.startswith("."))
        )
        for name in sorted(filenames):
            if name.endswith(suffixes):
                yield os.path.normpath(os.path.join(rel_dir, name))
