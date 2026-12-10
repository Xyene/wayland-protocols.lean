#!/usr/bin/python3
"""Run the job's corpus from its root. Capture artifacts under runs/ only."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import subprocess
import sys
import time
import xml.etree.ElementTree as ET


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("mode", choices=["record", "replay"])
    cli.add_argument("--runs", type=Path, default=Path("runs/pilot"))
    cli.add_argument("--corpus", choices=["programs", "programs-all"], default="programs")
    cli.add_argument("--match", type=re.compile, help="only use corpus inputs containing this regex")
    cli.add_argument("--targeted", type=Path, default=Path("targeted"))
    cli.add_argument("--no-targeted", action="store_true")
    cli.add_argument("--skipped", type=Path, default=Path("skipped.txt"))
    cli.add_argument("--jobs", type=int, default=3, help="maximum concurrent programs")
    cli.add_argument("--replay-bin", type=Path, help="replay executable for this protocol")
    args = cli.parse_args()
    if args.jobs < 1:
        cli.error("--jobs must be positive")
    start = time.monotonic()
    skipped = set(args.skipped.read_text().splitlines()) if args.skipped.exists() else set()
    corpus = sorted(Path(args.corpus).glob("*.wlfz"))
    if args.match:
        corpus = [p for p in corpus if args.match.search(p.read_text(encoding="utf-8", errors="replace"))]
    if not args.no_targeted:
        corpus += sorted(args.targeted.glob("*.wlfz"))

    def record(p):
        directory = args.runs / p.with_suffix("")
        summary_path = directory / "summary.txt"
        if summary_path.is_file() and (directory / "repro.log").is_file():
            summary = summary_path.read_text().strip()
            if summary:
                return p, summary, "", 0, "CACHED"
        report = subprocess.run(["../../tools/run-program.sh", str(p), str(directory)],
                                check=False, capture_output=True, text=True)
        summary = report.stdout.strip()
        if report.returncode == 0:
            pending = summary_path.with_suffix(".tmp")
            pending.write_text(summary + "\n")
            pending.replace(summary_path)
        return p, summary, report.stderr, report.returncode, "RECORD"

    if args.mode == "record":
        with ThreadPoolExecutor(max_workers=args.jobs) as pool:
            failures = 0
            for p, summary, stderr, rc, status in pool.map(record, (p for p in corpus if str(p) not in skipped)):
                print(f"{status}\t{p}\t{summary}", flush=True)
                if rc:
                    print(f"FAILED\t{p}\t{rc}\t{stderr.strip()}", flush=True)
                    failures += 1
                elif summary.split(" | ", 1)[0] != "compositor ok":
                    skipped.add(str(p))
                    args.skipped.parent.mkdir(parents=True, exist_ok=True)
                    args.skipped.write_text("\n".join(sorted(skipped)) + "\n")
        print(f"ELAPSED\t{time.monotonic() - start:.2f}s\tfailures={failures}")
        return bool(failures)

    replay_bin = str(args.replay_bin.resolve()) if args.replay_bin else ".lake/build/bin/replay"
    cmd = ["../../tools/lean.sh", "jobs/lean-xdg/model", replay_bin]
    capabilities = subprocess.run(cmd + ["--interfaces"], check=False, capture_output=True, text=True)
    interfaces = frozenset(capabilities.stdout.splitlines())
    if capabilities.returncode == 0:
        # Isolated Python excludes the script directory. Load the sibling
        # normalizer once so all programs share the parsed protocol metadata.
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        from decode import normalized, protocol_metadata
        protocol_metadata()

    def replay(p):
        if str(p) in skipped:
            return p, None
        directory = args.runs / p.with_suffix("")
        summary = (directory / "summary.txt").read_text().strip()
        if summary.split(" | ", 1)[0] != "compositor ok":
            raise ValueError(f"record {p} before replaying it")
        if capabilities.returncode != 0:
            inputs = [str(Path("..") / p), str(Path("..") / directory)]
            return p, subprocess.run(cmd + inputs, check=False, capture_output=True, text=True)
        try:
            trace = normalized(p, directory, interfaces)
        except (OSError, ValueError, KeyError, ET.ParseError) as exc:
            return p, subprocess.CompletedProcess(cmd, 1, "", f"decode.py: {exc}\n")
        return p, subprocess.run(cmd + ["--normalized", "-"], input=trace,
                                 check=False, capture_output=True, text=True)

    failures = 0
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        for p, result in pool.map(replay, corpus):
            if result is None:
                print(f"ABNORMAL\t{p}", flush=True)
                continue
            print(f"PROGRAM\t{p}")
            print(result.stdout, end="")
            if result.stderr:
                print(result.stderr, end="", file=sys.stderr)
            if result.returncode:
                failures += 1
                print(f"FAILED\t{p}\t{result.returncode}")
            sys.stdout.flush()
    print(f"ELAPSED\t{time.monotonic() - start:.2f}s\tfailures={failures}")
    return bool(failures)


if __name__ == "__main__":
    sys.exit(main())
