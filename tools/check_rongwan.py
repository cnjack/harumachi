"""Exercise the shipped Chinese script, including hard-coded prompts and alternate routes."""
import argparse
import hashlib
from pathlib import Path
import json
import re

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
foreign = re.compile(
    r"被炉|暖帘|大阪|北海道|东京|京都|青海駅|关西|黄瓜：空 |河边河边|河童|土曜|昭和|晴天布偶|和服|神社|晴町|晴川|夏祭|祭典|七夕|花火|盆舞|盂兰|短册|浴衣|丁目|小町|南町|江户|"
    r"和子|田中|千鹤|健一|澪|千代|榉树|小祠|绘马|味噌|天妇罗|榉叶|和纸(?!网|面|包|条|袋|笔|杯)|[町祭焼ぁ-ゟァ-ヿ円駅]"
)
errors = []
for p in [ROOT / "art/manifests/voice_lines.json", *sorted((GAME / "data").glob("*.json")), *sorted((GAME / "scripts").rglob("*.gd"))]:
    if "tests" in p.parts or "tools" in p.parts or p.name == "model_diversity.json":
        continue
    for line_no, line in enumerate(p.read_text().splitlines(), 1):
        if not line.lstrip().startswith("#") and foreign.search(line) and (p.name != "voice_lines.json" or line.strip().startswith('"text"')):
            errors.append(f"{p.relative_to(ROOT)}:{line_no} {line.strip()[:110]}")
prologue = json.loads((GAME / "data/prologue.json").read_text())["panels"]
memory = json.loads((GAME / "data/story_fragments.json").read_text())["items"]
for frames, cues in [(prologue, ["德宏","榕湾寨","信箱","夏天"]), (memory, ["榕树","明年","夜市"])]:
    if len(frames) != len(cues) or any(cue not in row["text"] for cue, row in zip(cues, frames)):
        errors.append(f"Narrative cues missing {cues}")
    for row in frames:
        if not (GAME / "assets/ui/prologue" / (row["img"] + ".jpg")).is_file():
            errors.append(row["img"])
if len({r["img"] for r in prologue + memory}) != 7:
    errors.append("The four present-day views and three memories must be distinct.")
if 'config/custom_user_dir_name="晴町日常"' not in (GAME / "project.godot").read_text():
    errors.append("Save directory changed")


def check_assets():
    """Verify the shipped assets from a checkout with LFS. No Blender or private originals needed."""
    import sys

    import numpy as np
    import soundfile as sf
    from PIL import Image

    sys.path.insert(0, str(ROOT / "art/tools/voice"))
    import gen_voice_lines as voice

    manifests = ROOT / "art/manifests"

    def read(path):
        return json.loads(path.read_text(encoding="utf-8"))

    def check(condition, context):
        if not condition:
            errors.append(str(context))

    def check_hash(path, expected):
        if not path.is_file():
            errors.append(f"Missing {path.relative_to(ROOT)}")
            return
        check(hashlib.sha256(path.read_bytes()).hexdigest() == expected,
              f"Content mismatch {path.relative_to(ROOT)}")

    lines = read(manifests / "voice_lines.json")["lines"]
    cast = read(manifests / "voice_cast.json")["cast"]
    active = {f"{who}/{voice.md5(text)}" for who, _, text in voice.collect() if cast.get(who)}
    voice_dir = GAME / "assets/audio/voice"
    files = {path.relative_to(voice_dir).with_suffix("").as_posix() for path in voice_dir.rglob("*.ogg")}
    for key in sorted((active ^ lines.keys()) | (active ^ files)):
        errors.append(f"Voice script, manifest or Ogg mismatch for {key}")
    for key, entry in lines.items():
        path = ROOT / entry["file"]
        check(path == voice_dir / f"{key}.ogg" and key == entry["who"] + "/" + voice.md5(entry["text"]), key)
        check(path.with_suffix(".ogg.import").is_file(), f"Missing import for {key}")
        check(entry.get("pause_ok", True) and entry["cer"] <= .3, f"Review transcript for {key}")
        if not path.exists():
            continue
        data, rate = sf.read(path)
        check(data.size and np.isfinite(data).all() and np.abs(data).max() > .02
              and abs(len(data) / rate - entry["seconds"]) < .09, f"Review audio for {key}")

    images = [i for i in read(manifests / "images_codex.json")["images"] if i.get("series") == "rongwan"]
    check(len({row["file"] for row in images}) >= 34, "Incomplete Rongwan illustration register")
    for row in images:
        path = ROOT / row["file"]
        check_hash(path, row["sha256"])
        check((ROOT / row["prompt"]).is_file(), row["prompt"])
        check(Path(str(path) + ".import").is_file(), f"Missing import for {row['file']}")
        if path.exists():
            with Image.open(path) as image:
                check(list(image.size) == row["size"], row["file"])
                image.verify()

    stats = GAME / "assets/models/_stats"
    audit, level = read(stats / "_audit.json"), read(stats / "_level.json")
    check(set(audit["models"]) == set(level) == {p.stem for p in stats.parent.glob("*.glb")},
          "The model inventory, level and audit reports disagree")
    check(all(audit["checks"].values()) and not audit["errors"], "Model audit reported errors")
    models = read(manifests / "models_rongwan.json")["assets"]
    check(len(models) >= 16, "Missing Rongwan models")
    for name, row in models.items():
        check_hash(ROOT / row["file"], row["sha256"])
        check(row["sha256"] == level[name]["source_sha256"] == audit["models"][name]["sha256"]
              == read(stats / f"{name}.json")["sha256"], f"Stale model measurements for {name}")
    for part, key in [("walk", "footprint_sha256"), ("camera", "camera_sha256")]:
        check_hash(GAME / f"assets/collision/Y01_root_{part}.tres", models["Y01_banyan"][key])
    for key in ("engraving_masks_rongwan", "plaza_signage_rongwan"):
        for row in read(manifests / f"{key}.json")["assets"]:
            check_hash(ROOT / row["mask"], row["sha256"])
    print(f"Checked {len(lines)} voice clips, {len(images)} images and {len(models)} models.")


parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("--assets", action="store_true", help="Decode voice clips and verify LFS assets and manifests")
if parser.parse_args().assets:
    check_assets()
print(*errors, sep="\n")
print(f"{len(errors)} issues in the village script and artwork references.")
raise SystemExit(bool(errors))
