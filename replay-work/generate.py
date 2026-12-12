#!/usr/bin/python3
"""Find typed Wayland programs in the composed model's finite setup domains."""

import argparse
from collections import defaultdict
import json
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "gen/wire-manifest.json"
SOLVER = ROOT / "model/.lake/build/bin/generate"
SOURCES = ROOT / "gen/wire-sources.json"
REGISTRY = ROOT / "runs/phase3-registry.tsv"

ORDER = """
data-device tablet-v2 subsurface seat layer-shell text-input session-lock
decoration presentation viewporter fractional-scale pointer-constraints
relative-pointer pointer-gestures xdg-activation xdg-foreign image-copy-capture
screencopy shm-buffer output single-pixel-buffer cursor-shape primary-selection
data-control virtual-keyboard virtual-pointer keyboard-shortcuts-inhibit
idle-inhibit idle-notify transient-seat foreign-toplevel workspace output-power
gamma-control export-dmabuf alpha-modifier color-representation content-type
tearing-control security-context fixes output-management toplevel-tag xdg-shell core
""".split()


# Standard range and lifetime errors, with identities from the wire manifest.
TERMINAL = {
    "wl_surface.set_buffer_scale.invalid_scale": ("invalid_scale", {"scale": 0}, False),
    "wl_surface.destroy.defunct_role_object": ("defunct_role_object", {}, True),
    "xdg_positioner.set_size.invalid_input": ("invalid_input", {"width": 0}, False),
    "xdg_surface.ack_configure.invalid_serial": ("invalid_serial", {"serial": 0}, True),
    "xdg_surface.destroy.defunct_role_object": ("defunct_role_object", {}, True),
    "xdg_surface.set_window_geometry.invalid_size": ("invalid_size", {"width": 0}, True),
}

# These guards inspect the lifetime of a surface associated at construction.
RETIRED_SURFACE = {
    "wp_content_type_v1.destroy.inert",
    "wp_content_type_v1.set_content_type.inert",
    "wp_tearing_control_v1.destroy.inert",
    "wp_tearing_control_v1.set_presentation_hint.inert",
}


def protocol_name(module, interface):
    if module == "SurfaceTiming":
        if "presentation" in interface:
            return "presentation"
        return "fractional-scale" if "fractional_scale" in interface else "viewporter"
    if module == "Core" and interface == "wl_seat":
        return "seat"
    return re.sub(r"(?<!^)(?=[A-Z])", "-", module).lower()


def coverage_rows(path):
    """Return the XML clause table with full, open-identity and partial counts."""
    table = path.read_text().split("## XML-backed clauses", 1)[1].split("## Error identities", 1)[0]
    for line in table.splitlines():
        match = re.match(r"\| `([^`]+)` \| (\d+) \| (\d+) \| (\d+)", line)
        if match:
            yield match[1], tuple(map(int, match.groups()[1:]))


class DomainError(ValueError):
    pass


class Domain:
    def __init__(self, manifest, globals_, protocol):
        self.manifest = manifest
        self.globals = globals_
        self.protocol = protocol
        self.objects = {"c0_display": (1, "wl_display", 1), "c0_registry": (2, "wl_registry", 1)}
        self.setup = []
        self.op = 1

    def command(self, wire, message, uses=()):
        message["op"] = self.op
        self.op += 2
        return dict(wire=wire, uses=list(uses), observations=[message, dict(kind="sync", op=self.op - 1)])

    def allocate(self, interface, version):
        number = len(self.objects) + 1
        alias = f"obj{number}"
        self.objects[alias] = (number, interface, version)
        return alias, number

    def object(self, interface, avoid=(), stack=()):
        for alias, (_, kind, _) in self.objects.items():
            if kind == interface and alias not in avoid:
                return alias
        if interface in stack:
            raise DomainError(f"cyclic constructor dependency {interface}")
        if interface in self.globals:
            version = self.globals[interface]
            alias, number = self.allocate(interface, version)
            message = dict(kind="bind", id=number, iface=interface, version=version, registry=2)
            if interface == "wl_seat":
                message["seat"] = 1
            if interface == "wl_output":
                message["global"] = 1
            self.setup.append(self.command(f"bind c0 {alias} {interface} {version}", message, [2]))
            return alias
        sources = [(owner, req) for owner, metadata in self.manifest.items()
                   for req in metadata["requests"] if owner != "wl_registry"
                   and any(arg["interface"] == interface and arg["type"] == "new_id"
                           for arg in req["args"])]
        sources.sort(key=lambda item: (item[0] not in self.globals, len(item[1]["args"]), item[0]))
        for owner, req in sources:
            old_objects, old_size, old_op = self.objects.copy(), len(self.setup), self.op
            try:
                parent = self.object(owner, stack=(*stack, interface))
                if owner == "wl_seat":
                    self.input_device(parent, interface)
                self.setup.append(self.request(parent, req, stack=(*stack, interface)))
                return next(alias for alias, (_, kind, _) in self.objects.items()
                            if kind == interface and alias not in avoid)
            except (DomainError, StopIteration):
                self.objects = old_objects
                del self.setup[old_size:]
                self.op = old_op
        if interface in {"wl_touch", "wl_keyboard", "wl_pointer"}:
            raise DomainError(f"no usable automatic environment for {interface}")
        raise DomainError(f"no usable client constructor for {interface}")

    def input_device(self, seat, interface):
        if interface != "wl_pointer":
            raise DomainError(f"{interface} requires an explicit input fixture")
        pointer = self.object("zwlr_virtual_pointer_v1")
        number, _, version = self.objects[seat]
        self.setup.append(self.command("wait 30", dict(
            kind="event", id=number, iface="wl_seat", name="capabilities",
            args=[1], seat=1, version=version), [number, self.objects[pointer][0]]))
        self.setup[-1]["required"] = True

    def argument(self, argument, receiver_version, pending, stack):
        kind, interface, name = (argument[field] for field in ("type", "interface", "name"))
        if kind == "object":
            avoid = pending["refs"] if pending["method"] == "get_subsurface" else ()
            if argument["nullable"] and name not in {"output", "seat"}:
                return "o:null", None
            alias = self.object(interface, avoid=avoid, stack=stack)
            pending["refs"].append(alias)
            return f"o:{alias}", self.objects[alias][0]
        if kind == "new_id":
            if not interface:
                raise DomainError("untyped constructor")
            version = min(receiver_version, self.manifest[interface]["version"])
            alias, number = self.allocate(interface, version)
            return f"new:{alias}", number
        if kind == "string":
            value = {"mime_type": "text/plain", "namespace": "conformance"}.get(name, "conformance")
            return f"s:{value}", value
        if kind in {"int", "uint", "fixed"}:
            value = {"width": 16, "height": 16, "stride": 64, "size": 4096,
                     "scale": 1, "lifetime": 1, "steps": 1, "timeout": 1,
                     "button": 272, "axes": 1, "axis_direction": 1}.get(name, 0)
            if argument["enum"]:
                iface, _, enum = argument["enum"].rpartition(".")
                numbers = self.manifest[iface or pending["iface"]]["enums"]
                values = next(item["entries"] for item in numbers if item["name"] == enum)
                valid = [row["value"] for row in values if row.get("since", 1) <= receiver_version]
                if 0 not in valid and valid:
                    value = valid[0]
            value = pending["values"].get(name, value)
            return f"{ {'int':'i','uint':'u','fixed':'f'}[kind]}:{value}", value
        if kind == "fd" and pending["iface"] == "wl_shm" and pending["method"] == "create_pool":
            return "h:shm:4096:0", "shm"
        raise DomainError(f"no faithful representative for {kind} argument {name}")

    def request(self, alias, req, stack=(), values=None):
        number, iface, version = self.objects[alias]
        name = req["name"]
        if req["since"] > version:
            raise DomainError(f"{iface}.{name} needs v{req['since']}, have v{version}")
        pending = {"method": name, "iface": iface, "refs": [], "values": values or {}}
        args = [self.argument(arg, version, pending, stack) for arg in req["args"]]
        wire = " ".join([f"req {alias}.{name}", *(text for text, _ in args)])
        uses = [number, *(self.objects[obj][0] for obj in pending["refs"])]
        return self.command(wire, dict(kind="request", iface=iface, id=number, version=version,
                                       name=name, args=[value for _, value in args],
                                       destructor=req["destructor"]), uses)

    def query(self, clause, interface, method):
        connect = dict(wire="connect c0", observations=[dict(
            kind="connect", op=0, display=1, registry=2)])
        if method == "bind":
            self.object(interface)
            target = self.setup.pop()
        else:
            matches = [req for req in self.manifest[interface]["requests"] if req["name"] == method]
            if not matches:
                raise DomainError("event or no matching typed request")
            receiver = self.object(interface)
            if clause in RETIRED_SURFACE:
                surfaces = [alias for alias, (_, kind, _) in self.objects.items() if kind == "wl_surface"]
                if len(surfaces) != 1:
                    raise DomainError("no unique associated surface to retire")
                destroy = next(req for req in self.manifest["wl_surface"]["requests"]
                               if req["name"] == "destroy")
                self.setup.append(self.request(surfaces[0], destroy))
            if clause in TERMINAL:
                error, values, role = TERMINAL[clause]
                if role:
                    self.object("xdg_toplevel")
                target = self.request(receiver, matches[0], values=values)
                entries = next(enum["entries"] for enum in self.manifest[interface]["enums"]
                               if enum["name"] == "error")
                code = next(entry["value"] for entry in entries if entry["name"] == error)
                target["observations"][-1].update(kind="error", id=self.objects[receiver][0],
                                                   iface=interface, code=code)
            else:
                target = self.request(receiver, matches[0])
        cleanup = []
        for alias, (_, iface, version) in reversed(list(self.objects.items())):
            if iface in self.manifest:
                destructors = [req for req in self.manifest[iface]["requests"]
                               if req["destructor"] and req["since"] <= version and not req["args"]]
                cleanup.extend(self.request(alias, req) for req in destructors)
        return dict(protocol=self.protocol, clause=clause, connect=connect, setup=self.setup,
                    target=target, cleanup=cleanup)


def emit(row):
    protocol, clause = row["protocol"], row["clause"]
    component = r"[A-Za-z0-9_]+(?:\.[A-Za-z0-9_]+)*"
    if not re.fullmatch(r"[a-z0-9-]+", protocol) or not re.fullmatch(f"{component}(?:/{component})*", clause):
        raise ValueError(f"invalid destination {protocol}/{clause}")
    path = Path("generated", protocol, clause + ".wlfz")
    destination = ROOT / path
    if destination.exists() and "Composed model search" not in destination.read_text():
        return None
    setup = row["setup"]
    lines = ["# wlfz v1", f"# Composed model search for {clause} ({row['visited']} expanded states)",
             f"# Target operation: {2 * len(setup) - 1}",
             setup[0], *(line for command in setup[1:] for line in (command, "roundtrip c0")),
             row["target"], "roundtrip c0",
             *(line for command in row["cleanup"] for line in (command, "roundtrip c0")),
             "disconnect c0"]
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text("\n".join(lines) + "\n")
    return path


def groups():
    modules = json.loads(SOURCES.read_text())["modules"]
    owners = {iface: protocol_name(module, iface)
              for module, interfaces in modules.items() for iface in interfaces}
    owners.update(wl_display="core", wl_registry="core", data_control="data-control",
                  foreign_toplevel="foreign-toplevel")
    return owners


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--coverage", type=Path, default=ROOT / "coverage.md")
    parser.add_argument("--protocol", action="append", choices=ORDER)
    parser.add_argument("--registry", type=Path, default=REGISTRY)
    parser.add_argument("--audit", type=Path)
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    manifest = json.loads(MANIFEST.read_text())["interfaces"]
    globals_ = {name: int(version) for name, version in
                (line.split("\t") for line in args.registry.read_text().splitlines())}
    chosen = args.protocol or ORDER
    owners = groups()
    queries = []
    audit = defaultdict(list)
    for clause, (full, open_, partial) in coverage_rows(args.coverage):
        if full and not (open_ or partial):
            continue
        interface, _, rest = clause.partition(".")
        protocol = owners.get(interface)
        if protocol not in chosen:
            continue
        method = rest.partition(".")[0]
        if interface not in manifest:
            # Shared clause prefixes such as `data_control` span several wire
            # interfaces; protocol-specific programs target them instead.
            audit[protocol].append((clause, "clause prefix names no single wire interface"))
            continue
        try:
            queries.append(Domain(manifest, globals_, protocol).query(clause, interface, method))
        except (DomainError, KeyError) as exc:
            audit[protocol].append((clause, str(exc)))
    ordered = sorted(queries, key=lambda query: (chosen.index(query["protocol"]), query["clause"]))
    inputs = "".join(json.dumps(query) + "\n" for query in ordered)
    completed = subprocess.run([SOLVER], input=inputs, cwd=ROOT, text=True, check=True, stdout=subprocess.PIPE)
    for line in completed.stdout.splitlines():
        row = json.loads(line)
        protocol, clause, status = (row[key] for key in ("protocol", "clause", "status"))
        audit[protocol].append((clause, status))
        if status == "verified" and not args.dry_run:
            if path := emit(row):
                print(path)
    if args.audit:
        args.audit.write_text("".join(f"{protocol}\t{clause}\t{status}\n"
                                      for protocol in chosen for clause, status in sorted(audit[protocol])))
    return 0


if __name__ == "__main__":
    sys.exit(main())
