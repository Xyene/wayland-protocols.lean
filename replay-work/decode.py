#!/usr/bin/python3
"""Normalize one wlfz program and its replay result as JSON Lines.

Record IDs and object arguments are run-local incarnation serials. `wire`
is diagnostic metadata. `sync` denotes a confirmed explicit roundtrip.
Implicit reads only contribute positive event evidence.
"""

import argparse
from collections import defaultdict
from dataclasses import dataclass, field
from functools import cache
import json
import math
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET


MASK = 0xffffffff
SERVER_ID = 0xff000000
HEADER = re.compile(r"^\[(\d+)\] line (\d+): (\w+!?)$")
BOUND = re.compile(r"^    bound (\w+) v(\d+) as (\w+)#(\d+)$")
NAMED = re.compile(r"^    named (\w+|\?)#(\d+) (\w+)$")
EVENT = re.compile(r"^  \[ev (c[0-3])\] (\w+|\?)#(\d+)\.(\w+)\((.*)\)$")
ERROR = re.compile(r"^    !! (c[0-3]) protocol error ")
DEAD = re.compile(r"^    !! (c[0-3]) (?:libwayland failure:|stuck )")
TOKEN = re.compile(r'(?:"(?:[^"\\]|\\.)*"|[^" \t\r\v\f])+')
ESCAPE = re.compile(rb"\\(?:x([0-9a-fA-F]{2})|(.))")
ESCAPES = {b"n": b"\n", b"r": b"\r", b"t": b"\t", b"0": b"\0"}
MISSING = object()


SURFACE_ROLE = {
    ("wl_subcompositor", "get_subsurface"),
    ("wl_pointer", "set_cursor"),
    ("wl_shell", "get_shell_surface"),
    ("wl_data_device", "start_drag"),
    ("zwlr_layer_shell_v1", "get_layer_surface"),
    ("ext_session_lock_v1", "get_lock_surface"),
    ("zwp_input_method_v2", "get_input_popup_surface"),
    ("xx_input_method_v1", "get_input_popup_surface"),
    ("xwayland_shell_v1", "get_xwayland_surface"),
    ("zwp_fullscreen_shell_v1", "present_surface"),
    ("zwp_fullscreen_shell_v1", "present_surface_for_mode"),
    ("zwp_tablet_tool_v1", "set_cursor"),
    ("zwp_tablet_tool_v2", "set_cursor"),
}
EXTENSION_PARENT = {
    ("zwlr_layer_surface_v1", "get_popup"),
    ("zxdg_imported_v1", "set_parent_of"),
    ("zxdg_imported_v2", "set_parent_of"),
}
EFFECT = {**dict.fromkeys(SURFACE_ROLE, "surface_role"),
          **dict.fromkeys(EXTENSION_PARENT, "extension_parent")}


def modeled(iface):
    return iface.startswith(("xdg_", "zxdg_", "zwlr_layer_", "ext_session_lock",
                             "zwp_input_method_", "zwp_input_popup_", "xx_input_",
                             "xwayland_shell_", "xwayland_surface_", "zwp_tablet_",
                             "zwp_pointer_gesture_", "zwp_relative_pointer_")) or iface in {
        "wl_compositor", "wl_surface", "wl_seat", "wl_pointer", "wl_keyboard", "wl_touch",
        "wl_shell", "wl_shell_surface", "wl_subcompositor", "wl_subsurface",
        "wl_data_device_manager", "wl_data_device", "zwp_fullscreen_shell_v1",
    }


@dataclass(frozen=True)
class Arg:
    name: str
    type: str
    iface: str | None = None
    nullable: bool = False


@dataclass(frozen=True)
class Message:
    name: str
    args: tuple[Arg, ...]
    destructor: bool


@cache
def protocol_metadata():
    for directory in Path(__file__).resolve().parents:
        root = directory / "protocols"
        if (root / "wayland/wayland.xml").is_file():
            break
    else:
        raise ValueError("cannot locate the workspace protocol XML")
    requests, events = {}, {}
    for path in sorted(root.rglob("*.xml"), key=lambda p: ("stable" in p.parts, p)):
        # Prefer stable signatures where old XML reuses an interface name
        # (notably xdg-shell v5's incompatible xdg_surface and xdg_popup).
        for iface in ET.parse(path).getroot().findall("interface"):
            name = iface.attrib["name"]
            for tag, table in (("request", requests), ("event", events)):
                table[name] = tuple(
                    Message(msg.attrib["name"], tuple(
                        Arg(arg.attrib["name"], arg.attrib["type"], arg.get("interface"),
                            arg.get("allow-null") == "true")
                        for arg in msg.findall("arg")
                    ), msg.get("type") == "destructor")
                    for msg in iface.findall(tag)
                )
    return requests, events


def source_ops(path, total):
    ops = []
    for line_no, line in enumerate(path.read_text(encoding="utf-8", errors="surrogateescape").split("\n"), 1):
        if len(ops) == total:
            break  # a parse_error may have stopped on a malformed next line
        tokens = []
        for match in TOKEN.finditer(line):
            if match[0].startswith("#"):
                break
            tokens.append(match[0])
        if tokens:
            ops.append((line_no, tokens))
    if len(ops) != total:
        raise ValueError(f"result expects {total} ops but program has {len(ops)}")
    return ops


def number(value):
    raw = value.lstrip("+-")
    return int(value, 16 if raw.lower().startswith("0x") else 10)


def signed(value):
    return value - (1 << 32) if value > 0x7fffffff else value


def quoted(value):
    raw = value.encode("utf-8", "surrogateescape")
    if value.startswith('"'):
        raw = ESCAPE.sub(lambda m: bytes([int(m[1], 16)]) if m[1] else
                         ESCAPES.get(m[2], m[2]), raw[1:-1])
    return raw.split(b"\0", 1)[0].decode("utf-8", "surrogateescape")


def event_args(text, args):
    # trace_event prints strings without escaping and arrays as byte counts.
    tokens = {"int": r"(-?\d+)", "uint": r"(\d+)", "fixed": r"(-?\d+\.\d+)",
              "object": r"#(\d+)", "new_id": r"new#(\d+)", "string": r'"(.*)"',
              "array": r"array\[(\d+)\]", "fd": r"fd(-?\d+)"}
    parsed = re.fullmatch(", ".join(tokens[arg.type] for arg in args), text)
    if not parsed:
        raise ValueError("event argument trace is incomplete")
    values = []
    for arg, raw in zip(args, parsed.groups()):
        if arg.type == "fixed":
            values.append(round(float(raw) * 256))
        elif arg.type == "string":
            values.append(None if arg.nullable and raw == "(null)" else raw)
        else:
            values.append(int(raw))
    return values


def display_value(arg, value):
    if arg.type == "array":
        return f"array[{value}]"
    if (arg.type in {"object", "new_id"} and value == 0) or arg.type == "fd":
        return None
    return value


@dataclass(eq=False)
class Object:
    client: "Client"
    iface: str
    version: int | None
    serial: int
    wire: int | None
    alive: bool = True
    events: dict = field(default_factory=dict)
    uncertain_events: set = field(default_factory=set)
    seat: int | None = None
    global_key: int | None = None


@dataclass(eq=False)
class Client:
    name: str
    start: int
    uncertain: bool = False
    missing_history: bool = False
    dead: bool = False
    next_id: int = 3  # display=1, first registry=2
    next_raw: int = 0xf00000
    free: list = field(default_factory=list)
    pending: list = field(default_factory=list)
    partial_read: bool = False
    incomplete_objects: bool = False
    objects: list[Object] = field(default_factory=list)
    globals: dict = field(default_factory=dict)
    registry: Object | None = None
    server_objects: dict = field(default_factory=lambda: defaultdict(list))
    last_serial: int | None = None

    def allocate(self):
        if self.partial_read and self.pending:
            self.uncertain = True
        if self.uncertain:
            return None
        if self.free:
            return self.free.pop()
        result = self.next_id
        self.next_id += 1
        return result

    def retire(self, obj, *, received=False):
        if not obj.alive:
            return
        obj.alive = False
        if self.uncertain or obj.wire is None or obj.wire >= SERVER_ID:
            return
        if received:
            # Dispatch of a destructor event (e.g. frame.done) does not show
            # whether or when the corresponding display.delete_id was read.
            self.uncertain = True
        else:
            self.pending.append(obj.wire)

    def finish_sync(self, callback):
        if not self.uncertain and callback is not None:
            self.free.extend(self.pending)
            self.free.append(callback)
            self.pending.clear()
        self.partial_read = False

    def latest_at_wire(self, wire):
        return next((o for o in reversed(self.objects) if o.wire == wire), None)


class Replay:
    def __init__(self, metadata, result, ops, groups, first, disabled, trace_incomplete, interfaces):
        self.requests, events = metadata
        self.named_requests = self.index_messages(self.requests)
        self.events = self.index_messages(events)
        self.result = result
        self.ops = ops
        self.groups = groups
        self.first = first
        self.disabled = disabled
        self.trace_incomplete = trace_incomplete
        self.interfaces = interfaces
        self.contradictions = set()
        self.clients = {}
        self.aliases = {}
        self.records = []
        self.skipped = dict(result.get("skipped", []))
        self.degraded = set(result.get("degraded", []))
        self.failures = {}
        for kind, items in (("error", result.get("protocol_errors", [])),
                            ("dead", result.get("client_dead", []))):
            for item in items:
                self.failures[item["op_index"], item["client"]] = kind, item
        self.total = len(ops)
        self.op = -1
        self.sequence = 0
        self.reported = set()

    @staticmethod
    def index_messages(interfaces):
        return {(iface, msg.name): msg for iface, messages in interfaces.items() for msg in messages}

    def modeled(self, iface):
        return iface in self.interfaces or modeled(iface)

    def emit(self, kind, client, **fields):
        self.records.append(dict(kind=kind, op=self.op, client=client, **fields))

    def opaque(self, client, reason, *, category="resolution", **fields):
        candidates = [client] if client is not None else sorted(self.clients) or [None]
        for name in candidates:
            key = self.op, name, category, reason
            if key not in self.reported:
                self.reported.add(key)
                self.emit("opaque", name, reason=reason, category=category, **fields)

    def new_object(self, client, iface, version, wire, alias=None):
        self.sequence += 1
        obj = Object(client, iface, version, self.sequence, wire)
        client.objects.append(obj)
        if alias:
            self.aliases[alias] = obj
        return obj

    def contradiction(self, client, reason):
        self.contradictions.add(client.start)
        client.uncertain = True
        self.opaque(client.name, reason)

    def resolve_wire(self, client, wire, iface=None, *, historical=False, anchor=False):
        if wire == 0:
            return None
        latest = client.latest_at_wire(wire)
        matches = latest is not None and (iface is None or latest.iface == iface)
        if latest is not None and latest.alive:
            if matches:
                return latest
            if not client.uncertain:
                self.contradiction(client, "observed interface contradicts reconstructed allocation")
            return None  # an occupied slot cannot be a different live proxy
        # A retired slot can have been reused by a newer, unanchored proxy.
        # Never borrow a proxy from an earlier connection or a prior reuse.
        unanchored = [o for o in client.objects if o.wire is None and wire < SERVER_ID
                      and (latest is None or o.serial > latest.serial)
                      and (iface is None or o.iface == iface) and (historical or o.alive)]
        if matches and historical and not unanchored and not client.incomplete_objects:
            return latest
        if not anchor or client.incomplete_objects or wire >= SERVER_ID:
            return None
        if len(unanchored) == 1 and not (matches and historical):
            obj = unanchored[0]
            obj.wire = wire
            return obj
        if not client.uncertain and not unanchored:
            self.contradiction(client, "observed wire ID contradicts reconstructed allocation")
        return None

    def emit_object(self, kind, obj, **fields):
        self.emit(kind, obj.client.name, id=obj, iface=obj.iface, **fields)

    def observe_event(self, trace):
        name, iface, wire, event, text = trace.groups()
        wire = int(wire)
        c = self.clients.get(name)
        msg = self.events.get((iface, event))
        if c is None or msg is None:
            self.lost_event(name, f"unrecognized event {iface}.{event}")
            return
        try:
            values = event_args(text, msg.args)
        except ValueError as exc:
            self.lost_event(name, f"{iface}.{event}: {exc}")
            return
        obj = self.resolve_wire(c, wire, iface, historical=True, anchor=True)
        if obj is not None:
            obj.events[event] = tuple(zip(msg.args, values))
            obj.uncertain_events.discard(event)
        else:
            # A later $ev might refer to this event, not the preceding value.
            for candidate in c.objects:
                if candidate.iface == iface:
                    candidate.events.pop(event, None)
                    candidate.uncertain_events.add(event)
        if obj is not None and obj is c.registry:
            if event == "global":
                c.globals[values[0]] = (values[1], values[2])
            elif event == "global_remove":
                c.globals.pop(values[0], None)
        args = []
        for arg, value in zip(msg.args, values):
            if arg.name == "serial" and arg.type in {"uint", "int"}:
                c.last_serial = value & MASK
            if arg.type == "new_id" and value:
                child = self.new_object(c, arg.iface or "?", obj.version if obj else None, value)
                seq = c.server_objects[child.iface]
                if not c.missing_history:
                    for alias in (f"{child.iface}_{len(seq)}", f"{name}_{child.iface}_{len(seq)}"):
                        self.aliases.setdefault(alias, child)
                seq.append(child)
                args.append(child)
            elif arg.type == "object" and value:
                args.append(self.resolve_wire(c, value, arg.iface, historical=True, anchor=True) or MISSING)
            else:
                args.append(display_value(arg, value))
        if self.modeled(iface):
            if obj is None:
                self.opaque(name, f"unmatched event source {iface}#{wire}.{event}")
            elif MISSING in args:
                self.opaque(name, f"unresolved object argument for event {iface}#{wire}.{event}")
            else:
                self.emit_object("event", obj, name=event, args=args, seat=obj.seat, version=obj.version)
        if msg.destructor:
            if obj is not None:
                c.retire(obj, received=True)
            else:
                c.uncertain = True
                c.incomplete_objects = True

    def lost_event(self, name, reason):
        self.opaque(name, reason, category="trace")
        for c in self.clients.values():
            if name is None or c.name == name:
                c.last_serial = None
                c.missing_history = True
                c.incomplete_objects = True
                c.uncertain = True
                for obj in c.objects:
                    obj.events.clear()

    def observe_failure(self, index, name):
        match = self.failures.pop((index, name), None)
        if match is None:
            return
        kind, item = match
        c = self.clients.get(name)
        if c is not None:
            c.dead = True
        if kind == "error":
            wire = item["object_id"]
            iface = item.get("interface") or ("wl_display" if wire == 1 else None)
            obj = self.resolve_wire(c, wire, iface, historical=True, anchor=iface is not None) if c else None
            if obj is None:
                if wire == 0 and iface is None:
                    self.emit("error", name, id=None, wire=0, iface="?", code=item["code"], destroyed=True)
                else:
                    self.opaque(name, f"unmatched protocol error object {iface or '?'}#{wire}")
                    self.emit("error", name, id=None, wire=wire, iface=iface or "?", code=item["code"])
            else:
                self.emit_object("error", obj, code=item["code"])
        else:
            self.opaque(name, "connection failed: " + item["error"], category="trace")

    def observe(self, lines):
        for line in lines:
            if match := EVENT.fullmatch(line):
                self.observe_event(match)
            elif match := ERROR.match(line) or DEAD.match(line):
                self.observe_failure(self.op, match[1])
            elif line.startswith("  [ev "):
                match = re.match(r"  \[ev (c[0-3])\]", line)
                self.lost_event(match[1] if match else None, f"incomplete event trace: {line.strip()}")
        for index, name in list(self.failures):
            if index == self.op:
                self.observe_failure(index, name)

    def begin_sync(self, c):
        return None if c.dead else c.allocate()

    def bind(self, tokens, lines):
        command, name, alias, interface, ver = tokens
        client = self.clients[name]
        iface, _, slot = interface.partition("@")
        globals_for_iface = [(key, v) for key, (f, v) in client.globals.items() if f == iface]
        k = number(slot) if slot else 0
        predicted = client.allocate()
        bound = next((m for line in lines if (m := BOUND.fullmatch(line))), None)
        if bound is not None:
            logged_iface, version, logged_alias, wire = bound.groups()
            if (logged_iface, logged_alias) != (iface, alias):
                raise ValueError(f"op {self.op}: bind trace disagrees with program")
            wire, version = int(wire), int(version)
            if predicted is not None and wire != predicted:
                self.contradiction(client, "bound wire ID contradicts reconstructed allocation")
        else:
            wire = predicted
            version = number(ver)
            if command != "bind!":
                # Unless the initial registry stream is complete, a visible
                # global need not be the requested @K (including implicit 0).
                if version <= 1:
                    version = 1
                elif not client.missing_history and k < len(globals_for_iface):
                    version = min(version, globals_for_iface[k][1])
                else:
                    version = None
        obj = self.new_object(client, iface, version, wire, alias)
        if not client.missing_history and k < len(globals_for_iface):
            obj.global_key = globals_for_iface[k][0]
            if iface == "wl_seat":
                obj.seat = obj.global_key
        self.emit_bind(obj)

    def emit_bind(self, obj):
        if self.modeled(obj.iface):
            if obj.version is None:
                self.opaque(obj.client.name, f"negotiated bind version unavailable for {obj.iface}")
            else:
                self.emit_object("bind", obj, version=obj.version, seat=obj.seat,
                                 **{"global": obj.global_key})

    def event_ref(self, expr):
        alias, event, slot = expr.rsplit(":", 1)[1].split(".")
        obj = self.aliases.get(alias)
        if obj and event in obj.events:
            args = obj.events[event]
            i = number(slot)
            if i < len(args):
                arg, value = args[i]
                return arg, value, obj, False
        if obj is not None:
            uncertain = obj.client.missing_history or event in obj.uncertain_events
        else:
            uncertain = any(c.missing_history for c in self.clients.values())
        return None, MISSING, obj, uncertain

    def argument(self, c, arg, token):
        _, value = token.split(":", 1)
        ref = value.startswith(("$ev:", "$ev!:"))
        if ref:
            source_arg, resolved, src, uncertain = self.event_ref(value)
            if uncertain:
                return MISSING
        allow_default = self.op in self.degraded
        if arg.type in {"uint", "int", "fixed"}:
            if value == "$serial":
                resolved = c.last_serial
                if resolved is None:
                    resolved = 0 if allow_default and not c.missing_history else MISSING
            elif value == "$keymap_size":
                resolved = MISSING  # not printed, and host keymap is not the runner's
            elif ref:
                if source_arg is None or source_arg.type == "string":
                    resolved = 0 if allow_default else MISSING
                elif source_arg.type == "fixed" and token[0] != "f":
                    resolved = math.trunc(resolved / 256)
                elif source_arg.type not in {"array", "fixed"} and token[0] == "f":
                    resolved *= 256
            elif arg.type == "fixed":
                d = float(value)
                d = d * 256 if math.isfinite(d) else 0
                d = min(2147483647, max(-2147483648, d))
                resolved = math.floor(d + 0.5) if d >= 0 else math.ceil(d - 0.5)
            else:
                resolved = max(-(1 << 62), min(1 << 62, number(value)))
            if resolved is MISSING:
                return MISSING
            n = resolved & MASK
            return n if arg.type == "uint" else signed(n)
        if arg.type == "object":
            if value == "null":
                return None
            if ref:
                if source_arg and source_arg.type in {"object", "new_id"} and resolved:
                    # The runner looks up the recorded number in the *current*
                    # generation, even when the event came from an old alias.
                    current = self.clients.get(src.client.name)
                    if current is not c:
                        return MISSING
                    obj = self.resolve_wire(c, resolved, arg.iface, anchor=not allow_default)
                    if obj:
                        return obj
                    # Degraded is op-wide; another arg may have defaulted.
                    return MISSING
                return None if allow_default else MISSING
            if value.startswith("$new:"):
                _, iface, index = value.split(":")
                objs, i = c.server_objects[iface], number(index)
                if i < len(objs) and not c.missing_history:
                    return objs[i]
                return None if allow_default and not c.missing_history else MISSING
            obj = self.aliases.get(value)
            return obj if obj and obj.alive and obj.client is c else MISSING
        if arg.type == "string":
            if ref:
                if source_arg and source_arg.type == "string":
                    if resolved is not None and (len(resolved.encode()) >= 60 or "\ufffd" in resolved):
                        return MISSING
                    return resolved if resolved is not None or arg.nullable else ""
                if allow_default:
                    return None if arg.nullable else ""
                return MISSING
            return None if value == "null" else quoted(value)
        if arg.type == "array":
            return value.lower()
        if arg.type == "fd":
            return None
        return MISSING

    def request(self, tokens):
        target, name = tokens[1].split(".")
        obj = self.aliases.get(target)
        if obj is None or self.clients.get(obj.client.name) is not obj.client or not obj.alive:
            self.opaque(None, f"unresolved request target {target}.{name}")
            for c in self.clients.values():
                c.incomplete_objects = True
                c.uncertain = True
            return None
        c, iface = obj.client, obj.iface
        msg = self.named_requests.get((iface, name))
        if msg is None or len(msg.args) != len(tokens) - 2:
            self.opaque(c.name, f"unknown request signature {iface}.{name}")
            c.incomplete_objects = True
            c.uncertain = True
            return c
        values, children = [], []
        for arg, token in zip(msg.args, tokens[2:]):
            if arg.type == "new_id":
                _, alias, *explicit = token.split(":")
                child_iface = arg.iface or explicit[0]
                version = obj.version if arg.iface else number(explicit[1])
                children.append((len(values), alias, child_iface, version))
                values.append(None)
            else:
                values.append(self.argument(c, arg, token))
        for i, alias, child_iface, version in children:
            child = self.new_object(c, child_iface, version, c.allocate(), alias)
            if iface == "wl_seat" and child_iface in {"wl_pointer", "wl_keyboard", "wl_touch"}:
                child.seat = obj.seat or obj.serial
            values[i] = child
        if iface == "wl_registry" and name == "bind" and children:
            child = values[children[0][0]]
            if isinstance(values[0], int):
                child.global_key = values[0]
                if child.iface == "wl_seat":
                    child.seat = child.global_key
            self.emit_bind(child)
        elif self.modeled(iface):
            effect = {"effect": EFFECT[iface, name]} if (iface, name) in EFFECT else {}
            if MISSING in values:
                self.opaque(c.name, f"unresolved argument for {iface}.{name}", **effect)
            else:
                self.emit_object("request", obj, name=name, args=values,
                                 destructor=msg.destructor, seat=obj.seat, version=obj.version, **effect)
        if msg.destructor:
            c.retire(obj)
        if (iface, name) == ("wl_fixes", "destroy_registry") and isinstance(values[0], Object):
            c.retire(values[0])
        return c

    def raw(self, tokens):
        command, target, *args = tokens
        obj = None
        if command == "raw" or "#" in target:
            c = self.clients.get(target.split("#", 1)[0])
        else:
            obj = self.aliases.get(target)
            c = obj.client if obj else None
        self.opaque(c.name if c else None, f"{command} bypasses typed protocol checks", category="raw")
        if c is None:
            for client in self.clients.values():
                client.incomplete_objects = True
                client.uncertain = True
            return None
        if command == "rawreq":
            msgs = self.requests.get(obj.iface, ()) if obj else ()
            opcode = number(args[0])
            signature = msgs[opcode].args if 0 <= opcode < len(msgs) else ()
            for i, token in enumerate(args[1:]):
                if not token.startswith("new:"):
                    continue
                _, alias, *explicit = token.split(":")
                meta = signature[i] if i < len(signature) else None
                iface = explicit[0] if explicit else meta.iface if meta and meta.type == "new_id" else None
                if iface in self.requests:
                    wire = c.allocate()
                else:
                    wire = c.next_raw
                    c.next_raw += 1
                self.new_object(c, iface or "?", None, wire, alias)
        c.uncertain = True
        c.incomplete_objects = True
        return c

    def name(self, tokens, lines):
        _, alias, expr = tokens
        arg, value, src, _ = self.event_ref(expr)
        c = self.clients.get(src.client.name) if src is not None else None
        logged = next((m for line in lines if (m := NAMED.fullmatch(line))), None)
        obj = None
        if logged and c:
            obj = self.resolve_wire(c, int(logged[2]), logged[1], anchor=True)
        elif c and arg and arg.type in {"object", "new_id"} and value:
            obj = self.resolve_wire(c, value, anchor=True)
        if obj:
            self.aliases[alias] = obj
        else:
            self.opaque(c.name if c else None, "could not identify renamed event object")

    def operation(self, tokens, lines, last):
        kind = tokens[0]
        skip = self.skipped.get(self.op)
        c = None
        sync = False
        callback = None
        if (kind == "connect" and not skip and
                not (last and self.result.get("connect_failed"))):
            name = tokens[1]
            prefix_lost = self.op < self.first
            c = Client(name, self.op, uncertain=self.op in self.disabled or self.trace_incomplete,
                       missing_history=prefix_lost or self.trace_incomplete,
                       incomplete_objects=self.trace_incomplete)
            self.clients[name] = c
            self.new_object(c, "wl_display", 1, 1, f"{name}_display")
            c.registry = self.new_object(c, "wl_registry", 1, 2, f"{name}_registry")
            self.emit("connect", name)
            if prefix_lost:
                self.opaque(name, "stderr prefix lost; events from earlier ops not fully observed", category="trace")
            if self.trace_incomplete:
                self.opaque(name, "recorded event count does not match trace", category="trace")
            sync = True
            callback = self.begin_sync(c)
        elif kind in {"disconnect", "roundtrip"} and (not skip or skip == "skip:rt_timeout"):
            c = self.clients[tokens[1]]
            sync = not c.dead
            if sync:
                callback = self.begin_sync(c)
        elif kind in {"bind", "bind!"} and not skip:
            self.bind(tokens, lines)
        elif kind == "req" and not skip:
            c = self.request(tokens)
        elif kind in {"raw", "rawreq"} and not skip:
            c = self.raw(tokens)
        elif kind == "name" and not skip:
            self.name(tokens, lines)
        elif kind == "dispatch" and not skip:
            c = self.clients[tokens[1]]
        if c and kind in {"dispatch", "req", "raw", "rawreq"} and (
                kind == "dispatch" or self.op < self.first or any(
                    line.startswith(("    flush:", f"  [ev {c.name}]")) for line in lines)):
            c.partial_read = bool(c.pending) or c.partial_read
        lock_poll = (kind in {"ctl", "ipc"} or (kind == "req" and c is not None and
                     tokens[1].endswith((".unlock_and_destroy", ".lock"))))
        lock_poll = lock_poll and any(o.iface == "ext_session_lock_v1" for o in self.aliases.values())
        if lock_poll:
            # Internal lock drains may use unlogged sync callbacks on other clients.
            for client in self.clients.values():
                client.uncertain = True
        if last:
            lines, final_lines = self.split_final(lines, kind, c, lock_poll)
        else:
            final_lines = []
        self.observe(lines)
        if sync and not c.dead:
            unconfirmed = (kind == "disconnect" or skip == "skip:rt_timeout" or
                           (kind == "connect" and (any("registry roundtrip timed out" in ln for ln in lines)
                            or (self.op < self.first and not any(EVENT.fullmatch(ln) for ln in lines)))) or
                           (last and self.result.get("timeout")))
            if unconfirmed:
                c.uncertain = True
                self.opaque(c.name, f"{kind} sync has no confirmed completion", category="trace")
            else:
                c.finish_sync(callback)
                if kind == "roundtrip" and self.op >= self.first and not self.trace_incomplete:
                    self.emit("sync", c.name)
        if kind == "disconnect" and c is not None:
            self.emit("disconnect", c.name)
            del self.clients[c.name]
        return final_lines

    def split_final(self, lines, kind, client, lock_poll):
        # wlfz does not print a header for implicit final syncs. Split off
        # the tail where it cannot have come from the last source operation.
        # Otherwise preserve reception order in the last header's bucket.
        for i, line in enumerate(lines):
            if match := ERROR.match(line) or DEAD.match(line):
                if (self.total, match[1]) in self.failures:
                    return lines[:i], lines[i:]
            if match := EVENT.fullmatch(line):
                if kind in {"bind", "bind!", "name", "wait", "drain", "sendsize", "xfercheck", "x11"}:
                    return lines[:i], lines[i:]
                if not lock_poll and (kind in {"ctl", "ipc"} or (client and client.name != match[1])):
                    return lines[:i], lines[i:]
        return lines, []

    def run(self, reached):
        final_lines = []
        for self.op, (_, tokens) in enumerate(self.ops[:reached]):
            final_lines = self.operation(tokens, self.groups.get(self.op, []), self.op == reached - 1)
        self.op = self.total
        live_at_end = sorted(self.clients.values(), key=lambda c: c.name)
        self.observe(final_lines)
        for c in live_at_end:
            self.emit("disconnect", c.name)
        for record in self.records:
            if isinstance(obj := record.get("id"), Object):
                record["id"] = obj.serial
                if obj.wire is not None:
                    record["wire"] = obj.wire
            if "args" in record:
                record["args"] = [arg.serial if isinstance(arg, Object) else arg for arg in record["args"]]
        return self.records


def read_run(path, program):
    report_path = path / "repro.log"
    report = json.loads(report_path.read_text())
    clients = report.get("client", [])
    matches = [x for x in clients if Path(x.get("program", "")).name == program.name]
    if len(matches) != 1 or matches[0].get("result") is None:
        raise ValueError(f"{report_path}: no unique client result for {program.name}")
    return matches[0]["result"], matches[0].get("stderr", "")


def trace_groups(stderr, ops):
    groups = defaultdict(list)
    first = last = None
    prefix = []
    for line in stderr.split("\n"):
        if line.startswith("result: "):
            break
        if header := HEADER.fullmatch(line):
            index, line_no, kind = int(header[1]), int(header[2]), header[3]
            if (index >= len(ops) or ops[index][0] != line_no or
                    ("ctl" if ops[index][1][0] == "ipc" else ops[index][1][0]) != kind or
                    (last is not None and last + 1 != index)):
                raise ValueError(f"trace header disagrees with program: {line}")
            if first is None:
                first = index
            last = index
        elif last is None:
            prefix.append(line)
        else:
            groups[last].append(line)
    first = first if first is not None else len(ops)
    if first:
        groups[first - 1] = prefix
    return groups, first, last


def decode(program, rundir, interfaces=frozenset()):
    result, stderr = read_run(rundir, program)
    if result.get("parse_error"):
        return []  # wlfz executes none of a partially parsed program
    ops = source_ops(program, result["ops_total"])
    groups, first, last = trace_groups(stderr, ops)
    if last is not None:
        reached = last + 1
    elif result["ops_executed"] + len(result.get("skipped", [])) == len(ops):
        reached = len(ops)
    else:
        raise ValueError("no trace headers and no complete execution count")
    if (not result.get("timeout") and not result.get("connect_failed") and
            (reached != len(ops) or result["ops_executed"] + len(result.get("skipped", [])) != reached)):
        raise ValueError("operation count does not match complete run")
    metadata = protocol_metadata()
    event_count = sum(line.startswith("  [ev ") for lines in groups.values() for line in lines)
    trace_incomplete = first == 0 and event_count != result.get("events_received", event_count)
    disabled = set()
    while True:
        replay = Replay(metadata, result, ops, groups, first, disabled, trace_incomplete, interfaces)
        output = replay.run(reached)
        if replay.contradictions <= disabled:
            return output
        # Nothing inferred by the contradicted allocator is an ID anchor.
        # Re-evaluate event refs as well as IDs, not just output numbering.
        disabled.update(replay.contradictions)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("program", type=Path)
    parser.add_argument("rundir", type=Path)
    parser.add_argument("--interface", action="append", default=[])
    args = parser.parse_args()
    try:
        sys.stdout.write(normalized(args.program, args.rundir, frozenset(args.interface)))
    except (OSError, ValueError, KeyError, ET.ParseError) as exc:
        print(f"decode.py: {exc}", file=sys.stderr)
        return 1
    return 0


def normalized(program, rundir, interfaces):
    return "".join(json.dumps(record, separators=(",", ":")) + "\n"
                   for record in decode(program, rundir, interfaces))


if __name__ == "__main__":
    sys.exit(main())
