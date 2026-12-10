#!/usr/bin/python3
"""Run the job's corpus from its root. Capture artifacts under runs/ only."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import subprocess
import sys
import time


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("mode", choices=["record", "replay"])
    cli.add_argument("--runs", type=Path, default=Path("runs/pilot"))
    cli.add_argument("--corpus", choices=["programs", "programs-all"], default="programs")
    cli.add_argument("--match", type=re.compile, help="only use corpus inputs containing this regex")
    cli.add_argument("--targeted", type=Path, default=Path("targeted"))
    cli.add_argument("--no-targeted", action="store_true")
    cli.add_argument("--skipped", type=Path, default=Path("skipped.txt"))
    args = cli.parse_args()
    start = time.monotonic()
    skipped = set(args.skipped.read_text().splitlines()) if args.skipped.exists() else set()
    corpus = sorted(Path(args.corpus).glob("*.wlfz"))
    if args.match:
        corpus = [p for p in corpus if args.match.search(p.read_text(encoding="utf-8", errors="replace"))]
    if not args.no_targeted:
        corpus += sorted(args.targeted.glob("*.wlfz"))

    def record(p):
        directory = args.runs / p.with_suffix("")
        report = subprocess.run(["../../tools/run-program.sh", str(p), str(directory)],
                                check=False, capture_output=True, text=True)
        summary = report.stdout.strip()
        if report.returncode == 0:
            (directory / "summary.txt").write_text(summary + "\n")
        return p, summary, report.stderr, report.returncode

    if args.mode == "record":
        with ThreadPoolExecutor(max_workers=3) as pool:
            failures = 0
            for p, summary, stderr, rc in pool.map(record, (p for p in corpus if str(p) not in skipped)):
                print(f"RECORD\t{p}\t{summary}", flush=True)
                if rc:
                    print(f"FAILED\t{p}\t{rc}\t{stderr.strip()}", flush=True)
                    failures += 1
                elif summary.split(" | ", 1)[0] != "compositor ok":
                    skipped.add(str(p))
                    args.skipped.parent.mkdir(parents=True, exist_ok=True)
                    args.skipped.write_text("\n".join(sorted(skipped)) + "\n")
        print(f"ELAPSED\t{time.monotonic() - start:.2f}s\tfailures={failures}")
        return bool(failures)

    failures = 0
    for p in corpus:
        if str(p) in skipped:
            print(f"ABNORMAL\t{p}", flush=True)
            continue
        directory = args.runs / p.with_suffix("")
        summary = (directory / "summary.txt").read_text().strip()
        if summary.split(" | ", 1)[0] != "compositor ok":
            raise ValueError(f"record {p} before replaying it")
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
