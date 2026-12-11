#!/usr/bin/python3
"""Exercise the conformance checker with small, synthetic normalized traces."""

import argparse
from dataclasses import dataclass
import json
from pathlib import Path
import subprocess
import sys


MODEL = Path(__file__).resolve().parents[1] / "model"
REFERENCE = MODEL.parent / "replay-work/checker-fixtures/Reference.lean"
LEAN = MODEL.parents[2] / "tools/lean.sh"


class Trace:
    def __init__(self):
        self.records = []
        self.add("connect")

    def add(self, kind, **fields):
        row = len(self.records)
        record = {"kind": kind, "client": "c0", "connection": 0, "op": row, **fields}
        if kind in {"bind", "request", "unprojected"}:
            record.update(direction="client", sent=True, source_line=row + 3)
        elif kind in {"event", "error"}:
            record.update(direction="server", trace_row=row + 1, order="delivery")
        else:
            record["direction"] = "harness"
        self.records.append(record)
        return record

    def object(self, kind, interface, object_id, **fields):
        return self.add(kind, id=object_id, wire=object_id, iface=interface,
                        known={"id": True, "wire": True, "iface": True,
                               "args": [True] * len(fields.get("args", []))}, **fields)

    def bind(self, interface, object_id, version, *, projected=True, **fields):
        kind = "bind" if projected else "unprojected"
        if not projected:
            fields["command"] = "bind"
        self.object(kind, interface, object_id, version=version, **fields)

    def request(self, interface, object_id, name, *args, kind="request", **fields):
        if kind == "unprojected":
            fields["command"] = "req"
        return self.object(kind, interface, object_id, name=name, args=list(args),
                           destructor=name in {"destroy", "release"}, **fields)

    def event(self, interface, object_id, name, *args, **fields):
        return self.object("event", interface, object_id, name=name, args=list(args), **fields)

    def sync(self):
        self.add("sync", processing_confirmed=True, capture_complete=True)

    def xdg_toplevel(self):
        self.bind("wl_compositor", 3, 6)
        self.bind("xdg_wm_base", 4, 5)
        self.request("wl_compositor", 3, "create_surface", 5)
        self.request("xdg_wm_base", 4, "get_xdg_surface", 6, 5)
        self.request("xdg_surface", 6, "get_toplevel", 7)
        self.request("wl_surface", 5, "commit")

    def configure_toplevel(self):
        self.event("xdg_toplevel", 7, "configure", 0, 0, "array[0]")
        configured = self.event("xdg_surface", 6, "configure", 20)
        self.sync()
        self.ack(configured)

    def event_source(self, event, argument=0):
        source = {key: event[key] for key in ("trace_row", "op", "id", "iface", "name")}
        return {**source, "argument": argument}

    def ack(self, configure):
        self.request("xdg_surface", configure["id"], "ack_configure", configure["args"][0],
                     argument_sources=[self.event_source(configure)])

    def map_toplevel(self):
        self.configure_toplevel()
        self.bind("wl_shm", 8, 1, projected=False)
        self.request("wl_shm", 8, "create_pool", 9, None, 65536, kind="unprojected")
        self.request("wl_shm_pool", 9, "create_buffer", 10, 0, 128, 128, 512, 1)
        self.request("wl_surface", 5, "attach", 10, 0, 0)
        self.request("wl_surface", 5, "commit")
        self.sync()

    def popup(self):
        self.request("xdg_wm_base", 4, "create_positioner", 11)
        self.request("xdg_positioner", 11, "set_size", 128, 128)
        self.request("xdg_positioner", 11, "set_anchor_rect", 0, 0, 1, 1)
        self.request("wl_compositor", 3, "create_surface", 12)
        self.request("xdg_wm_base", 4, "get_xdg_surface", 13, 12)
        self.request("xdg_surface", 13, "get_popup", 14, 6, 11)

    def map_popup(self):
        self.request("wl_surface", 12, "commit")
        self.event("xdg_popup", 14, "configure", 0, 0, 128, 128)
        configured = self.event("xdg_surface", 13, "configure", 21)
        self.sync()
        self.ack(configured)
        self.request("wl_surface", 12, "attach", 10, 0, 0)
        self.request("wl_surface", 12, "commit")
        self.sync()

    def reposition(self, token):
        self.request("xdg_popup", 14, "reposition", 11, token)

    def response(self, token, serial):
        self.event("xdg_popup", 14, "repositioned", token)
        self.event("xdg_popup", 14, "configure", 0, 0, 128, 128)
        self.event("xdg_surface", 13, "configure", serial)

    def grab_popup(self):
        self.bind("wl_seat", 15, 8, seat=53, **{"global": 53})
        self.event("wl_seat", 15, "capabilities", 2, seat=53, version=8)
        self.request("wl_seat", 15, "get_keyboard", 16, seat=53, version=8)
        self.event("wl_keyboard", 16, "repeat_info", 25, 600, seat=53, version=8)
        self.event("wl_keyboard", 16, "enter", 30, 5, "array[0]", seat=53, version=8)
        key = self.event("wl_keyboard", 16, "key", 31, 0, 30, 1, seat=53, version=8)
        self.sync()
        self.request("xdg_popup", 14, "grab", 15, key["args"][0],
                     argument_sources=[None, self.event_source(key)])

    def error(self, interface, object_id, code):
        self.add("error", iface=interface or "?", id=object_id, wire=object_id or 0, code=code,
                 terminal=True, destroyed=interface is None and object_id is None,
                 known={"id": object_id is not None, "wire": object_id is not None,
                        "iface": interface is not None, "code": True})


@dataclass
class Fixture:
    verdict: str
    description: str
    records: list[dict]

    def jsonl(self):
        return "".join(json.dumps(record, separators=(",", ":")) + "\n" for record in self.records)


def fixtures():
    controls = {}

    def add(name, verdict, description, trace):
        controls[name] = Fixture(verdict, description, trace.records)

    def mapped_popup():
        trace = Trace()
        trace.xdg_toplevel()
        trace.map_toplevel()
        trace.popup()
        trace.map_popup()
        return trace

    for name, verdict, description, tokens in (
        ("reposition-coalesced", "consistent", "The compositor replies only to the final token.", (12,)),
        ("reposition-both", "consistent", "Both complete response sequences arrive.", (11, 12)),
        ("reposition-unrequested-token", "divergence", "The observed token was never sent.", (13,)),
    ):
        trace = mapped_popup()
        trace.reposition(11)
        trace.reposition(12)
        for serial, token in enumerate(tokens, 22):
            trace.response(token, serial)
        trace.sync()
        add(name, verdict, description, trace)

    trace = mapped_popup()
    trace.reposition(12)
    trace.event("xdg_popup", 14, "configure", 0, 0, 128, 128)
    trace.event("xdg_surface", 13, "configure", 22)
    trace.event("xdg_popup", 14, "repositioned", 12)
    trace.sync()
    add("reposition-wrong-order", "divergence",
        "A nonreactive popup's new configure sequence precedes its reposition token.", trace)

    trace = Trace()
    trace.xdg_toplevel()
    trace.configure_toplevel()
    trace.popup()
    trace.request("wl_surface", 12, "commit")
    trace.sync()
    trace.sync()
    add("configure-still-pending", "consistent",
        "The prefix leaves the initial popup configure pending through two completed barriers.", trace)

    for outcome in ("deny", "map", "later-dismissal"):
        trace = Trace()
        trace.xdg_toplevel()
        trace.map_toplevel()
        trace.popup()
        trace.grab_popup()
        if outcome == "deny":
            trace.event("xdg_popup", 14, "popup_done")
        trace.sync()
        if outcome != "deny":
            trace.map_popup()
            if outcome == "later-dismissal":
                trace.event("xdg_popup", 14, "popup_done")
            trace.sync()
        add(f"grab-{outcome}", "consistent",
            "A grab uses the captured press serial. The reply must admit a legal explanation.", trace)

    for name, interface, object_id, verdict, description in (
        ("ack-expected-error", "xdg_surface", 6, "consistent", "The duplicate ack gets xdg_surface:4."),
        ("ack-wrong-interface", "xdg_wm_base", 4, "divergence",
         "The duplicate ack gets the same numeric code on the wrong interface."),
        ("ack-wrong-object", "xdg_surface", 13, "divergence",
         "The duplicate ack gets the same code and interface on a different live incarnation."),
        ("ack-unknown-error-receiver", None, None, "consistent",
         "Only the error code is observed, and that code is compatible with the expected fault."),
    ):
        trace = Trace()
        trace.xdg_toplevel()
        trace.configure_toplevel()
        if name == "ack-wrong-object":
            trace.popup()
        trace.request("xdg_surface", 6, "ack_configure", 20)
        trace.error(interface, object_id, 4)
        add(name, verdict, description, trace)

    trace = Trace()
    trace.xdg_toplevel()
    trace.configure_toplevel()
    trace.request("xdg_surface", 6, "ack_configure", 20)
    trace.sync()
    add("ack-followed-by-confirmed-barrier", "divergence",
        "The connection completes a barrier issued after a provably fatal duplicate ack.", trace)

    trace = Trace()
    trace.xdg_toplevel()
    trace.configure_toplevel()
    trace.add("skipped", command="req", reason="fixture request did not go out", sent=False,
              target="tx.ack_configure")
    trace.sync()
    add("ack-skipped", "consistent", "The skipped duplicate ack never reaches the compositor.", trace)

    trace = Trace()
    trace.xdg_toplevel()
    trace.add("opaque", category="trace", capture_complete=False,
              reason="trace truncated before the initial configure")
    trace.request("xdg_surface", 6, "ack_configure", 20)
    trace.sync()
    add("configure-capture-truncated", "inconclusive",
        "A lost configure could have authorized the ack serial.", trace)

    return controls


def run(binary, fixture):
    result = subprocess.run([str(binary), "--normalized", "-"], cwd=MODEL, input=fixture.jsonl(),
                            capture_output=True, text=True, check=False)
    verdicts = [line.split("\t")[2] for line in result.stdout.splitlines()
                if line.startswith("VERDICT\tc0\t")]
    return result, verdicts


def reference(controls, selected):
    payload = "".join(
        json.dumps({"name": name, "records": controls[name].records}, separators=(",", ":")) + "\n"
        for name in selected
    )
    result = subprocess.run([str(LEAN), "jobs/lean-xdg/model", "lake", "env", "lean",
                             "--run", str(REFERENCE)], cwd=MODEL, input=payload,
                            capture_output=True, text=True, check=False)
    if result.returncode != 0:
        sys.stdout.write(result.stdout)
        sys.stderr.write(result.stderr)
        return {}
    return {name: verdict for name, verdict in
            (line.split("\t")[1:3] for line in result.stdout.splitlines()
             if line.startswith("REFERENCE\t"))}


def main():
    controls = fixtures()
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--replay", type=Path, default=MODEL / ".lake/build/bin/replay")
    parser.add_argument("--emit", choices=controls, help="write one fixture to standard output")
    parser.add_argument("--list", action="store_true", help="list the fixtures and expected verdicts")
    parser.add_argument("--reference", action="store_true", help="compare the slow Lean enumerator")
    parser.add_argument("fixtures", metavar="FIXTURE", nargs="*")
    args = parser.parse_args()
    if args.emit:
        sys.stdout.write(controls[args.emit].jsonl())
        return 0
    if args.list:
        for name, fixture in controls.items():
            print(f"{name}\t{fixture.verdict}\t{fixture.description}")
        return 0
    for name in args.fixtures:
        if name not in controls:
            parser.error(f"unknown fixture {name!r}")
    binary = args.replay.resolve()
    if not binary.is_file():
        parser.error(f"replay executable does not exist: {binary}")
    failed = 0
    selected = args.fixtures or controls
    slow = reference(controls, selected) if args.reference else {}
    for name in selected:
        fixture = controls[name]
        result, verdicts = run(binary, fixture)
        passed = result.returncode == 0 and verdicts == [fixture.verdict]
        reference_verdict = ""
        if args.reference:
            reference_verdict = "\treference=" + slow.get(name, "no verdict")
            passed = passed and slow.get(name) == fixture.verdict
        print(f"{'PASS' if passed else 'FAIL'}\t{name}\texpected={fixture.verdict}\t"
              f"observed={','.join(verdicts) or 'no verdict'}{reference_verdict}")
        if not passed:
            failed += 1
            sys.stdout.write(result.stdout)
            sys.stderr.write(result.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
