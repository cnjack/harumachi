"""Fit existing stair assets to the village actor's shoulder width and headroom.

Use a clean directory of the three pre-fit GLBs (14cb8a81, LFS materialized).
Vertex positions and normal directions only. Topology, texture atlas and detail
remain those of the original buildings. Axis conventions match veranda.gd.
"""
from pathlib import Path
import sys

from motion import MODELS, Writer, load, np


def fit(key, points, normal, material):
    x, y, z = points.T
    # Expand only the head space, so the floor and all risers stay put.
    def stretch(axis, low, high, amount):
        normal[:, axis] /= np.where((points[:, axis] > low) & (points[:, axis] < high),
                                   1. + amount / (high - low), 1.)
        points[:, axis] += amount * np.clip((points[:, axis] - low) / (high - low), 0., 1.)

    if key == 'granary':
        stretch(0, 1., 1.31, .47)
        stretch(1, 1.62, 2.53, 1.03)
        stretch(2, -.42, .76, .26)
    elif key == 'stilt':
        stretch(1, 2.46, 3.13, .68)
        stretch(2, -.87, -.24, .23)
        stretch(2, -.19, 1.07, .58)
    elif key == 'rental':
        # Extend the final tread past the end of the inner handrail, opening
        # a real right-angle turn onto the upper gallery.
        if material == 'Timber':
            end = (x > 4.68) & (x < 4.71) & (z > 1.67) & (y >= 2.84) & (y < 2.97)
            assert end.sum() == 12
            x[end] += .78
        elif material == 'Oiled hardwood':
            x[(x > 4.63) & (z > 2.37)] += .78
    normal /= np.maximum(1.e-8, np.linalg.norm(normal, axis=1, keepdims=True))


def adapt(key, directory):
    name = 'RV_' + key + '.glb'
    source, buf = load(directory / name)
    assert 'veranda_fit' not in source['asset'].get('extras', {})
    source['asset'].setdefault('extras', {})['veranda_fit'] = 1
    writer = Writer()
    writer.doc, writer.buf = source, bytearray(buf)
    for mesh in source['meshes']:
        if key == 'rental' and mesh['name'] != 'Upper_gallery':
            continue
        for prim in mesh['primitives']:
            def data(attr):
                accessor = source['accessors'][prim['attributes'][attr]]
                view = source['bufferViews'][accessor['bufferView']]
                assert accessor['componentType'] == 5126 and view.get('byteStride', 12) == 12
                return np.frombuffer(writer.buf, '<f4', count=accessor['count'] * 3,
                                     offset=view.get('byteOffset', 0) + accessor.get('byteOffset', 0)).reshape(-1, 3)
            points = data('POSITION')
            fit(key, points, data('NORMAL'), source['materials'][prim['material']]['name'])
            bounds = source['accessors'][prim['attributes']['POSITION']]
            bounds.update(min=points.min(axis=0).tolist(), max=points.max(axis=0).tolist())
    writer.save(MODELS / name)


if __name__ == '__main__':
    for kind in ['rental', 'stilt', 'granary']:
        adapt(kind, Path(sys.argv[1]))
