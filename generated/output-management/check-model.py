#!/usr/bin/python3
"""Check modeled alternatives using recorded setup and synthetic target outcomes."""

import json
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
PROGRAMS = Path("generated/output-management")
RUNS = ROOT / "runs/phase4/output-management"
REPLAY = ROOT / "model/.lake/build/bin/replay"
CONFIGURATION = "zwlr_output_configuration_v1"
HEAD = "zwlr_output_configuration_head_v1"
sys.path.insert(0, str(ROOT / "replay-work"))
from decode import decode


def setup(name, interfaces):
    program = PROGRAMS / (name + ".wlfz")
    annotations = (ROOT / program).read_text().splitlines()
    marker = "# Target operation: "
    target = next(int(line.removeprefix(marker)) for line in annotations if line.startswith(marker))
    return target, decode(ROOT / program, RUNS / program.with_suffix(""), interfaces)


def check(records, name, expected):
    normalized = "".join(json.dumps(row) + "\n" for row in records)
    output = subprocess.check_output(
        [REPLAY, "--coverage", "--normalized", "-"], text=True, input=normalized
    )
    verdicts = [line.split("\t")[2] for line in output.splitlines() if line.startswith("VERDICT\t")]
    coverage = {tuple(line.split("\t")[3:5]) for line in output.splitlines()
                if line.startswith("COVERED\t")}
    if verdicts != ["consistent"] or not expected <= coverage:
        raise AssertionError(f"{name}: {verdicts}, missing rows {expected - coverage}")
    (RUNS / (name + ".model.jsonl")).write_text(normalized)
    print(name, "consistent", *sorted(clause for _, clause in expected), sep="\t")


def replace_with_error(target, records, code):
    request = next(row for row in records if row["op"] == target and row["kind"] == "request")
    expected = dict(kind="error", client=request["client"], connection=request["connection"],
                    op=target + 1, id=request["id"], iface=request["iface"], code=code,
                    destroyed=False, known=dict(id=True, iface=True, code=True))
    return [row for row in records if row["op"] <= target] + [expected]


def main():
    interfaces = frozenset(subprocess.check_output([REPLAY, "--interfaces"], text=True).splitlines())
    already_set = HEAD + ".set.already_set"
    invalid_mode = HEAD + ".set_mode.invalid_mode"
    for program, code, clause in ((already_set, 1, already_set), (invalid_mode, 2, invalid_mode)):
        target, records = setup(program, interfaces)
        check(replace_with_error(target, records, code), program, {("clause-error", clause)})

    target, records = setup("overlap-repeat-foreign-mode", interfaces)
    for code in (1, 2):
        check(replace_with_error(target, records, code), f"overlap-repeat-foreign-mode-{code}",
              {("clause-gap", already_set), ("clause-gap", invalid_mode)})

    target, records = setup(CONFIGURATION + ".failed", interfaces)
    replies = [row for row in records if row["op"] == target + 1 and row["kind"] == "event"
               and row["iface"] == CONFIGURATION and row["name"] == "succeeded"]
    if len(replies) != 1:
        raise AssertionError("missing recorded successful reply to the sole-head validation")
    records = [dict(row, name="failed") if row is replies[0] else row for row in records]
    check(records, CONFIGURATION + ".failed", {("event", CONFIGURATION + ".failed")})


if __name__ == "__main__":
    main()
