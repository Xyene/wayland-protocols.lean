#!/usr/bin/python3
"""Exercise the conformance checker with small, synthetic normalized traces."""

import argparse
from dataclasses import dataclass
import json
from pathlib import Path
import subprocess
import sys


MODEL = Path(__file__).resolve().parents[1] / "model"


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

    def configure_toplevel(self, capabilities="array[4]"):
        self.event("xdg_toplevel", 7, "wm_capabilities", capabilities)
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

    trace = Trace()
    trace.xdg_toplevel()
    trace.event("xdg_toplevel", 7, "configure", 0, 0, "array[0]")
    trace.event("xdg_surface", 6, "configure", 20)
    add("xdg-initial-capabilities-missing", "divergence",
        "A v5 toplevel must send capabilities before the first base configure.", trace)

    trace = Trace()
    trace.xdg_toplevel()
    trace.event("xdg_toplevel", 7, "wm_capabilities", "array[0]")
    trace.event("xdg_toplevel", 7, "configure", -1, 0, "array[0]")
    add("xdg-negative-configure-dimensions", "divergence", "Zero is legal, negative is not.", trace)

    trace = Trace()
    trace.xdg_toplevel()
    trace.configure_toplevel(capabilities="array[0]")
    trace.request("xdg_toplevel", 7, "set_fullscreen", None)
    trace.sync()
    add("xdg-empty-capabilities", "consistent", "A known empty advertisement permits ignoring fullscreen.", trace)

    trace = Trace()
    trace.xdg_toplevel()
    trace.map_toplevel()
    trace.request("wl_compositor", 3, "create_surface", 11)
    trace.request("xdg_wm_base", 4, "get_xdg_surface", 12, 11)
    trace.request("xdg_surface", 12, "get_toplevel", 13)
    trace.request("xdg_toplevel", 13, "set_parent", 7)
    trace.sync()
    trace.request("wl_surface", 11, "commit")
    trace.event("xdg_toplevel", 13, "wm_capabilities", "array[0]")
    trace.event("xdg_toplevel", 13, "configure", 0, 0, "array[0]")
    trace.event("xdg_surface", 12, "configure", 21)
    trace.sync()
    trace.bind("wl_seat", 14, 8, seat=53, **{"global": 53})
    trace.event("wl_seat", 14, "capabilities", 2, seat=53, version=8)
    trace.sync()
    trace.request("wl_seat", 14, "get_keyboard", 15, seat=53, version=8)
    trace.event("wl_keyboard", 15, "repeat_info", 25, 600, seat=53, version=8)
    trace.event("wl_keyboard", 15, "enter", 30, 5, "array[0]", seat=53, version=8)
    key = trace.event("wl_keyboard", 15, "key", 31, 0, 30, 1, seat=53, version=8)
    trace.sync()
    trace.request("xdg_toplevel", 13, "show_window_menu", 14, key["args"][0], 0, 0,
                  argument_sources=[None, trace.event_source(key), None, None])
    trace.error("xdg_surface", 12, 1)
    add("xdg-menu-fatal-before-ack", "divergence",
        "The unsupported menu request carries a visible user action and cannot fault for a missing ack.", trace)

    trace = Trace()
    trace.bind("xdg_wm_base", 4, 2)
    trace.request("xdg_wm_base", 4, "create_positioner", 5)
    trace.request("xdg_positioner", 5, "set_parent_configure", 42)
    trace.error("wl_display", 1, 1)
    add("xdg-parent-configure-v2", "consistent", "The v3 opcode on v2 gets a wire-method error.", trace)

    trace = Trace()
    trace.bind("wl_compositor", 3, 6)
    trace.request("wl_compositor", 3, "create_region", 4)
    trace.request("wl_region", 4, "destroy")
    trace.sync()
    trace.request("wl_region", 4, "add", 0, 0, 1, 1)
    trace.error("wl_display", 1, 0)
    add("region-retired-object", "consistent", "A destroyed region cannot receive a typed request.", trace)

    trace = Trace()
    trace.bind("wl_compositor", 3, 6)
    trace.request("wl_compositor", 3, "create_region", 4)
    trace.request("wl_region", 4, "subtract", 0, 0, -1, 1)
    trace.sync()
    add("region-negative-extent", "inconclusive", "Negative extents have no specified region disposition.", trace)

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

    trace = Trace()
    trace.xdg_toplevel()
    trace.configure_toplevel()
    trace.request("xdg_surface", 6, "ack_configure", 20)
    trace.request("xdg_toplevel", 7, "set_title", "queued after the fault")
    trace.sync()
    add("ack-terminal-before-fence", "divergence",
        "A completed sync rules out the duplicate ack's fatal outcome, even with requests still queued.", trace)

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

    # Enforce the error by commit without imposing a setter-time deadline.
    for outcome in ("early", "deferred", "silent", "wrong-object", "repaired"):
        trace = Trace()
        trace.xdg_toplevel()
        trace.request("xdg_toplevel", 7, "set_max_size", 32, 0)
        trace.request("wl_surface", 5, "commit")
        trace.sync()
        trace.request("xdg_toplevel", 7, "set_min_size", 64, 0)
        if outcome != "early":
            trace.sync()
            if outcome == "repaired":
                trace.request("xdg_toplevel", 7, "set_max_size", 0, 0)
            trace.request("wl_surface", 5, "commit")
        if outcome in {"silent", "repaired"}:
            trace.sync()
        elif outcome == "wrong-object":
            trace.error("xdg_surface", 6, 2)
        else:
            trace.error("xdg_toplevel", 7, 2)
        verdict = "divergence" if outcome in {"silent", "wrong-object"} else "consistent"
        add("limits-" + outcome, verdict, "A new minimum exceeds the committed maximum.", trace)

    for stale in (False, True):
        trace = Trace()
        trace.xdg_toplevel()
        trace.request("xdg_toplevel", 7, "set_min_size", 64, 0)
        trace.map_toplevel()
        trace.request("wl_surface", 5, "attach", None, 0, 0)
        trace.request("wl_surface", 5, "commit")
        trace.sync()
        trace.request("xdg_toplevel", 7, "set_max_size", 32, 0)
        trace.request("wl_surface", 5, "commit")
        if stale:
            trace.error("xdg_toplevel", 7, 2)
            add("limits-stale", "divergence", "The old minimum cannot cause invalid_size after unmap.", trace)
        else:
            trace.sync()
            add("limits-reset", "consistent", "A lower maximum is legal in the next map cycle.", trace)

    for outcome, verdict in (("clipped", "consistent"), ("miss", "divergence"),
                             ("hit", "consistent"), ("viewport", "inconclusive"),
                             ("replaced", "consistent"), ("overlap", "consistent"),
                             ("overlap-silent", "divergence")):
        trace = Trace()
        trace.xdg_toplevel()
        trace.map_toplevel()
        if outcome == "viewport":
            trace.bind("wp_viewporter", 11, 1)
            trace.request("wp_viewporter", 11, "get_viewport", 12, 5)
            trace.request("wp_viewport", 12, "set_destination", 256, 256)
        trace.request("xdg_surface", 6, "set_window_geometry", 127 if outcome == "hit" else 128, 0, 16, 16)
        if outcome == "replaced":
            trace.request("xdg_surface", 6, "set_window_geometry", 0, 0, 1, 1)
        if outcome.startswith("overlap"):
            trace.request("xdg_toplevel", 7, "set_max_size", -1, 0)
            trace.sync()  # isolate the competing faults at commit
        trace.request("wl_surface", 5, "commit")
        if outcome in {"clipped", "overlap"}:
            trace.error("xdg_surface", 6, 5)
        else:
            trace.sync()
        add("geometry-" + outcome, verdict, "Clip positive window geometry against a 128x128 buffer.", trace)

    trace = Trace()
    trace.add("skipped", client=None, sent=False, command="req", reason="skip:unknown_name")
    trace.add("skipped", client="c3", sent=False, command="bind", reason="skip:no_client")
    trace.sync()
    add("orphan-skips", "consistent", "Unsent operations cannot create additional connections.", trace)

    for case, verdict in (("observed", "divergence"), ("unknown", "consistent"),
                          ("queued", "consistent"), ("release", "divergence"),
                          ("different", "consistent"), ("legacy", "divergence")):
        trace = Trace()
        trace.bind("wl_shm", 3, 2 if case == "legacy" else 3)
        trace.request("wl_shm", 3, "create_pool", 4, None, 4096)
        trace.sync()
        if case == "queued":  # processing before advertisement remains possible
            trace.request("wl_shm_pool", 4, "create_buffer", 5, 0, 32, 32, 128, 1)
        if case == "different":
            trace.bind("wl_shm", 6, 3)
        for i in range(3):
            trace.event("wl_shm", 6 if case == "different" and i else 3, "format", i)
        if case == "release":
            trace.request("wl_shm", 3, "release")
            trace.sync()
        if case != "queued":
            trace.request("wl_shm_pool", 4, "create_buffer", 5, 0, 32, 32, 128,
                          3 if case == "unknown" else 1)
        if case == "different":
            trace.sync()
        else:
            trace.error("wl_shm_pool", 4, 0)
        add("format-" + case, verdict, "Format delivery constrains subsequent processing only.", trace)

    return controls


def run(binary, fixture, *flags):
    result = subprocess.run([str(binary), *flags, "--normalized", "-"], cwd=MODEL, input=fixture.jsonl(),
                            capture_output=True, text=True, check=False)
    verdicts = [line.split("\t")[2] if line.startswith("VERDICT\tc0\t") else "unexpected client"
                for line in result.stdout.splitlines() if line.startswith("VERDICT\t")]
    return result, verdicts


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
    for name in selected:
        fixture = controls[name]
        result, verdicts = run(binary, fixture)
        passed = result.returncode == 0 and verdicts == [fixture.verdict]
        covered, observed = run(binary, fixture, "--coverage")
        passed = passed and covered.returncode == 0 and observed == [fixture.verdict]
        if fixture.verdict == "divergence":
            # In the popup cases the *first* response after the last
            # reposition is impossible. Elsewhere it is the final observation.
            failed_at = fixture.records[-1]
            if name.startswith("reposition-"):
                last_request = max(r["op"] for r in fixture.records if r.get("name") == "reposition")
                failed_at = fixture.records[last_request + 1]
            expected = f"first-unexplained={failed_at['op']}:{failed_at['kind']}"
            for output in (result.stdout, covered.stdout):
                fields = next((line.split("\t") for line in output.splitlines()
                               if line.startswith("VERDICT\t")), [])
                passed = passed and expected in fields
                if failed_at["kind"] == "event":
                    passed = passed and f"event={failed_at['iface']}.{failed_at['name']}" in fields
                if name == "ack-terminal-before-fence":
                    causes = next((field.split("=", 1)[1] for field in fields
                                   if field.startswith("fatal-requests=")), "[]")
                    passed = passed and "event=wl_callback.done" in fields and json.loads(causes) == [{
                        "op": failed_at["op"] - 2, "request": "xdg_surface.ack_configure",
                        "clauses": ["xdg_surface.ack_configure.invalid_serial"], "fault": "xdg_surface:4",
                    }]
        reference_verdict = ""
        if args.reference:
            # Use the native exhaustive enumerator, including the same stream
            # partition as the bounded checker. lean.sh does not forward stdin.
            slow, observed = run(binary, fixture, "--reference")
            reference_verdict = "\treference=" + (','.join(observed) or "no verdict")
            passed = passed and slow.returncode == 0 and observed == [fixture.verdict]
            if slow.returncode:
                sys.stderr.write(slow.stderr)
        print(f"{'PASS' if passed else 'FAIL'}\t{name}\texpected={fixture.verdict}\t"
              f"observed={','.join(verdicts) or 'no verdict'}{reference_verdict}")
        if not passed:
            failed += 1
            sys.stdout.write(result.stdout + covered.stdout)
            sys.stderr.write(result.stderr + covered.stderr)
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
