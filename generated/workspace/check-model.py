#!/usr/bin/python3
"""Check workspace clauses reachable under synthetic compositor observations."""

import json
from pathlib import Path
import runpy
import subprocess


ROOT = Path(__file__).resolve().parents[2]
MANAGER = "ext_workspace_manager_v1"
GROUP = "ext_workspace_group_handle_v1"
WORKSPACE = "ext_workspace_handle_v1"
OUTPUT = "wl_output"


def check_workspace():
    trace_type = runpy.run_path(str(ROOT / "replay-work/checker-fixtures.py"))["Trace"]
    trace = trace_type()
    trace.records[0].update(display=1, registry=2)
    manager, output, group, next_group, workspace = 3, 4, 5, 6, 7
    trace.bind(OUTPUT, output, 3, registry=2)
    trace.event(OUTPUT, output, "geometry", 0, 0, 0, 0, 0, "Unknown", "Unknown", 0, version=3)
    trace.event(OUTPUT, output, "mode", 1, 1280, 800, 0, version=3)
    trace.event(OUTPUT, output, "done", version=3)
    trace.bind(MANAGER, manager, 1, registry=2)
    trace.event(MANAGER, manager, "workspace_group", group)
    trace.event(GROUP, group, "capabilities", 0)
    trace.event(GROUP, group, "output_enter", output)
    trace.event(MANAGER, manager, "workspace_group", next_group)
    trace.event(GROUP, next_group, "capabilities", 1)
    trace.event(MANAGER, manager, "workspace", workspace)
    trace.event(WORKSPACE, workspace, "name", "known workspace")
    trace.event(WORKSPACE, workspace, "state", 1)
    trace.event(WORKSPACE, workspace, "capabilities", 6)
    stable_id = trace.event(WORKSPACE, workspace, "id", "fixture-id")["op"]
    coordinates = trace.event(WORKSPACE, workspace, "coordinates", "array[4]")["op"]
    trace.event(GROUP, group, "workspace_enter", workspace)
    trace.event(MANAGER, manager, "done")
    trace.sync()

    unsupported = trace.request(GROUP, group, "create_workspace", "ignored live request")["op"]
    deactivate = trace.request(WORKSPACE, workspace, "deactivate")["op"]
    remove = trace.request(WORKSPACE, workspace, "remove")["op"]
    trace.request(MANAGER, manager, "commit")
    trace.sync()

    output_leave = trace.event(GROUP, group, "output_leave", output)["op"]
    trace.event(GROUP, next_group, "output_enter", output)
    enter = trace.event(GROUP, next_group, "workspace_enter", workspace)["op"]
    leave = trace.event(GROUP, group, "workspace_leave", workspace)["op"]
    trace.event(GROUP, group, "removed")
    trace.event(MANAGER, manager, "done")
    trace.sync()

    overlap = trace.request(GROUP, group, "create_workspace", "ignored removed request")["op"]
    trace.request(MANAGER, manager, "commit")
    trace.sync()

    trace.request(WORKSPACE, workspace, "destroy")
    trace.request(GROUP, group, "destroy")
    trace.request(GROUP, next_group, "destroy")
    trace.request(MANAGER, manager, "stop")
    trace.event(MANAGER, manager, "finished")
    trace.request(OUTPUT, output, "release", version=3)
    trace.sync()
    trace.add("disconnect")

    group_unsupported = f"{GROUP}.capabilities.ignore_unsupported"
    expected = {
        (f"{WORKSPACE}.id.assign_once", stable_id),
        (f"{WORKSPACE}.coordinates.replace", coordinates),
        (group_unsupported, unsupported),
        (f"{WORKSPACE}.deactivate.stage", deactivate),
        (f"{WORKSPACE}.remove.stage", remove),
        (f"{GROUP}.output_leave.remove", output_leave),
        (f"{GROUP}.workspace_enter.add", enter),
        (f"{GROUP}.workspace_leave.remove", leave),
        (group_unsupported, overlap),
        (f"{GROUP}.removed.ignore", overlap),
    }
    result = subprocess.run(
        [ROOT / "model/.lake/build/bin/replay", "--coverage", "--normalized", "-"],
        input="".join(json.dumps(record) + "\n" for record in trace.records),
        check=True, capture_output=True, text=True,
    ).stdout
    rows = [line.split("\t") for line in result.splitlines()]
    verdicts = [row[:4] for row in rows if row[0] == "VERDICT"]
    if verdicts != [["VERDICT", "c0", "consistent", "connection=0"]]:
        raise SystemExit(result)
    coverage = {(row[4], int(row[5])) for row in rows if row[0] == "COVERED"}
    if missing := expected - coverage:
        raise SystemExit(f"Missing expected workspace clause evidence: {sorted(missing)}")
    print(f"Verified {len(expected)} workspace clause/operation pairs with synthetic observations.")


if __name__ == "__main__":
    check_workspace()
