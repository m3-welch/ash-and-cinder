#!/usr/bin/env python3
"""Fails unless every asset is listed in assets/manifest.csv and approved (TOOL-03, NFR-LEG).

Assets are images, audio and fonts anywhere outside addons/ and tests/, and every file under
assets/. Each manifest row must point to a file or folder that exists, have a source and a
licence, and be "approved" with a date (YYYY-MM-DD).
Usage: check_asset_manifest.py [root]
"""

import csv
import os
import re
import sys

from checks_common import ROOT, walk

MANIFEST = os.path.join("assets", "manifest.csv")
COLUMNS = ["path", "source", "licence", "approval_status", "approved_on"]
ASSET_SUFFIXES = (
    ".png", ".jpg", ".jpeg", ".webp", ".svg", ".aseprite", ".ase",
    ".wav", ".ogg", ".mp3", ".flac", ".ttf", ".otf", ".woff", ".woff2", ".fnt",
)
DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


def read_manifest(root: str) -> tuple:
    rows, problems = [], []
    path = os.path.join(root, MANIFEST)
    if not os.path.exists(path):
        return rows, [f"{MANIFEST} is missing"]
    with open(path, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        if reader.fieldnames != COLUMNS:
            return rows, [f"{MANIFEST}: columns must be {','.join(COLUMNS)}"]
        for n, row in enumerate(reader, 2):
            rows.append((n, row))
    return rows, problems


def listed(rel: str, entries: set) -> bool:
    unix = rel.replace(os.sep, "/")
    return any(unix == e or unix.startswith(e.rstrip("/") + "/") for e in entries)


def check(root: str) -> list:
    rows, problems = read_manifest(root)
    if problems:
        return problems
    entries = set()
    for n, row in rows:
        p = row["path"].strip()
        entries.add(p)
        if not os.path.exists(os.path.join(root, p)):
            problems.append(f"{MANIFEST}:{n}: {p} does not exist")
        if not row["source"].strip() or not row["licence"].strip():
            problems.append(f"{MANIFEST}:{n}: {p} needs a source and a licence")
        if row["approval_status"].strip() != "approved":
            problems.append(f"{MANIFEST}:{n}: {p} is not approved")
        elif not DATE.match(row["approved_on"].strip()):
            problems.append(f"{MANIFEST}:{n}: {p} needs an approval date (YYYY-MM-DD)")
    for rel in walk(root, ASSET_SUFFIXES, skip_dirs=(".git", ".godot", "addons", "export", "tests", "reports")):
        if not listed(rel, entries):
            problems.append(f"{rel}: asset not in {MANIFEST}")
    assets_dir = os.path.join(root, "assets")
    for rel in walk(assets_dir, ("",)) if os.path.isdir(assets_dir) else []:
        full = os.path.join("assets", rel)
        if full == MANIFEST or rel.endswith(".import"):
            continue
        if not listed(full, entries):
            problems.append(f"{full}: file in assets/ not in {MANIFEST}")
    return problems


def main(argv: list) -> int:
    root = argv[1] if len(argv) > 1 else ROOT
    problems = check(root)
    for p in problems:
        print(p)
    print(f"check_asset_manifest: {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
