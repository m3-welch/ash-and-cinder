#!/usr/bin/env python3
"""Fails if project.godot loosens the GDScript warning settings (strict typing, tech-stack §6).

Usage: check_warning_settings.py [path/to/project.godot]
"""

import os
import sys

from checks_common import ROOT

PREFIX = "gdscript/warnings/"
# Setting -> required level (2 = error, 1 = warning, 0 = off).
REQUIRED = {
    "untyped_declaration": 2,
    "unsafe_property_access": 2,
    "unsafe_method_access": 2,
    "unsafe_cast": 2,
    "unsafe_call_argument": 2,
    "unused_variable": 2,
    "unused_local_constant": 2,
    "unused_private_class_variable": 2,
    "unused_parameter": 2,
    "shadowed_variable": 2,
    "shadowed_variable_base_class": 2,
    "integer_division": 1,
}


def read_debug_section(text: str) -> dict:
    values = {}
    section = ""
    for raw in text.splitlines():
        line = raw.strip()
        if line.startswith("[") and line.endswith("]"):
            section = line[1:-1]
            continue
        if section == "debug" and "=" in line and line.startswith(PREFIX):
            key, value = line.split("=", 1)
            values[key[len(PREFIX):]] = value.strip()
    return values


def check(text: str) -> list:
    values = read_debug_section(text)
    problems = []
    for name, level in REQUIRED.items():
        got = values.get(name)
        if got is None:
            problems.append(f"{PREFIX}{name} is missing (needs {level})")
        elif not got.isdigit() or int(got) < level:
            problems.append(f"{PREFIX}{name}={got} (needs {level})")
    if values.get("exclude_addons") != "true":
        problems.append(f"{PREFIX}exclude_addons must be true")
    return problems


def main(argv: list) -> int:
    path = argv[1] if len(argv) > 1 else os.path.join(ROOT, "project.godot")
    with open(path, encoding="utf-8") as f:
        problems = check(f.read())
    for p in problems:
        print(p)
    print(f"check_warning_settings: {len(problems)} problem(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
