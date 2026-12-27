"""Blender 5.2. Reduce the original Rodin skinned surfaces before clip editing.
Run with -- mio [more character ids]. Fold UV splits back into corners, and
keep the artist's atlas, skeleton and original 8-influence vertex groups.
"""
from pathlib import Path
import hashlib
import json
import sys
import struct
import tempfile

import bpy
import bmesh
import numpy as np

RAW = Path(__file__).resolve().parents[2] / 'models/raw/rongwan_village'


def mesh_only(path, out):
    # Leave the skin and its bind information intact. The animation samples
    # will go through directly, without FBX Euler conversion or resampling.
    buf = path.read_bytes()
    n = struct.unpack_from('<I', buf, 12)[0]
    data = json.loads(buf[20:20+n])
    del data['animations']
    names = [data['nodes'][i]['name'] for i in data['skins'][0]['joints']]
    encoded = json.dumps(data, separators=(',', ':')).encode()
    encoded += b' ' * (-len(encoded) % 4)
    out.write_bytes(struct.pack('<4sIIII', b'glTF', 2, len(buf)-n+len(encoded),
                                len(encoded), 0x4e4f534a)+encoded+buf[20+n:])
    return names, hashlib.sha256(buf).hexdigest()


def reduce(who, raw=RAW, budget=87000):
    folder = raw / (who + '-rig')
    src = folder / 'base_basic_pbr.glb'
    bpy.ops.wm.read_factory_settings(use_empty=True)
    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td) / 'bind.glb'
        bones, digest = mesh_only(src, tmp)
        bpy.ops.import_scene.gltf(filepath=str(tmp), merge_vertices=True, bone_heuristic='BLENDER')
    obj, = [o for o in bpy.context.scene.objects if o.type == 'MESH' and o.vertex_groups]
    # Preserve UV seams on loop data. No decimation across disconnected parts.
    obj.modifiers.clear()
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=0.000002)
    bm.to_mesh(obj.data)
    bm.free()
    source = len(obj.data.polygons)
    mod = obj.modifiers.new('Game topology', 'DECIMATE')
    mod.ratio = min(1., float(budget) / source)
    mod.use_collapse_triangulate = True
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=mod.name)
    m = obj.data
    m.transform(obj.matrix_world)
    m.update()
    xyz = np.empty(len(m.vertices)*3, np.float32)
    n = np.empty_like(xyz)
    m.vertices.foreach_get('co', xyz)
    m.vertices.foreach_get('normal', n)

    def up(data):
        return data.reshape(-1, 3)[:, [0, 2, 1]] * np.float32([1, 1, -1])

    uv = np.empty(len(m.loops)*2, np.float32)
    m.uv_layers.active.data.foreach_get('uv', uv)
    uv = uv.reshape(-1, 2)
    uv[:, 1] = 1. - uv[:, 1]
    vi = np.empty(len(m.loops), np.int32)
    m.loops.foreach_get('vertex_index', vi)
    assert all(p.loop_total == 3 for p in m.polygons)
    # One record per vertex and UV island. Keep eight highest weights here,
    # pack four normalized influences for Godot at the last conversion step.
    group = {v.index: bones.index(v.name) for v in obj.vertex_groups if v.name in bones}
    ids = np.zeros((len(m.vertices), 8), np.int32)
    weights = np.zeros(ids.shape, np.float32)
    for v in m.vertices:
        pairs = sorted(((a.weight, group[a.group]) for a in v.groups
                        if a.group in group and a.weight > 0.), reverse=True)[:8]
        assert pairs, (who, v.index)
        for i, (w, g) in enumerate(pairs):
            weights[v.index, i] = w
            ids[v.index, i] = g
    np.savez(folder/'surface.npz', pos=up(xyz), normal=up(n), uv=uv, vi=vi,
             bones=bones, ids=ids, weights=weights, source_hash=digest)
    print('REDUCED', who, source, '->', len(m.polygons), 'triangles', up(xyz).min(0), up(xyz).max(0))


if __name__ == '__main__':
    for key in sys.argv[sys.argv.index('--')+1:]:
        reduce(key)
