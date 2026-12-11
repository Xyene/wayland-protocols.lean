#!/usr/bin/python3
"""Summarize archived replay coverage from the suite's tab-separated output."""
import argparse
from collections import Counter, defaultdict
from pathlib import Path
import json
import re
import subprocess
import tomllib


def parse_replay(path):
    hits = defaultdict(set)
    verdicts = Counter()
    programs = 0
    current = None
    for line in path.read_text().splitlines():
        fields = line.split("\t")
        if fields[0] == "PROGRAM":
            current = fields[1]
            programs += 1
        elif fields[0] == "VERDICT":
            verdicts[fields[2]] += 1
            if fields[2] == "inconclusive" and len(fields) > 4:
                reason = re.sub(r"^op=\d+: ", "", fields[4])
                hits["stop", reason].add(current)
        elif fields[0] == "COVERED":
            hits[fields[3], fields[4]].add(current)
    return hits, verdicts, programs


def source_text(path, revision):
    if revision:
        return subprocess.check_output(["git", "show", f"{revision}:{path}"], text=True)
    return Path(path).read_text()


def tablet_clause_inventory(source):
    interfaces = {kind: f"zwp_tablet_{kind}_v2" for kind in ("manager", "seat", "tool", "pad")}
    interfaces.update(tablet="zwp_tablet_v2", group="zwp_tablet_pad_group_v2")
    axes = {kind: f"zwp_tablet_pad_{kind}_v2" for kind in ("ring", "strip", "dial")}
    clauses = {f"{iface}.destroy.retire" for iface in (*interfaces.values(), *axes.values())}
    clauses.update(f"{iface}.set_feedback.{branch}" for iface in axes.values()
                   for branch in ("current", "stale"))
    clauses.update(f"{interfaces[kind]}.{element}.{branch}" for kind, element, branch in
                   re.findall(r'observeIf (\w+)Iface "([^"]+)" "([^"]+)"', source))
    clauses.update(f"{interfaces['group']}.event/{kind}.initial_axis" for kind in axes)
    clauses.update(f"{interfaces['tablet']}.event/{event}.initial_description"
                   for event in ("name", "id", "path", "bustype"))
    clauses.update(f"{interfaces['tool']}.event/{event}.{branch}" for event, branch in (
        ("type", "tool_type"), ("hardware_serial", "hardware_serial"), ("hardware_id_wacom", "hardware_id"),
    ))
    clauses.update(f"{interfaces['tool']}.event/capability.use_{name}"
                   for name in ("tilt", "pressure", "distance", "rotation", "slider", "wheel"))
    for kind, event in (("ring", "angle"), ("strip", "position"), ("dial", "delta")):
        iface = axes[kind]
        clauses.add(f"{iface}.event/{event}.record_value")
        if kind == "dial":
            clauses.add(f"{iface}.event/frame.close_frame")
        else:
            clauses.update(f"{iface}.{branch}" for branch in (
                "event/source.start_frame", "event/source.close_frame", "event/stop.end_interaction",
            ))
    return clauses


def xdg_foreign_clause_inventory():
    clauses = set()
    for version, export, import_ in ((1, "export", "import"), (2, "export_toplevel", "import_toplevel")):
        clauses.update(f"zxdg_{kind}_v{version}.destroy.retire"
                       for kind in ("exporter", "importer", "exported", "imported"))
        clauses.update(f"zxdg_exporter_v{version}.{export}.{branch}" for branch in ("create", "retired_role"))
        clauses.add(f"zxdg_importer_v{version}.{import_}.create")
        clauses.update(f"zxdg_imported_v{version}.set_parent_of.{branch}" for branch in (
            "invalid_surface", "unavailable", "retired_role", "cycle", "assign",
        ))
        clauses.add(f"zxdg_exported_v{version}.handle.receive")
        clauses.add(f"zxdg_imported_v{version}.destroyed.invalidate")
    return clauses


def clause_inventory(path, source):
    clauses = set(re.findall(r'^  id := "([^"]+)"', source, re.MULTILINE))
    clauses.update(re.findall(r'\(id := "([\w.]+)"\)', source))
    for match in re.findall(r'^  id := match[^\n]*\n((?:^    \|[^\n]*\n)+)', source, re.MULTILINE):
        clauses.update(re.findall(r'=> "([\w.]+)"', match))
    if path.stem == "TabletV2" and "def observationClause " in source:
        clauses.update(tablet_clause_inventory(source))
    if path.stem == "XdgForeign" and "def Revision.exportRequest " in source:
        clauses.update(xdg_foreign_clause_inventory())
    if path.stem == "XdgActivation":
        clauses.update(f"xdg_activation_token_v1.{name}.after_commit"
                       for name in re.findall(r'lateSetter "(\w+)"', source))
    return clauses


def code_inventory(revision):
    manifest = json.loads(source_text("gen/wire-manifest.json", revision))["interfaces"]
    sources = json.loads(source_text("gen/wire-sources.json", revision))["modules"]
    selected = {"wl_display"}
    files = [Path("model/Wayland/Core.lean"), Path("model/Wayland/Replay.lean")]
    for interfaces in sources.values():
        selected.update(interfaces)
    library = tomllib.loads(source_text("model/lakefile.toml", revision))["lean_lib"][0]
    for module in library["globs"]:
        if module.startswith("Wayland.Proto.") and not module.endswith("TestGen"):
            files.append(Path("model", *module.split(".")).with_suffix(".lean"))
    clauses = set()
    gaps = set()
    prefixes = {"DataDevice": "dataDevice", "Decoration": "decoration", "LayerShell": "layerShell"}
    for path in files:
        source = source_text(path, revision)
        clauses.update(clause_inventory(path, source))
        if path.stem == "XdgActivation":
            gaps.update(f"xdgActivation.{name}AfterCommit" for name in re.findall(r'lateSetter "(\w+)"', source))
        gaps.update(re.findall(r'\.gap\s*\{name := "([\w.]+)"', source))
        gaps.update(re.findall(r'\bresolveClauseFaults "([\w.]+)"', source))
        if path.stem in {"OutputManagement", "XdgForeign"}:
            gaps.update(re.findall(r'\bgap "([\w.]+)"', source))
        if path.stem in prefixes:
            gaps.update(f"{prefixes[path.stem]}.{name}"
                        for name in re.findall(r'\bgap "([\w.]+)"', source))
    codes = set()
    for interface in selected:
        for enum in manifest[interface]["enums"]:
            if enum["name"] == "error":
                codes.update(f"{interface}:{entry['value']}" for entry in enum["entries"])
    return clauses, codes, gaps


def emit_table(keys, hits, full, partial, open_error=None):
    for key in sorted(keys):
        programs = hits[full, key]
        sample = f" · [{min(programs)}]({min(programs)})" if programs else ""
        open_count = f" {len(hits[open_error, key])} |" if open_error else ""
        print(f"| `{key}` | {len(programs)} |{open_count} {len(hits[partial, key])}{sample} |")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("replay", type=Path)
    parser.add_argument("--revision", help="read the inventory from the replay's model revision")
    args = parser.parse_args()
    hits, verdicts, programs = parse_replay(args.replay)
    clauses, codes, gaps = code_inventory(args.revision)
    clauses.update(key for kind, key in hits if kind.startswith("clause-") or kind in {"effect", "event"})
    for clause in clauses:
        hits["clause", clause] = hits["clause-error", clause] | hits["effect", clause] | hits["event", clause]
    reached = sum(bool(hits["clause", clause]) for clause in clauses)
    partial = sum(bool(hits["clause-partial-error", clause] - hits["clause", clause])
                  for clause in clauses)
    open_errors = sum(bool(hits["clause-gap", clause]) for clause in clauses)
    print(f"""# Recorded protocol coverage

The sweep replayed {programs:,} inputs. It found {verdicts['consistent']:,}
consistent, {verdicts['divergence']:,} divergent and {verdicts['inconclusive']:,}
inconclusive connection prefixes.

A covered row has a processed request in at least one retained explanation
and evidence of processing. Accepted effects use a later confirmed sync.
Event clauses use accepted observed events. A matched error counts
as full when the code, interface and object
incarnation are known. The partial column counts programs with missing
error attribution and can overlap the full column. The first linked
program supplies one witness. Rows can come from the last explained prefix
of a connection whose full trace is divergent or inconclusive. Search
bounds and unsupported semantics can hide coverage.

## XML-backed clauses

{reached} of {len(clauses)} registered clause IDs have full evidence.
{partial} IDs have a partial observation in at least one additional program.
{open_errors} clause IDs have a matched mandatory error with open identity.
A zero means no retained explanation with the required evidence. It can
also reflect a recorded violation of the clause. Legacy request branches
without clause IDs are outside this denominator. The error catalog below
can expose identities that lack evidence even in those legacy rules.

| Clause | Programs with full evidence | Programs with open error identity | Partial programs and full example |
| --- | ---: | ---: | --- |""")
    emit_table(clauses, hits, "clause", "clause-partial-error", "clause-gap")
    print("""
## Error identities

This catalog includes the XML error enums of the registered wire modules.
Unused error codes and model gaps can therefore have zero evidence. A
match on one identity does not establish coverage for every guard that
can produce it.

| Error | Programs with full evidence | Partial programs and full example |
| --- | ---: | --- |""")
    codes.update(key for kind, key in hits if kind in {"error", "partial-error"})
    emit_table(codes, hits, "error", "partial-error")
    print("""
## Named XDG gaps

The XDG list comes from the model's gap constructors. An explained error
matches a mandatory-error gap. A named stop is an inconclusive checker
diagnostic. One diagnostic per connection is recorded, so this is a lower
bound on reached gaps.

| Gap | Programs with a matched error | Programs with a named stop |
| --- | ---: | ---: |""")
    xdg = source_text("model/Wayland/Proto/XdgShell.lean", args.revision)
    gap_decl = xdg.split("inductive Gap where", 1)[1].split("deriving", 1)[0]
    for name in sorted(gap_decl.replace("|", " ").split()):
        qualified = f"Wayland.XdgShell.Gap.{name}"
        print(f"| `{name}` | {len(hits['gap', qualified])} | {len(hits['stop', qualified])} |")
    print("""
## Other named request gaps

This catalog includes literal gap IDs and resolver labels. Some resolvers
accept only one fault. The protocol gap reports document further open
request and event interpretations.

| Gap | Programs with a matched error | Programs with a named stop |
| --- | ---: | ---: |""")
    gaps.update(key for kind, key in hits if kind == "gap")
    for key in sorted(gaps):
        if not key.startswith("Wayland.XdgShell.Gap."):
            print(f"| `{key}` | {len(hits['gap', key])} | {len(hits['stop', key])} |")


if __name__ == "__main__":
    main()
