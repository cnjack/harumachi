"""Transfer the village Rodin jump onto Sora, without moving the collision root twice."""
from motion import MODELS, Reader, Rotation, np


def sole_height(rig, pose):
    height = np.full(len(pose), np.inf)
    matrix = pose @ np.linalg.inv(rig.rest)
    for node in rig.nodes:
        if 'skin' not in node:
            continue
        for part in rig.doc['meshes'][node['mesh']]['primitives']:
            a = part['attributes']
            v = rig.read(a['POSITION'])
            take = v[:, 1] < .16
            if not take.any():
                continue
            v = np.column_stack([v[take], np.ones(take.sum())])
            j, w = (rig.read(a[k])[take] for k in ['JOINTS_0', 'WEIGHTS_0'])
            for i, mat in enumerate(matrix):
                y = np.einsum('nkb,nb,nk->n', mat[j, 1], v, w)
                height[i] = min(height[i], y.min())
    assert np.isfinite(height).all()
    return height


def transfer():
    src, dst = [Reader(MODELS / f'RV_{n}.glb') for n in ('ren', 'sora')]
    assert src.names == dst.names and src.parents == dst.parents
    _, t, q = src.clip('jump')
    # Frame 19 leaves the ground, 33 touches down. Shorten anticipation and
    # recovery. Hold frame 33 for a longer drop, resuming on actual contact.
    idx = np.arange(11, 44)
    seconds = np.interp(idx, [11, 19, 33, 43], [0., .15, .60, .86])
    pose = src.frames(t[idx], q[idx])
    world = pose[:, :, :3, :3] @ src.rest[:, :3, :3].transpose(0, 2, 1) @ dst.rest[:, :3, :3]
    local = world.copy()
    for i, p in enumerate(dst.parents):
        if p >= 0:
            local[:, i] = world[:, p].transpose(0, 2, 1) @ world[:, i]
    rot = Rotation.from_matrix(local.reshape(-1, 3, 3)).as_quat().reshape(len(idx), -1, 4)
    for i in range(1, len(idx)):
        rot[i, (rot[i] * rot[i-1]).sum(axis=1) < 0] *= -1
    trans = np.tile(dst.t, (len(idx), 1, 1))
    trans[:, 0] += (t[idx, 0] - src.t[0]) * dst.t[0, 1] / src.t[0, 1]
    # Retain the tuck, but let CharacterBody3D own the ballistic displacement.
    y = sole_height(dst, dst.frames(trans, rot))
    phase = np.clip((idx - 19.) / 14., 0., 1.)
    arc = .20 * 4 * phase * (1 - phase)
    trans[:, 0, 1] += np.where((idx <= 19) | (idx >= 33), .002 - y, -np.minimum(arc, y))
    out = MODELS.parent / 'motion' / 'sora_jump.tres'
    out.parent.mkdir(exist_ok=True)
    with out.open('w') as f:
        print('[gd_resource type="Animation" format=3]\n\n[resource]\nresource_name = "jump"\nlength = 0.86', file=f)
        tracks = [('position_3d', 'Hips', trans[:, 0])]
        tracks.extend(('rotation_3d', name, rot[:, i]) for i, name in enumerate(dst.names))
        for i, (kind, name, values) in enumerate(tracks):
            keys = np.column_stack((seconds, np.ones(len(idx)), values))
            print(f'tracks/{i}/type = "{kind}"', file=f)
            print(f'tracks/{i}/path = NodePath("Rig/Skeleton3D:mixamorig_{name}")', file=f)
            print(f'tracks/{i}/keys = PackedFloat32Array(' + ', '.join(f'{v:.7g}' for v in keys.ravel()) + ')', file=f)
    print('Sole heights (metres)', sole_height(dst, dst.frames(trans, rot)).round(3))


if __name__ == '__main__':
    transfer()
