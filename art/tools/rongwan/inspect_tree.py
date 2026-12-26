"""Embed the real courtyard GLBs and the repository's Three.js modules in one offline inspection page."""
import argparse
from base64 import b64encode
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
THREE = ROOT / "art/library/vendor/three"
MODELS = ROOT / "game/assets/models"
MODULES = {
    "core": "build/three.core.js",
    "three": "build/three.module.js",
    "geometry": "examples/jsm/utils/BufferGeometryUtils.js",
    "gltf": "examples/jsm/loaders/GLTFLoader.js",
    "orbit": "examples/jsm/controls/OrbitControls.js",
}


def embedded_imports():
    imports = {}
    for key, rel in MODULES.items():
        source = (THREE / rel).read_text()
        # A data URL has no relative path for bare ES module dependencies.
        source = source.replace("'./three.core.js'", "'core'")
        source = source.replace("'../utils/BufferGeometryUtils.js'", "'geometry'")
        imports[key] = "data:text/javascript;base64," + b64encode(source.encode()).decode()
    return json.dumps({"imports": imports})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    html = Path(__file__).with_name("tree.template.html").read_text()
    html = html.replace("{{license}}", (THREE / "LICENSE").read_text())
    html = html.replace("{{imports}}", embedded_imports())
    for model in ["T05_old_shade_tree", "Y01_banyan", "A12_bench"]:
        glb = (MODELS / (model + ".glb")).read_bytes()
        if glb[:4] != b"glTF":
            raise ValueError(f"Fetch the Git LFS object for {model}")
        html = html.replace("{{" + model + "}}", b64encode(glb).decode())
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(html)


if __name__ == "__main__":
    main()
