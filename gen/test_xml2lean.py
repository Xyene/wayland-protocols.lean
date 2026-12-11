import copy
import json
import unittest
import xml.etree.ElementTree as ET

from xml2lean import PROTOCOLS, SOURCES, collect, drift, interface_schema, lean_text


FIXTURE = """<interface name="demo" version="2">
  <description>Summary of the interface.</description>
  <request name="stop" type="destructor" since="2">
    <description>The request is terminal.</description>
    <arg name="mode" type="uint" enum="mode"/>
  </request>
  <request name="setup">
    <arg name="peer" type="object" interface="demo" allow-null="true"/>
  </request>
  <enum name="mode" bitfield="true"><entry name="one" value="0x1"/></enum>
</interface>"""


class WireSchemaTest(unittest.TestCase):
    def test_schema_and_lean_share_wire_fields(self):
        node = ET.fromstring(FIXTURE)
        schema = interface_schema(node, "demo.xml")
        self.assertEqual(schema["version"], 2)
        self.assertEqual(schema["requests"][0]["opcode"], 0)
        self.assertEqual(schema["requests"][0]["since"], 2)
        self.assertTrue(schema["requests"][0]["destructor"])
        self.assertEqual(schema["requests"][0]["args"][0]["enum"], "mode")
        self.assertTrue(schema["requests"][1]["args"][0]["nullable"])
        lean = lean_text({"demo": schema})
        self.assertIn('⟨"stop", 0, 2, true, [⟨"mode", "uint", none, (some "mode"), false⟩]⟩', lean)
        self.assertIn('⟨"setup", 1, 1, false, [⟨"peer", "object", (some "demo"), none, true⟩]⟩', lean)

    def test_mutated_schema_identifies_both_changed_anchors(self):
        node = ET.fromstring(FIXTURE)
        before = {"interfaces": {"demo": interface_schema(node, "demo.xml")}}
        stop, setup = node.findall("request")
        stop.set("since", "1")
        stop.attrib.pop("type")
        node.remove(setup)
        node.insert(0, setup)
        after = {"interfaces": {"demo": interface_schema(node, "demo.xml")}}
        self.assertEqual(list(drift(before, after)), [
            "wire changed demo.xml::demo/request/setup",
            "wire changed demo.xml::demo/request/stop",
        ])
        self.assertIn('⟨"stop", 1, 1, false, ', lean_text(after["interfaces"]))

    def test_prose_drift_ignores_formatting_and_reports_changed_text(self):
        node = ET.fromstring(FIXTURE)
        before = {"interfaces": {"demo": interface_schema(node, "demo.xml")}}
        formatted = ET.fromstring(FIXTURE.replace("request is", "request\n    is"))
        after_formatting = {"interfaces": {"demo": interface_schema(formatted, "demo.xml")}}
        self.assertEqual(list(drift(before, after_formatting)), [])
        changed = copy.deepcopy(node)
        changed.find("./request/description").text = "The request is nonterminal."
        after_change = {"interfaces": {"demo": interface_schema(changed, "demo.xml")}}
        self.assertEqual(list(drift(before, after_change)), ["prose changed demo.xml::demo/request/stop"])

    def test_xdg_shell_selection_is_explicit(self):
        config = json.loads(SOURCES.read_text(encoding="utf-8"))
        stable = "wayland-protocols/stable/xdg-shell/xdg-shell.xml"
        legacy = "wayland-protocols/unstable/xdg-shell/xdg-shell-unstable-v5.xml"
        paths = [PROTOCOLS / stable, PROTOCOLS / legacy]
        with self.assertRaisesRegex(ValueError, "multiple definitions"):
            collect(paths)
        default = collect(paths, preferred=config["preferred_xml"])
        fallback = collect(paths, preferred=config["preferred_xml"], overrides=[legacy])
        self.assertEqual(default["interfaces"]["xdg_surface"]["xml"], stable)
        self.assertEqual(fallback["interfaces"]["xdg_surface"]["xml"], legacy)
        self.assertNotEqual(default["interfaces"]["xdg_popup"]["requests"],
                            fallback["interfaces"]["xdg_popup"]["requests"])
