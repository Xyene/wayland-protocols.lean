#!/usr/bin/python3
"""Summarize observed target requests in recorded generated programs."""

import argparse
from pathlib import Path
import re
import sys

from decode import decode, read_run


def observation(program, recording):
    summary = recording / "summary.txt"
    if not summary.exists():
        return "unrecorded", "", ""
    if "compositor ok" not in summary.read_text(encoding="utf-8"):
        return "recording failed", "", ""
    markers = re.findall(r"^# Target operation: (\d+)$", program.read_text(encoding="utf-8"), re.M)
    if len(markers) != 1:
        raise ValueError(f"{program}: expected one target operation")
    target = int(markers[0])
    result, _ = read_run(recording, program)
    if reason := dict(result.get("skipped", [])).get(target):
        return reason, "", ""
    records = decode(program, recording)
    requests = [row for row in records if row.get("op") == target and row.get("sent")
                and row["kind"] in {"request", "opaque"}]
    if len(requests) != 1:
        return "unconfirmed request", "", ""
    request = requests[0]
    peers = [row for row in records if row.get("connection") == request.get("connection")
             and row["op"] >= target]
    errors = [f"{row.get('iface') or '?'}:{row.get('code', '?')}"
              for row in peers if row["kind"] == "error"]
    sync = any(row["kind"] == "sync" and row.get("processing_confirmed") for row in peers)
    return ("sent" if request["kind"] == "request" else "opaque request",
            ", ".join(errors), "confirmed" if sync else "")


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("--runs", type=Path, required=True)
    cli.add_argument("--programs", type=Path, default=Path("generated"))
    args = cli.parse_args()
    print("PROGRAM\tTARGET\tFAULT AT OR AFTER TARGET\tLATER SYNC")
    failed = False
    for program in sorted(args.programs.rglob("*.wlfz")):
        try:
            columns = observation(program, args.runs / program.with_suffix(""))
        except (OSError, ValueError, KeyError) as exc:
            print(exc, file=sys.stderr)
            failed = True
            continue
        print(program, *columns, sep="\t")
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
