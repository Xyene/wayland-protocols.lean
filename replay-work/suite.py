#!/usr/bin/python3
"""Run the job's corpus from its root. Capture artifacts under runs/ only."""
import argparse
import json
from pathlib import Path
import subprocess
import sys
import time


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("mode", choices=["record", "replay"])
    mode = cli.parse_args().mode
    start = time.monotonic()
    failures = 0
    for p in sorted(Path("programs").glob("*.wlfz")) + sorted(Path("targeted").glob("*.wlfz")):
        directory = Path("runs") / p.with_suffix("")
        if mode == "record":
            cmd = ["../../tools/run-program.sh", str(p), str(directory)]
        else:
            result = json.loads((directory / "result.json").read_text())
            if result["stopped"]:
                print(f"ABNORMAL\t{p}", flush=True)
                continue
            cmd = ["../../tools/lean.sh", "jobs/lean-xdg/model", ".lake/build/bin/replay",
                   str(Path("..") / p), str(Path("..") / directory)]
        print(f"PROGRAM\t{p}", flush=True)
        rc = subprocess.run(cmd, check=False).returncode
        if rc:
            failures += 1
            print(f"FAILED\t{p}\t{rc}", flush=True)
    print(f"ELAPSED\t{time.monotonic() - start:.2f}s\tfailures={failures}")
    return bool(failures)


if __name__ == "__main__":
    sys.exit(main())
