"""Package and verify the harvestable crops, their supports, the sickle and bare soil.

The optional --pack step only needs Pillow and local Hyper3D originals. No
mesh editing, decimation or baking. Pivots are measured on the Rodin GLBs.
"""
from argparse import ArgumentParser
import json
from pathlib import Path

from field_animals import ROOT, check, package, register

RAW = ROOT / "art/models/raw/cropland"
INDEX = ROOT / "art/manifests/models_cropland.json"
KEYS = ["radish","carrot","tomato","cucumber","corn","onion","potato","edamame","eggplant","pumpkin","watermelon","strawberry","sunflower","wheat","soil","vine","bush","stalk","runner","stem","sickle","desk","house","drinker","rice"]


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--pack", action="store_true")
    parser.add_argument("--register", nargs=2, type=Path, metavar=("LEVELS", "AUDIT"))
    args = parser.parse_args()
    if args.pack:
        rows = [package(key, RAW, "CL_") for key in KEYS]
    else:
        rows = json.loads(INDEX.read_text())
    check(rows, KEYS, RAW, "CL_", 18000)
    if args.pack:
        INDEX.write_text(json.dumps(rows, indent=2, ensure_ascii=False) + "\n")
    if args.register:
        register(rows, *args.register, RAW, "CL_", "Original Rodin geometry. Runtime grip and mounting points in CropPlant.")
