#!/usr/bin/python3
"""Merge suite results in protocol order and account for evidence limits."""
import argparse
from collections import Counter
from pathlib import Path
import re
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate import ORDER, coverage_rows, groups


def program_blocks(path):
    program = None
    block = []
    failed = False
    with path.open() as stream:
        for line in stream:
            if line.startswith("PROGRAM\t"):
                if program is not None and not failed:
                    yield program, block
                program = line.split("\t")[1].strip()
                block = [line]
                failed = False
            elif line.startswith("FAILED\t"):
                failed = True
            elif program is not None and line.startswith(("VERDICT\t", "COVERED\t")):
                block.append(line)
    if program is not None and not failed:
        yield program, block


def verdicts(programs):
    for program, lines in programs.items():
        for line in lines:
            if line.startswith("VERDICT\t"):
                _, client, verdict, connection, *diagnostic = line.rstrip("\n").split("\t")
                yield (program, client, connection), (verdict, diagnostic[0] if diagnostic else "")


def cause(reason):
    if any(part in reason for part in ("width bound", "search cap", "depth bound")):
        return "search bound"
    missing = ("stderr ", "unobserved", "unproven", "unresolved", "unknownDimensions",
               "keymapContents", "missing evidence", "evidence", "unconfirmed",
               "unmatched event source", "delivery timing", "ambiguous")
    if any(fragment.lower() in reason.lower() for fragment in missing):
        return "missing evidence"
    return "unsupported or XML-open"


def reason_counts(prefixes):
    result = Counter()
    for verdict, reason in prefixes.values():
        if verdict == "inconclusive":
            reason = re.sub(r"^op=\d+: ", "", reason)
            reason = re.sub(r"(object=|#)\d+", r"\1ID", reason)
            result[cause(reason), reason] += 1
    return result


def render(programs, artifact):
    with artifact.open("w") as stream:
        for block in programs.values():
            stream.writelines(block)


def coverage(artifact, path):
    result = subprocess.check_output(
        [sys.executable, "-I", "replay-work/coverage-report.py", str(artifact)], text=True)
    path.write_text(result)


def update_rows(target, incoming):
    """Add evidence from retries and replace inconclusive verdicts per connection."""
    for program, lines in incoming.items():
        first = target.get(program)
        if not first:
            continue
        retry = {}
        for line in lines[1:]:
            if line.startswith("VERDICT\t"):
                _, client, _, connection, *_ = line.split("\t", 4)
                retry[client, connection.strip()] = line
        merged = [first[0]]
        for line in first[1:]:
            if line.startswith("VERDICT\t"):
                _, client, verdict, connection, *_ = line.split("\t", 4)
                if verdict == "inconclusive":
                    line = retry.get((client, connection.strip()), line)
            merged.append(line)
        unique = set(merged)
        merged.extend(line for line in lines[1:] if line.startswith("COVERED\t") and line not in unique)
        target[program] = merged


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--baseline", type=Path, default=Path("runs/phase3-final.tsv"))
    parser.add_argument("--archive", type=Path, required=True)
    parser.add_argument("--root", type=Path, default=Path("runs/phase4"))
    parser.add_argument("--retry", type=Path)
    parser.add_argument("--refresh", action="append", type=Path, default=[])
    parser.add_argument("--generated", type=Path, help="complete replay of the generated suite")
    parser.add_argument("--coverage", type=Path, default=Path("coverage.md"))
    args = parser.parse_args()
    root = args.root
    before = dict(verdicts(dict(program_blocks(args.baseline))))
    archived = dict(program_blocks(args.archive))
    for refresh in args.refresh:
        archived.update(program_blocks(refresh))
    if args.retry:
        update_rows(archived, dict(program_blocks(args.retry)))
    after = dict(verdicts(archived))
    with (root / "inconclusive.tsv").open("w") as stream:
        for stage, prefixes in (("phase3", before), ("phase4 archive", after)):
            for (category, reason), count in reason_counts(prefixes).most_common():
                print(stage, category, count, reason, sep="\t", file=stream)
    with (root / "archive-changes.tsv").open("w") as stream:
        for key, old in before.items():
            if key in after and old != after[key] and (
                    old[0] != after[key][0] or old[0] == "inconclusive"):
                print(*key, *old, *after[key], sep="\t", file=stream)
    if args.generated:
        generated = dict(program_blocks(args.generated))
        solved = {}
    else:
        generated = {}
        solved = dict(program_blocks(root / "solver-replay.tsv"))
    final = root / "combined.tsv"
    owners = groups()
    with (root / "milestones.tsv").open("w") as stream:
        for protocol in ORDER:
            prefix = f"generated/{protocol}/"
            if args.generated:
                selected = {p: block for p, block in generated.items() if p.startswith(prefix)}
            else:
                replay_path = root / protocol / "replay.tsv"
                selected = dict(program_blocks(replay_path)) if replay_path.is_file() else {}
                selected.update((p, block) for p, block in solved.items() if p.startswith(prefix))
            selected = {p: block for p, block in selected.items() if Path(p).is_file()}
            archived.update(selected)
            render(archived, final)
            milestone = root / protocol / "coverage.md"
            milestone.parent.mkdir(parents=True, exist_ok=True)
            coverage(final, milestone)
            count = Counter(owners.get(clause.partition(".")[0], "other")
                            for clause, row in coverage_rows(milestone) if row[0])
            print(protocol, len(selected), count[protocol], sum(count.values()), sep="\t", file=stream)
    render(archived, final)
    coverage(final, args.coverage)


if __name__ == "__main__":
    main()
