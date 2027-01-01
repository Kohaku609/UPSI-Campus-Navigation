"""Generate a small vector backdrop from the same OSM extract as the walking graph."""
import json
from pathlib import Path
import sys
from campus_bounds import extract_settings

if len(sys.argv) != 3 or sys.argv[2] != "intercampus":
    sys.exit("Usage: python tool/build_campus_map.py .work/both.json intercampus")
campus, inside, _ = extract_settings()


def feature(tags):
    if "building" in tags and tags["building"] != "no":
        return "building"
    if tags.get("natural") == "water":
        return "water"
    if tags.get("natural") in {"wood", "scrub", "heath"} or tags.get(
        "landuse"
    ) in {"grass", "recreation_ground", "orchard"} or tags.get("leisure") == "pitch":
        return "green"
    if tags.get("waterway") in {"river", "stream"}:
        return "river"
    if tags.get("highway") in {"footway", "pedestrian", "steps", "path", "cycleway"}:
        return "path"
    if tags.get("highway") in {
        "service", "residential", "unclassified", "primary", "primary_link",
        "secondary", "secondary_link", "tertiary", "tertiary_link", "living_street",
    }:
        return "street"
    return None


data = json.loads(Path(sys.argv[1]).read_text(encoding="utf-8"))["elements"]
nodes = {n["id"]: [n["lat"], n["lon"]] for n in data if n["type"] == "node"}
layers = {}
main_roads = []
for way in data:
    if way["type"] != "way":
        continue
    kind = feature(way.get("tags", {}))
    if not kind:
        continue
    points = [nodes[node] for node in way["nodes"]]
    if kind in {"green", "building", "water"} and points[0] != points[-1]:
        continue
    if not any(inside(y, x) for y, x in points):
        continue
    layer = layers.setdefault(kind, [])
    if kind == "street" and way["tags"]["highway"].split("_")[0] in {
        "primary", "secondary", "tertiary",
    }:
        main_roads.append(len(layer))
    layer.append(points)
result = {
    "source": "© OpenStreetMap contributors, ODbL 1.0",
    "license": "https://opendatacommons.org/licenses/odbl/1-0/",
    "layers": layers,
    "mainRoads": main_roads,
}
output = Path(__file__).resolve().parents[1] / f"assets/data/{campus}_basemap.json"
output.write_text(json.dumps(result, ensure_ascii=False, separators=(",", ":")) + "\n", encoding="utf-8")
print({key: len(values) for key, values in layers.items()})
