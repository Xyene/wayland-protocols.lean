#!/usr/bin/python3
"""Run the job's corpus from its root. Capture artifacts under runs/ only."""
import argparse
import contextlib
import itertools
import os
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import subprocess
import sys
import tempfile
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
    cli.add_argument("--targeted-only", action="store_true",
                     help="visit only the programs under --targeted, recursively")
    cli.add_argument("--skipped", type=Path, default=Path("skipped.txt"))
    cli.add_argument("--jobs", type=int, default=3, help="maximum concurrent programs")
    cli.add_argument("--batch-size", type=int, default=1,
                     help="share native startup across N independent --coverage inputs")
    cli.add_argument("--replay-bin", type=Path, help="replay executable for this protocol")
    cli.add_argument("--all-recorded", action="store_true",
                     help="replay both corpora and recursively find targeted recordings")
    cli.add_argument("--program-list", type=Path, help="restrict the suite to listed program paths")
    cli.add_argument("--width", type=int, help="override the native checker frontier width")
    cli.add_argument("--coverage", action="store_true", help="emit clause and error evidence during replay")
    cli.add_argument("--recorder", default="../../tools/run-program.sh",
                     help="recording script (replay-work/run-program-synth.sh has the synth input command)")
    args = cli.parse_args()
    if args.coverage and args.mode != "replay":
        cli.error("--coverage requires replay")
    if args.batch_size < 1 or (args.batch_size != 1 and not args.coverage):
        cli.error("--batch-size requires --coverage and a positive integer")
    if args.width is not None and (args.width < 1 or args.mode != "replay"):
        cli.error("--width requires replay and a positive integer")
    if args.jobs < 1:
        cli.error("--jobs must be positive")
    if args.all_recorded and args.mode != "replay":
        cli.error("--all-recorded requires replay")
    if args.targeted_only and (args.all_recorded or args.no_targeted):
        cli.error("--targeted-only cannot be combined with --all-recorded or --no-targeted")
    start = time.monotonic()
    skipped = set(args.skipped.read_text().splitlines()) if args.skipped.exists() else set()
    roots = ([] if args.targeted_only else
             [Path("programs"), Path("programs-all")] if args.all_recorded else [Path(args.corpus)])
    corpus = [p for root in roots for p in sorted(root.glob("*.wlfz"))]
    if args.match:
        corpus = [p for p in corpus if args.match.search(p.read_text(encoding="utf-8", errors="replace"))]
    if not args.no_targeted:
        glob = args.targeted.rglob if args.all_recorded or args.targeted_only else args.targeted.glob
        corpus += sorted(glob("*.wlfz"))

    if args.program_list:
        candidates = set(corpus)
        wanted = dict.fromkeys(Path(line) for line in args.program_list.read_text().splitlines() if line)
        corpus = [program for program in wanted if program in candidates]

    targeted_recordings = {}
    if args.all_recorded and not args.no_targeted:
        archives = (d for d in Path("runs").iterdir() if d.is_dir() and "generated" not in d.name)
        for summary in sorted(s for archive in archives for s in archive.rglob("summary.txt")):
            directory = summary.parent
            if "targeted" in directory.parts:
                index = directory.parts.index("targeted")
                program = Path(*directory.parts[index:]).with_suffix(".wlfz")
                if (directory / "repro.log").is_file():
                    targeted_recordings.setdefault(program, []).append(directory)

    def record(p):
        directory = args.runs / p.with_suffix("")
        summary_path = directory / "summary.txt"
        if summary_path.is_file() and (directory / "repro.log").is_file():
            summary = summary_path.read_text().strip()
            if summary:
                return p, summary, "", 0, "CACHED"
        report = subprocess.run([args.recorder, str(p), str(directory)],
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

    # lean.sh maps host paths into the container, so name the model by its
    # absolute host path and the binary relative to the model directory.
    model = Path(__file__).resolve().parents[1] / "model"
    replay_bin = (os.path.relpath(args.replay_bin.resolve(), model) if args.replay_bin
                  else ".lake/build/bin/replay")
    cmd = [str(model.parents[2] / "tools/lean.sh"), str(model), replay_bin]
    capabilities = subprocess.run(cmd + ["--interfaces"], check=False, capture_output=True, text=True)
    if args.width is not None:
        cmd.extend(["--width", str(args.width)])
    if args.coverage:
        cmd.append("--coverage")
    interfaces = frozenset(capabilities.stdout.splitlines())
    if capabilities.returncode == 0:
        # Isolated Python excludes the script directory. Load the sibling
        # normalizer once so all programs share the parsed protocol metadata.
        sys.path.insert(0, str(Path(__file__).resolve().parent))
        from decode import RecordingMismatch, normalized, protocol_metadata
        protocol_metadata()

    def prepare(p):
        if str(p) in skipped:
            return p, None, "ABNORMAL"
        directory = args.runs / p.with_suffix("")
        if args.all_recorded and p.is_relative_to(args.targeted) and not args.no_targeted:
            candidates = targeted_recordings.get(p, [])
            if directory in candidates:
                candidates = [directory] + [d for d in candidates if d != directory]
            if not candidates:
                return p, None, "UNRECORDED"
        else:
            candidates = [directory]
        stale = []
        for directory in candidates:
            try:
                summary = (directory / "summary.txt").read_text().strip()
                if summary.split(" | ", 1)[0] != "compositor ok":
                    continue
                if capabilities.returncode != 0:
                    inputs = [str(Path("..") / p), str(Path("..") / directory)]
                    return p, subprocess.run(cmd + inputs, check=False, capture_output=True, text=True), None
                trace = normalized(p, directory, interfaces)
            except (OSError, ValueError, KeyError, ET.ParseError) as exc:
                if capabilities.returncode == 0 and isinstance(exc, RecordingMismatch) and p in targeted_recordings:
                    stale.append(f"{directory}: {exc}")
                    continue
                return p, subprocess.CompletedProcess(cmd, 1, "", f"{directory}: {exc}\n"), None
            return p, trace, None
        if stale:
            return p, None, "STALE_RECORDING\t" + " | ".join(stale)
        return p, None, "ABNORMAL"

    # `docker exec` without -i drops stdin. Keep traces in separate files,
    # even in a batch; a failed batch cannot shift results between inputs.
    traces = model.parent / "runs" / ".traces"
    traces.mkdir(parents=True, exist_ok=True)

    def replay(batch):
        rows = [prepare(p) for p in batch]
        with contextlib.ExitStack() as files:
            paths = {}
            for index, (_, trace, _) in enumerate(rows):
                if isinstance(trace, str):
                    stream = files.enter_context(tempfile.NamedTemporaryFile("w", dir=traces, suffix=".trace"))
                    stream.write(trace)
                    stream.flush()
                    paths[index] = os.path.relpath(stream.name, model)
            if len(paths) > 1:
                report = subprocess.run(cmd + ["--batch-normalized", *paths.values()],
                                        capture_output=True, text=True)
                header, *blocks = report.stdout.split("BEGIN-TRACE\n")
                if not report.returncode and not header and not report.stderr and len(blocks) == len(paths):
                    for index, block in zip(paths, blocks):
                        rows[index] = rows[index][0], subprocess.CompletedProcess(cmd, 0, block, ""), None
                    return rows
            for index, path in paths.items():
                result = subprocess.run(cmd + ["--normalized", path], capture_output=True, text=True)
                rows[index] = rows[index][0], result, None
        return rows

    failures = 0
    batches = (corpus[i:i + args.batch_size] for i in range(0, len(corpus), args.batch_size))
    with ThreadPoolExecutor(max_workers=args.jobs) as pool:
        for p, result, status in itertools.chain.from_iterable(pool.map(replay, batches)):
            if result is None:
                kind, separator, detail = status.partition("\t")
                print(f"{kind}\t{p}{separator}{detail}", flush=True)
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
