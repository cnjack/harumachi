"""Package and verify the hand tools and small props in the garden, pond and run.

The optional --pack step only needs Pillow and local Hyper3D originals. No
mesh editing, decimation or baking. Pivots are measured on the Rodin GLBs.
"""
from argparse import ArgumentParser
import json
from pathlib import Path

from field_animals import ROOT, check, package, register

RAW = ROOT / "art/models/raw/handwork"
INDEX = ROOT / "art/manifests/models_handwork.json"
KEYS = ["pole", "reel", "float", "trowel", "can", "scoop", "egg", "grain",
        "earth", "spout", "basket", "leaf", "lotus", "mash", "greens", "seedling"]


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--pack", action="store_true")
    parser.add_argument("--register", nargs=2, type=Path, metavar=("LEVELS", "AUDIT"))
    args = parser.parse_args()
    if args.pack:
        rows = [package(key, RAW, "HW_") for key in KEYS]
    else:
        rows = json.loads(INDEX.read_text())
    check(rows, KEYS, RAW, "HW_", 15000)
    if args.pack:
        INDEX.write_text(json.dumps(rows, indent=2, ensure_ascii=False) + "\n")
    if args.register:
        register(rows, *args.register, RAW, "HW_", "Original Rodin geometry. Runtime grip and mounting points in FieldProps.")
