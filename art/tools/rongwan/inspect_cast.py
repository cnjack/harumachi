"""Build an offline GLB motion viewer for the seven playable village models.

Run on a checkout with Git LFS objects. No raw downloads or running server needed.
"""
import argparse
from base64 import b64encode
from hashlib import sha256
import json
from pathlib import Path

from inspect_tree import ROOT, THREE, embedded_imports

CAST = {
    "mio": ("玉香", "奶白短衫衬着青蓝筒裙，短发上别一朵鸡蛋花。"),
    "sora": ("林川", "靛蓝开衫、白背心和浅色长裤，穿着球鞋回来过夏天。"),
    "ren": ("阿松", "头巾在脑后打了个结，烤面包时系一条长围裙。"),
    "haru": ("春婆婆", "银发挽在脑后，紫色筒裙的下摆织了两道花边。"),
    "kazuko": ("兰姨", "守着小卖部，珊瑚色的短袖外头罩一件砖红围裙。"),
    "tanaka": ("岩伯", "肩上搭着毛巾，宽松的裤脚收在靴子里。"),
    "aoi": ("豆豆", "黄衫配翠绿背带裤，头发上也有朵小花。"),
}


def build(output):
    page = Path(__file__).with_name("cast.template.html").read_text()
    page = page.replace("{{license}}", (THREE / "LICENSE").read_text())
    page = page.replace("{{imports}}", embedded_imports())
    catalog = json.loads((ROOT / "art/manifests/models_village.json").read_text())
    roster = {}
    for actor, (name, description) in CAST.items():
        row = catalog["assets"]["RV_" + actor]
        portrait = (ROOT / "game/assets/ui/portraits" / (actor + "_neutral.png")).read_bytes()
        if not portrait.startswith(b"\x89PNG"):
            raise ValueError(f"Fetch Git LFS portrait for {name}")
        roster[actor] = dict(name=name, text=description, height=row["dimensions_m"][1],
                             bones=row["bones"], presets=row["presets"],
                             portrait="data:image/png;base64," + b64encode(portrait).decode(),
                             model=catalog["sources"][actor]["display_url"],
                             rig=catalog["sources"][actor + "-rig"]["display_url"])
    page = page.replace("{{actors}}", json.dumps(roster, ensure_ascii=False))
    prefix, suffix = page.split("{{models}}")
    output.parent.mkdir(exist_ok=True, parents=True)
    with output.open("w") as f:
        f.write(prefix)
        for actor in CAST:
            row = catalog["assets"]["RV_" + actor]
            glb = (ROOT / row["file"]).read_bytes()
            if glb[:4] != b"glTF" or sha256(glb).hexdigest() != row["sha256"]:
                raise ValueError(f"Check the Git LFS object and catalog for {actor}")
            f.write(f'<script id="glb-{actor}" type="application/octet-stream">')
            f.write(b64encode(glb).decode())
            f.write('</script>\n')
        f.write(suffix)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    build(parser.parse_args().output)
