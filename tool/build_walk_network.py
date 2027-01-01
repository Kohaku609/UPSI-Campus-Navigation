"""Extract the local walking network. Usage: python tool/build_walk_network.py .work/ksajs.json ksajs"""
import json
from collections import defaultdict
from pathlib import Path
import sys

from campus_bounds import extract_settings

campus, inside, seed_road = extract_settings()
# Keep connected roads near the campus, without account data or edit history.
source = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))
nodes = {n["id"]: n for n in source["elements"] if n["type"] == "node"}
roads = {"footway", "pedestrian", "steps", "path", "living_street",
         "service", "residential", "unclassified", "tertiary"}
blocked = {"no", "private", "customers", "permit", "agricultural", "delivery"}
barriers = {"wall", "fence", "yes", "sally_port", "retaining_wall", "hedge"}


def allowed(tags):
    return (tags.get("foot", tags.get("access")) not in blocked
            and tags.get("barrier") not in barriers
            and tags.get("locked") != "yes")


def usable(n):
    return (inside(n["lat"], n["lon"])
            and allowed(n.get("tags", {})))


edges = {}
adjacent = defaultdict(set)
for way in source["elements"]:
    tags = way.get("tags", {})
    if way["type"] != "way" or tags.get("highway") not in roads:
        continue
    if (not allowed(tags) or tags.get("area") == "yes"
            or tags.get("oneway:foot", "no") != "no"):
        continue
    for a, b in zip(way["nodes"], way["nodes"][1:]):
        if a == b or not usable(nodes[a]) or not usable(nodes[b]):
            continue
        # Retain OSM node identity. Two roads crossing on different levels
        # do not form a junction unless OSM supplies a common node.
        adjacent[a].add(b)
        adjacent[b].add(a)
        edges[tuple(sorted((a, b)))] = tags.get("name", "")

seed = next(a for (a, b), name in edges.items() if name == seed_road)
connected = {seed}
queue = [seed]
while queue:
    for node in adjacent[queue.pop()] - connected:
        connected.add(node)
        queue.append(node)

index = {key: i for i, key in enumerate(sorted(connected))}
result = {
    "source": "© OpenStreetMap contributors, ODbL 1.0",
    "license": "https://www.openstreetmap.org/copyright",
    "nodes": [[nodes[key]["lat"], nodes[key]["lon"]] for key in index],
    "edges": [[index[a], index[b], name] for (a, b), name in edges.items() if a in index],
}
# The college roads are restricted. Keep a separate walking branch for
# authorised users, attached only at the main entrance. Never use it as
# a through route or add these roads to the driving network.
if campus == "ksas":
    ways = {w["id"]: w for w in source["elements"] if w["type"] == "way"}
    branch = [ways[i] for i in (500518656, 1116255653, 500518654,
                                1353645333, 1353645334, 1353645335)]
    gate = 4915520375
    internal = {n for w in branch for n in w["nodes"]}
    assert internal & connected == {gate}
    result["college"] = {
        "firstEdge": len(result["edges"]),
        "gate": index[gate],
        "area": [[nodes[i]["lat"], nodes[i]["lon"]] for i in ways[500518657]["nodes"]],
    }
    for element in branch + [nodes[n] for n in internal]:
        tags = element.get("tags", {})
        assert tags.get("access") in (None, "private") and tags.get("foot") not in blocked
        assert tags.get("locked") != "yes" and tags.get("barrier") not in barriers
        assert tags.get("oneway:foot", "no") == "no"
    for n in sorted(internal - connected):
        index[n] = len(index)
        result["nodes"].append([nodes[n]["lat"], nodes[n]["lon"]])
    for w in branch:
        for a, b in zip(w["nodes"], w["nodes"][1:]):
            result["edges"].append([index[a], index[b], "KAB / KZ"])

target = Path(__file__).resolve().parents[1] / f"assets/data/{campus}_walk.json"
target.parent.mkdir(exist_ok=True, parents=True)
target.write_text(json.dumps(result, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
print(len(index), "connected nodes,", len(result["edges"]), "walking segments")
