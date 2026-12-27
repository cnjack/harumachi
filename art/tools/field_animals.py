"""Package Hyper3D field animals and supplies without touching topology, vertices or UVs.

Run with --pack and the local Rodin originals to rebuild. With no arguments,
check the delivered GLBs against the provenance manifest. Pillow is needed
only for the texture conversion. All sizes and poses are applied in Godot.
"""
from argparse import ArgumentParser
from hashlib import sha256
from pathlib import Path
from struct import pack, unpack_from
import io
import json

ROOT = Path(__file__).resolve().parents[2]
RAW = ROOT / "art/models/raw/fourways"
GAME = ROOT / "game/assets/models"
INDEX = ROOT / "art/manifests/models_field_animals.json"
BIRDS = ["hen_rice", "hen_longan", "hen_bean", "chick", "duck"]
SUPPLIES = ["hen_nest", "compost", "feed_basin", "net_float"]
SHOAL = ["fish_crucian", "fish_carp", "fish_tilapia", "fish_lotus", "fish_loach", "pond_shrimp"]


def digest(data):
    return sha256(data).hexdigest()


def split(data):
    magic, version, length, size, kind = unpack_from("<4sIII4s", data)
    assert (magic, version, length, kind) == (b"glTF", 2, len(data), b"JSON")
    doc = json.loads(data[20:20+size])
    count, kind = unpack_from("<I4s", data, 20+size)
    assert kind == b"BIN\0" and count == len(data)-28-size
    assert len(doc["meshes"]) == len(doc["materials"]) == len(doc["images"]) == 1
    assert len(doc["meshes"][0]["primitives"]) == 1
    assert doc["images"][0]["bufferView"] == len(doc["bufferViews"])-1
    view = doc["bufferViews"][-1]
    assert 0 <= count - view["byteOffset"] - view["byteLength"] <= 3
    return doc, data[28+size:], view


def chunk(kind, data, pad=b"\0"):
    data += pad * (-len(data) % 4)
    return pack("<I4s", len(data), kind) + data


def package(key, raw=RAW, prefix="FW_"):
    from PIL import Image
    folder = raw / key
    job = json.loads((folder / "job.json").read_text())
    assert job["status"] == "completed" and job["key"] == key
    source = (folder / "model.glb").read_bytes()
    doc, payload, view = split(source)
    geometry = payload[:view["byteOffset"]]
    texture = Image.open(io.BytesIO(payload[len(geometry):])).convert("RGB")
    texture.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
    png = io.BytesIO()
    texture.save(png, "PNG")
    view["byteLength"] = png.tell()
    doc["buffers"][0]["byteLength"] = len(geometry) + png.tell()
    doc["images"][0].update(name="coat", mimeType="image/png")
    ink = doc["materials"][0]
    # Rodin supplies a shaded atlas in the emission slot. It should receive
    # sunlight and shadows at the pond, rather than glow after dark.
    atlas = ink.pop("emissiveTexture")
    ink.pop("emissiveFactor", None)
    ink["pbrMetallicRoughness"] = dict(baseColorTexture=atlas, metallicFactor=0, roughnessFactor=1)
    header = json.dumps(doc, separators=(",", ":")).encode()
    body = chunk(b"JSON", header, b" ") + chunk(b"BIN\0", geometry + png.getvalue())
    model = pack("<4sII", b"glTF", 2, len(body)+12) + body
    dest = GAME / (prefix + key + ".glb")
    dest.write_bytes(model)
    return dict(key=key, source=job["display_url"], generation_id=job["generation_id"],
                params=job["params"], source_sha256=digest(source), geometry_sha256=digest(geometry),
                path=dest.relative_to(ROOT).as_posix(), sha256=digest(model),
                texture=list(texture.size), texture_sha256=digest(png.getvalue()),
                triangles=doc["accessors"][doc["meshes"][0]["primitives"][0]["indices"]]["count"] // 3)


def check(rows, keys=BIRDS + SHOAL + SUPPLIES, raw=RAW, prefix="FW_", minimum=36000):
    assert [r["key"] for r in rows] == keys
    assert len({r["generation_id"] for r in rows}) == len(rows)
    for r in rows:
        assert r["source"] == "https://hyper3d.ai/workspace/rodin/" + r["generation_id"]
        assert r["params"]["mesh_mode"] == "Raw"
        dest = GAME / (prefix + r["key"] + ".glb")
        model = dest.read_bytes()
        assert ROOT / r["path"] == dest and digest(model) == r["sha256"]
        doc, payload, view = split(model)
        geometry = payload[:view["byteOffset"]]
        assert digest(geometry) == r["geometry_sha256"]
        assert digest(payload[len(geometry):][:view["byteLength"]]) == r["texture_sha256"]
        assert doc["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"] == 0
        prim = doc["meshes"][0]["primitives"][0]
        assert doc["accessors"][prim["indices"]]["count"] == 3*r["triangles"]
        # The request is a target. The slatted bin came back above that budget.
        assert r["triangles"] >= r["params"]["quality_override"] >= minimum
        origin = raw / r["key"] / "model.glb"
        if origin.exists():
            src = origin.read_bytes()
            old, buf, tex = split(src)
            assert digest(src) == r["source_sha256"] and geometry == buf[:tex["byteOffset"]]
            for key in ["meshes", "nodes", "accessors"]:
                assert old[key] == doc[key]
    print(f'{len(rows)} Hyper3D models, {sum(r["triangles"] for r in rows)} triangles')


def register(rows, measurements, overview, raw=RAW, prefix="FW_",
             note="Original Rodin scale and pivot. FieldAnimal and TrailArt fit at runtime."):
    """Merge independently measured assets, preserving unrelated checkout dates."""
    levels = json.loads(measurements.read_text())
    audit = json.loads(overview.read_text())
    assert not audit["errors"] and all(audit["checks"].values())
    stats = GAME / "_stats"
    config = ROOT / "art/models/game_assets.json"
    assets = json.loads(config.read_text())
    previous = json.loads((stats / "_level.json").read_text())
    old = json.loads((stats / "_audit.json").read_text())
    models = audit["models"]
    assert set(levels) == {prefix + row["key"] for row in rows}
    assert set(models) == {p.stem for p in GAME.glob("*.glb")}
    for name, item in old["models"].items():
        if name in levels:
            continue
        assert models[name]["sha256"] == item["sha256"]
        models[name] = item

    def save(path, data):
        path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")

    for row in rows:
        name = prefix + row["key"]
        m = models[name]
        source = ROOT / row["path"]
        assert levels[name]["source_sha256"] == m["sha256"] == row["sha256"]
        assert m["triangles"] == row["triangles"]
        model = raw / "exports" / source.name
        model.parent.mkdir(exist_ok=True)
        model.write_bytes(source.read_bytes())
        spec = dict(src=model.relative_to(ROOT / "art/models").as_posix(), tex=max(row["texture"]),
                    provider="Hyper3D Rodin", source_page=row["source"], preserve_parts=True,
                    preserve_origin=True, level=False, image_format="AUTO",
                    note=note)
        assets["assets"][name] = spec
        save(stats / (name + ".json"), dict(id=name, src=spec["src"], provider=spec["provider"],
             tris=m["triangles"], sha256=m["sha256"], bytes=source.stat().st_size,
             preserve_parts=True, origin_preserved=True, tex=spec["tex"],
             godot_size_m_xyz=[round(value, 4) for value in m["size_m"]]))
    previous.update(levels)
    old.update(audit)
    save(config, assets)
    (stats / "_level.json").write_text(json.dumps(previous, indent=2, sort_keys=True) + "\n")
    (stats / "_audit.json").write_text(json.dumps(old, indent=2))


if __name__ == "__main__":
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("--pack", action="store_true")
    parser.add_argument("--register", nargs=2, type=Path, metavar=("LEVELS", "AUDIT"))
    options = parser.parse_args()
    if options.pack:
        result = [package(k) for k in BIRDS + SHOAL + SUPPLIES]
        check(result)
        INDEX.write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n")
    else:
        result = json.loads(INDEX.read_text())
        check(result)
    if options.register:
        register(result, *options.register)
