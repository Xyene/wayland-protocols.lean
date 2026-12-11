#!/usr/bin/python3
"""Emit Wayland programs found by the Lean model's bounded search."""

import json
from pathlib import Path
import re
import subprocess


def main():
    root = Path(__file__).resolve().parents[1]
    solver = root / "model/.lake/build/bin/generate"
    output = subprocess.check_output([solver], cwd=root, text=True)
    emitted = set()
    for line in output.splitlines():
        row = json.loads(line)
        protocol, name = row["protocol"], row["name"]
        if not (re.fullmatch(r"[a-z0-9-]+", protocol) and re.fullmatch(r"[a-z0-9-]+\.wlfz", name)):
            raise ValueError(f"invalid generated program destination {protocol}/{name}")
        path = Path("generated", protocol, name)
        if path in emitted:
            raise ValueError(f"duplicate generated program destination {path}")
        emitted.add(path)
        contents = row["program"]
        if not contents.startswith("# wlfz v1\n"):
            raise ValueError(f"missing program header in {path}")
        destination = root / path
        destination.parent.mkdir(parents=True, exist_ok=True)
        destination.write_text(contents, encoding="utf-8")
        print(path)


if __name__ == "__main__":
    main()
