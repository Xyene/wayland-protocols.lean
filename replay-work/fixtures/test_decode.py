"""Golden checks for the evidence consumed by the replay checker."""

import json
from pathlib import Path
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "replay-work"))

from decode import decode


class TraceEvidence(unittest.TestCase):
    def synthetic(self, ops, captured, *, first=0, last=None, footer=True,
                  interfaces=frozenset(), prefix=(), **result_fields):
        if last is None:
            last = len(ops) - 1
        lines = list(prefix)
        for i in range(first, last + 1):
            verb = ops[i].split()[0]
            lines.append(f"[{i}] line {i + 1}: {verb}")
            lines.extend(captured.get(i, []))
        if footer:
            lines.append("result: {}")
        result = {
            "ops_total": len(ops),
            "ops_executed": len(ops),
            "events_received": sum(line.startswith("  [ev ") for line in lines),
            "skipped": [],
            **result_fields,
        }
        with tempfile.TemporaryDirectory(prefix="evidence-fixture-", dir=ROOT / "runs") as tmp:
            rundir = Path(tmp)
            program = rundir / "fixture.wlfz"
            program.write_text("\n".join(ops) + "\n", encoding="utf-8")
            (rundir / "repro.log").write_text(json.dumps({
                "client": [{"program": program.name, "stderr": "\n".join(lines), "result": result}]
            }), encoding="utf-8")
            return decode(program, rundir, interfaces)

    def test_sent_skipped_causal_and_fatal_error(self):
        directory = ROOT / "runs/pilot/targeted/ack-twice"
        records = decode(ROOT / "targeted/ack-twice.wlfz", directory)
        acks = [r for r in records if r.get("name") == "ack_configure"]
        self.assertEqual(len(acks), 2)
        first, duplicate = acks
        self.assertTrue(first["sent"])
        self.assertEqual(first["known"]["args"], [True])
        self.assertEqual(first["args"], duplicate["args"])
        origin, = first["argument_sources"]
        self.assertEqual(origin, duplicate["argument_sources"][0])
        event = next(r for r in records if r.get("trace_row") == origin["trace_row"])
        self.assertEqual((event["kind"], event["name"], event["args"]), ("event", "configure", first["args"]))
        self.assertLess(event["trace_row"], first["trace_row"])
        self.assertLess(first["source_line"], duplicate["source_line"])
        self.assertEqual((first["connection"], event["connection"]), (0, 0))
        error, = [r for r in records if r["kind"] == "error"]
        self.assertEqual((error["iface"], error["code"], error["wire"]), ("xdg_wm_base", 4, 4))
        self.assertEqual(error["known"], {"id": True, "iface": True, "wire": True, "code": True})
        skip, = [r for r in records if r["kind"] == "skipped"]
        self.assertEqual((skip["reason"], skip["sent"]), ("skip:conn_dead", False))
        self.assertFalse(any(r["kind"] == "sync" and r["op"] >= error["op"] for r in records))

    def test_literal_null_and_unavailable_serial(self):
        records = self.synthetic([
            "connect c0",
            "bind c0 comp wl_compositor 1",
            "bind c0 wm xdg_wm_base 1",
            "req comp.create_surface new:s",
            "req wm.get_xdg_surface new:base o:s",
            "req s.attach o:null i:0 i:0",
            "req base.ack_configure u:$serial",
            "roundtrip c0",
        ], {}, first=5, degraded=[6])
        absent = next(r for r in records if r.get("name") == "attach")
        self.assertEqual((absent["kind"], absent["args"][0], absent["known"]["args"][0]),
                         ("request", None, True))
        unknown = next(r for r in records if r.get("name") == "ack_configure")
        self.assertEqual((unknown["kind"], unknown["args"][0], unknown["known"]["args"][0]),
                         ("opaque", None, False))
        prefix = next(r for r in records if r.get("boundary") == "prefix")
        self.assertFalse(prefix["capture_complete"])
        sync, = [r for r in records if r["kind"] == "sync"]
        self.assertTrue(sync["processing_confirmed"])
        self.assertFalse(sync["capture_complete"])

    def test_cut_in_connect_is_local_and_does_not_guess_slots(self):
        records = self.synthetic([
            "connect c1", "connect c0", "bind c0 s wl_seat@0 9", "roundtrip c0",
            "bind c0 t wl_seat@1 9",
        ], {2: ["    bound wl_seat v6 as s#3"], 4: ["    bound wl_seat v9 as t#4"]},
            first=2, prefix=['er", 1)', '  [ev c0] wl_registry#2.global(56, "wl_seat", 9)'],
            interfaces={"wl_registry"})
        self.assertEqual([(r["client"], r["boundary"]) for r in records if "boundary" in r],
                         [("c1", "prefix"), ("c0", "registry")])
        self.assertEqual([r["op"] for r in records if r["kind"] == "opaque" and r["client"] == "c0"], [4])
        seat = next(r for r in records if r["kind"] == "bind")
        self.assertEqual((seat["seat"], seat["global"], seat["advertised_version"]), (None, None, None))
        self.assertEqual((seat["wire"], seat["version"], seat["trace_row"]), (3, 6, 4))
        sync, = [r for r in records if r["kind"] == "sync"]
        self.assertTrue(sync["processing_confirmed"])
        self.assertFalse(sync["capture_complete"])

    def test_recovery_requires_this_connect_and_its_own_globals(self):
        global_row = '  [ev c0] wl_registry#2.global(55, "wl_output", 4)'
        for first, prefix in [(2, [global_row]), (1, [global_row.replace("c0", "c1")]),
                              (1, [global_row, "registry roundtrip timed out"]),
                              (1, [global_row, "  [ev c0] wl_registry#2.global_remove(55)"]),
                              (1, ['ut", 4)'])]:
            with self.subTest(prefix=prefix, first=first):
                records = self.synthetic(["connect c0", "roundtrip c0", "roundtrip c0"], {},
                                         first=first, prefix=prefix)
                self.assertTrue(any(r.get("boundary") == "prefix" for r in records))

    def test_cut_registry_stops_at_dependent_evidence(self):
        for iface, logged in [("wl_fixes", True), ("ext_transient_seat_manager_v1", True),
                              ("wl_compositor", False), ("wl_output", True)]:
            with self.subTest(iface=iface):
                records = self.synthetic(["connect c0", f"bind c0 x {iface} 1", "roundtrip c0"], {
                    1: [f"    bound {iface} v1 as x#3"] if logged else [],
                    2: ["  [ev c0] wl_registry#2.global_remove(55)"],
                }, first=1, prefix=['  [ev c0] wl_registry#2.global(55, "wl_output", 4)'])
                blocked = next(r for r in records if r["kind"] == "opaque")
                self.assertEqual(blocked["op"], 2 if iface == "wl_output" else 1)

    def test_explicit_bind_after_registry_cut_requires_matching_advertisement(self):
        for key, iface, expected in [(43, "wl_compositor", "opaque"),
                                     (55, "wl_compositor", "opaque"),
                                     (55, "wl_output", "bind")]:
            with self.subTest(key=key, iface=iface):
                records = self.synthetic([
                    "connect c0", f"req c0_registry.bind u:{key} new:x:{iface}:1", "roundtrip c0",
                ], {}, first=1, interfaces={"wl_output", "wl_compositor"},
                    prefix=['  [ev c0] wl_registry#2.global(55, "wl_output", 4)'])
                bind, = [r for r in records if r["op"] == 1]
                self.assertEqual(bind["kind"], expected)
                if expected == "bind":
                    self.assertEqual((bind["global"], bind["advertised_version"]), (55, 4))
                else:
                    self.assertIn("no matching registry advertisement", bind["reason"])
                self.assertTrue(next(r for r in records if r["kind"] == "sync")["processing_confirmed"])

    def test_reused_wire_preserves_delivery_and_retirement(self):
        records = self.synthetic([
            "connect c0",
            "bind c0 comp wl_compositor 6",
            "req comp.create_surface new:old",
            "req old.destroy",
            "roundtrip c0",
            "req comp.create_surface new:other",
            "req comp.create_surface new:recent",
            "roundtrip c0",
        ], {
            1: ["    bound wl_compositor v6 as comp#3"],
            4: ["  [ev c0] wl_surface#4.preferred_buffer_scale(1)",
                "  [ev c0] wl_display#1.delete_id(4)"],
            7: ["  [ev c0] wl_surface#4.preferred_buffer_scale(2)"],
        })
        destroy = next(r for r in records if r.get("name") == "destroy")
        retired, reclaim, live = [r for r in records if r["kind"] == "event"]
        self.assertEqual(retired["wire"], live["wire"])
        self.assertEqual(retired["id"], destroy["id"])
        self.assertNotEqual(retired["id"], live["id"])
        self.assertTrue(retired["destroyed"])
        self.assertFalse(live["destroyed"])
        self.assertEqual(retired["order"], live["order"])
        self.assertEqual(live["order"], "delivery")
        self.assertLess(destroy["trace_row"], retired["trace_row"])
        self.assertEqual((reclaim["name"], reclaim["args"]), ("delete_id", [retired["wire"]]))
        self.assertLess(retired["trace_row"], reclaim["trace_row"])
        self.assertLess(reclaim["trace_row"], live["trace_row"])

    def test_reused_feedback_wire_after_terminal_event(self):
        records = self.synthetic([
            "connect c0",
            "bind c0 comp wl_compositor 6",
            "bind c0 pres wp_presentation 2",
            "req comp.create_surface new:pending",
            "req pres.feedback o:pending new:first",
            "req pending.destroy",
            "roundtrip c0",
            "req comp.create_surface new:submitted",
            "req pres.feedback o:submitted new:second",
            "req submitted.commit",
            "req submitted.destroy",
            "roundtrip c0",
        ], {
            1: ["    bound wl_compositor v6 as comp#3"],
            2: ["    bound wp_presentation v2 as pres#4"],
            6: ["  [ev c0] wp_presentation_feedback#6.discarded()"],
            11: ["  [ev c0] wp_presentation_feedback#6.discarded()"],
        }, interfaces=frozenset({"wp_presentation", "wp_presentation_feedback"}))
        constructors = [r for r in records if r.get("name") == "feedback"]
        first, second = [r for r in records if r.get("name") == "discarded"]
        self.assertTrue(all(r["kind"] == "event" and not r["destroyed"] for r in (first, second)))
        self.assertEqual((first["wire"], second["wire"]), (6, 6))
        self.assertNotEqual(first["id"], second["id"])
        self.assertEqual([first["id"], second["id"]], [r["args"][1] for r in constructors])

    def test_unavailable_error_recipient_keeps_known_code(self):
        directory = ROOT / "runs/pilot/targeted/live-core-role"
        records = decode(ROOT / "targeted/live-core-role.wlfz", directory)
        error, = [r for r in records if r["kind"] == "error"]
        self.assertEqual((error["id"], error["iface"], error["code"]), (None, "?", 4))
        self.assertEqual(error["known"], {"id": False, "iface": False, "wire": False, "code": True})
        self.assertTrue(error["destroyed"])

    def test_uncaptured_suffix_does_not_confirm_roundtrip(self):
        records = self.synthetic(["connect c0", "roundtrip c0", "roundtrip c0"],
                                 {}, last=1, footer=False)
        self.assertFalse(any(r["kind"] == "sync" for r in records))
        self.assertTrue(any(r.get("boundary") == "suffix" for r in records))

    def test_failed_roundtrip_has_no_barrier(self):
        records = self.synthetic(["connect c0", "roundtrip c0"], {
            1: ["    !! c0 stuck waiting for roundtrip", "    -> skip:rt_timeout"]
        }, ops_executed=1, skipped=[[1, "skip:rt_timeout"]],
            client_dead=[{"client": "c0", "op_index": 1, "error": "stuck"}])
        skip, = [r for r in records if r["kind"] == "skipped"]
        self.assertIsNone(skip["sent"])
        self.assertFalse(any(r["kind"] == "sync" for r in records))
        self.assertTrue(any(r["kind"] == "opaque" for r in records))

    def test_unprojected_request_and_environment_attempt_are_distinct(self):
        records = self.synthetic([
            "connect c0",
            "bind c0 shm wl_shm 1",
            "req shm.create_pool new:pool h:shm u:4096",
            "ctl workspace 2",
        ], {1: ["    bound wl_shm v1 as shm#3"]}, ctl_failed=[3])
        bind, request = [r for r in records if r["kind"] == "unprojected"]
        self.assertTrue(bind["sent"] and request["sent"])
        self.assertEqual((request["command"], request["name"], request["known"]["args"]),
                         ("req", "create_pool", [True, False, True]))
        environment, = [r for r in records if r["kind"] == "environment"]
        self.assertIsNone(environment["client"])
        self.assertTrue(environment["reported_failure"])


if __name__ == "__main__":
    unittest.main()
