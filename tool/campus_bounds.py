"""Bounds (west, south, east, north) and a known road in each campus network."""
import sys

EXTRACTS = {
    "intercampus": (101.5020, 3.6765, 101.5480, 3.7370, None),
    "ksajs": (101.5165, 3.6765, 101.5350, 3.6950, "Lingkaran Budiman"),
    "ksas": (101.5120, 3.7100, 101.5480, 3.7370, "Bulatan 2"),
}


def extract_settings():
    name = sys.argv[2] if len(sys.argv) > 2 else "ksajs"
    west, south, east, north, seed = EXTRACTS[name]

    def inside(lat, lon):
        return south <= lat <= north and west <= lon <= east

    return name, inside, seed
