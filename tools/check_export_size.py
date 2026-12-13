#!/usr/bin/env python3
"""Fails if an export is over the size limit (500 MB, NFR install size).

Usage: check_export_size.py <export file or folder> [limit_mb]
"""

import os
import sys

LIMIT_MB = 500


def total_bytes(path: str) -> int:
    if os.path.isfile(path):
        return os.path.getsize(path)
    total = 0
    for dirpath, _dirs, files in os.walk(path):
        for name in files:
            total += os.path.getsize(os.path.join(dirpath, name))
    return total


def main(argv: list) -> int:
    if len(argv) < 2 or not os.path.exists(argv[1]):
        print("usage: check_export_size.py <export file or folder> [limit_mb]")
        return 2
    limit = int(argv[2]) if len(argv) > 2 else LIMIT_MB
    size = total_bytes(argv[1])
    mb = size / (1024 * 1024)
    ok = size <= limit * 1024 * 1024
    print(f"check_export_size: {mb:.1f} MB of {limit} MB {'ok' if ok else 'TOO BIG'}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))
