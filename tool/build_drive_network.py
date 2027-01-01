"""Compile OSM road segments and legal turns for the UPSI inter-campus route.

Usage: python tool/build_drive_network.py .work/both.json
Runtime data contains only geometry, names, roundabout flags and transitions.
"""
from collections import defaultdict
import json
from pathlib import Path
import sys

from campus_bounds import EXTRACTS

west, south, east, north, _ = EXTRACTS["intercampus"]
ROAD_TYPES = {"primary", "primary_link", "secondary", "secondary_link",
              "tertiary", "tertiary_link", "unclassified", "residential",
              "living_street", "service"}
PERMITTED = {"yes", "permissive", "designated", "destination", None}
BARRIERS = {None, "gate", "lift_gate", "swing_gate", "toll_booth", "entrance",
            "border_control", "cattle_grid", "height_restrictor"}


def allowed(tags):
    access = next((tags[k] for k in ("motorcar", "motor_vehicle", "vehicle", "access")
                   if k in tags), None)
    return (access in PERMITTED and tags.get("barrier") in BARRIERS
            and tags.get("locked") != "yes" and tags.get("area") != "yes")


def reachable(seed, graph):
    seen = {seed}
    todo = [seed]
    while todo:
        for node in graph[todo.pop()] - seen:
            seen.add(node)
            todo.append(node)
    return seen


def restrictions(data):
    # A via-node rule is local. Via-way rules retain the preceding way sequence.
    banned, sequences = set(), set()
    for item in data:
        tags = item.get("tags", {})
        if item["type"] != "relation" or tags.get("type") != "restriction":
            continue
        if not tags["restriction"].startswith("no_") or tags.get("except"):
            raise ValueError(f"Review restriction {item['id']} before rebuilding")
        members = item["members"]
        start, = [m["ref"] for m in members if m["role"] == "from"]
        end, = [m["ref"] for m in members if m["role"] == "to"]
        via = [m for m in members if m["role"] == "via"]
        if len(via) == 1 and via[0]["type"] == "node":
            banned.add((start, via[0]["ref"], end))
        elif via and all(m["type"] == "way" for m in via):
            sequences.add((start, *(m["ref"] for m in via), end))
        else:
            raise ValueError(f"Review via geometry for {item['id']}")
    return banned, sequences


def compile_roads(data):
    nodes = {n["id"]: (n["lat"], n["lon"]) for n in data
             if n["type"] == "node" and allowed(n.get("tags", {}))
             and west <= n["lon"] <= east and south <= n["lat"] <= north}
    forward, reverse = defaultdict(set), defaultdict(set)
    ways = {}
    edges = []
    for way in data:
        t = way.get("tags", {})
        if (way["type"] != "way" or t.get("highway") not in ROAD_TYPES
                or not allowed(t) or t.get("service") in {"driveway", "emergency_access"}):
            continue
        wid = way["id"]
        ways[wid] = t
        circle = t.get("junction") == "roundabout"
        direction = t.get("oneway:motor_vehicle", t.get("oneway", "yes" if circle else "no"))
        if direction not in ("yes", "1", "true", "-1", "no", "0", "false"):
            raise ValueError(f"Review one-way access for {wid}")
        for a, b in zip(way["nodes"], way["nodes"][1:]):
            if a == b or a not in nodes or b not in nodes:
                continue
            if direction != "-1":
                edges.append((a, b, wid))
            if direction in ("-1", "no", "0", "false"):
                edges.append((b, a, wid))
    for a, b, _ in edges:
        forward[a].add(b)
        reverse[b].add(a)
    seed = next(a for a, _, k in edges if ways[k].get("name") == "Lingkaran Budiman")
    component = reachable(seed, forward) & reachable(seed, reverse)
    edges = [e for e in edges if e[0] in component and e[1] in component]
    if not any(ways[k].get("name") == "Bulatan 2" for _, _, k in edges):
        raise ValueError("No two-way connection between campus road networks")
    index = {a: i for i, a in enumerate(sorted(component))}
    outgoing = defaultdict(list)
    for i, (a, b, _) in enumerate(edges):
        outgoing[a].append(i)

    banned, sequences = restrictions(data)
    prefixes = {s[:i] for s in sequences for i in range(1, len(s))}
    width = max(map(len, prefixes), default=0)

    def advance(history, way):
        if history and way == history[-1]:
            return history
        seq = (*history, way)
        if any(seq[-i:] in sequences for i in range(2, len(seq)+1)):
            return None
        return next((seq[-i:] for i in range(min(width, len(seq)), 0, -1)
                     if seq[-i:] in prefixes), ())

    # Each state is a directed segment with enough history to enforce every
    # via-way rule. Only base states are eligible as a snapped start.
    keys = [(i, advance((), w)) for i, (_, _, w) in enumerate(edges)]
    state_index = {key: i for i, key in enumerate(keys)}
    names = {"": 0}
    states = []
    for edge, history in keys:
        a, b, w = edges[edge]
        successors = []
        flags = int(ways[w].get("junction") == "roundabout")
        for other in outgoing[b]:
            _, c, v = edges[other]
            if (c == a and len(outgoing[b]) > 1) or (w, b, v) in banned:
                continue
            updated = advance(history, v)
            if updated is None:
                continue
            key = (other, updated)
            if key not in state_index:
                state_index[key] = len(keys)
                keys.append(key)
            successors.append(state_index[key])
            if flags & 1 and ways[v].get("junction") != "roundabout":
                flags |= 2
        if len(successors) > 1:
            flags |= 4
        if ways[w]["highway"].endswith("_link"):
            flags |= 8
        name = ways[w].get("name", "")
        states.append([index[a], index[b], names.setdefault(name, len(names)),
                       flags, *successors])

    return {"source": "© OpenStreetMap contributors, ODbL 1.0",
            "license": "https://www.openstreetmap.org/copyright",
            "nodes": [nodes[k] for k in index], "baseCount": len(edges),
            "names": list(names), "states": states}


if __name__ == "__main__":
    source = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
    result = compile_roads(source["elements"])
    target = Path(__file__).resolve().parents[1] / "assets/data/intercampus_drive.json"
    target.write_text(json.dumps(result, ensure_ascii=False, separators=(",", ":"))+"\n",
                      encoding="utf-8")
    print(len(result["nodes"]), "nodes,", result["baseCount"], "directed segments,",
          len(result["states"]), "routing states")
