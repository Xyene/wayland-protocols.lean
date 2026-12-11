#!/usr/bin/python3
"""Check the three controlled motion windows around one recorded pointer lock."""

import argparse
import json
from pathlib import Path
import subprocess
import sys


def verify(rows):
    def select(kind, interface, name):
        return [row for row in rows if (row["kind"], row.get("iface"), row.get("name"))
                == (kind, interface, name)]

    requests = select("request", "zwlr_virtual_pointer_v1", "motion")
    relative = select("event", "zwp_relative_pointer_v1", "relative_motion")
    absolute = select("event", "wl_pointer", "motion")
    locked = select("event", "zwp_locked_pointer_v1", "locked")
    destroy = select("request", "zwp_locked_pointer_v1", "destroy")
    if len(requests) != 3 or len(relative) != 3 or len(locked) != 1 or len(destroy) != 1:
        raise ValueError("expected three motion samples and a single lock lifetime")
    if len({request["id"] for request in requests}) != 1:
        raise ValueError("all motion samples must use the same input object")

    before, during, after = relative
    if locked[0]["id"] != destroy[0]["id"] or not (
        before["op"] < locked[0]["op"] < requests[1]["op"] <= during["op"]
        < destroy[0]["op"] < requests[2]["op"] <= after["op"]
    ):
        raise ValueError("the samples do not bracket the same lock lifetime")
    if any(not request["sent"] or request["op"] >= event["op"]
           or event["args"][1] != request["args"][0] * 1000
           or event["args"][2:4] != request["args"][1:3]
           for request, event in zip(requests, relative)):
        raise ValueError("relative motion does not corroborate each injection")
    if len({tuple(request["args"][1:3]) for request in requests}) != 1:
        raise ValueError("motion samples must have identical deltas")
    confirmed = {row["op"] for row in rows
                 if row["kind"] == "sync" and row.get("processing_confirmed")}
    if not {event["op"] for event in relative}.issubset(confirmed):
        raise ValueError("the motion windows must end at confirmed syncs")
    if any(locked[0]["op"] < event["op"] < destroy[0]["op"] for event in absolute):
        raise ValueError("regular motion was delivered within the lock window")
    checks = {(event["op"], event["args"][0]) for event in absolute}
    if not {(before["op"], requests[0]["args"][0]), (after["op"], requests[2]["args"][0])} <= checks:
        raise ValueError("regular motion is missing in a comparison window")
    return (before["op"], during["op"], after["op"])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("recording", type=Path)
    args = parser.parse_args()
    test_dir = Path(__file__).resolve().parent
    root = test_dir.parents[1]
    program = test_dir / "zwp_locked_pointer_v1.locked.blocks_motion.wlfz"
    command = [sys.executable, "-I", str(root / "replay-work/decode.py"),
               str(program), str(args.recording)]
    for interface in ("wl_pointer", "zwp_locked_pointer_v1", "zwp_relative_pointer_v1",
                      "zwlr_virtual_pointer_v1"):
        command.extend(["--interface", interface])
    try:
        decoded = subprocess.check_output(command, text=True)
        rows = [json.loads(line) for line in decoded.splitlines()]
        before, during, after = verify(rows)
    except (subprocess.CalledProcessError, ValueError) as error:
        parser.exit(1, f"{error}\n")
    print(f"verified motion windows at operations {before}, {during}, {after}")


if __name__ == "__main__":
    main()
