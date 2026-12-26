"""Cook camera-only geometry for the new load-bearing parts. No leaves or fine tendrils."""
import hashlib
from pathlib import Path
import numpy as np
import trimesh

root = Path(__file__).resolve().parents[3]
src = root / "game/assets/models/Y01_banyan.glb"
scene = trimesh.load(src, force='scene', merge_primitives=True)
surfaces = []
for node in scene.graph.nodes_geometry:
    if node.startswith(('Buttress_', 'Fig_Limbs', 'Fig_Basal')):
        matrix, name = scene.graph[node]
        m = scene.geometry[name].copy().apply_transform(matrix)
        m.merge_vertices(merge_tex=True, merge_norm=True)
        if node.startswith("Buttress"):
            # Preserve the exterior envelope even around knotted and open roots.
            rings = []
            y = m.vertices[:,1]
            cuts = np.linspace(y.min(),y.max(),16)
            angles = np.arange(10) * 2 * np.pi / 10
            dirs = np.stack((np.cos(angles),np.sin(angles)),axis=1)
            for i,h in enumerate(cuts):
                points = m.vertices[abs(y-h) < (cuts[1]-cuts[0])*.58][:,[0,2]]
                outline = points[np.argmax(points @ dirs.T,axis=0)]
                rings.extend((x,h,z) for x,z in outline)
            faces = []
            for i in range(len(cuts)-1):
                for j in range(10):
                    a,b=i*10+j,i*10+(j+1)%10
                    faces.extend([(a,a+10,b),(b,a+10,b+10)])
            m = trimesh.Trimesh(rings,faces)
            m.update_faces(m.nondegenerate_faces())
            surfaces.append(m)
        else:
            # Give the columns their own simplification budget; they have
            # much less area than the canopy but sit right beside the camera.
            target = 1720 if node=='Fig_Basal' else 1419
            surfaces.append(m.simplify_quadric_decimation(face_count=target))
assert len(surfaces)==5
mesh = trimesh.util.concatenate(surfaces)
print("Rigid proxy faces", len(mesh.faces))
assert len(mesh.faces) <= 4000
points = ','.join('%.6f' % x for x in mesh.triangles[:,::-1].reshape(-1))
(root/'game/assets/collision/Y01_root_camera.tres').write_text(
    '[gd_resource type="ConcavePolygonShape3D" format=3]\n\n[resource]\n'
    f'data = PackedVector3Array({points})\nbackface_collision = true\n'
    f'metadata/visual_bark_sha256 = "{hashlib.sha256(src.read_bytes()).hexdigest()}"\n'
    f'metadata/camera_proxy_triangles = {len(mesh.faces)}\n')

# A round exclusion zone sized for the broadest root would also fence in
# empty tiles on the way to the two benches. Fit the actual low footprint.
from scipy.spatial import ConvexHull

trunk = src.with_name('T05_old_shade_tree.glb')
original = trimesh.load(trunk, force='scene', merge_primitives=True)
feet = []
for model in [scene, original]:
    for node in model.graph.nodes_geometry:
        if not node.startswith(('Trunk', 'Buttress_', 'Fig_Basal')):
            continue
        matrix, name = model.graph[node]
        xyz = model.geometry[name].copy().apply_transform(matrix).vertices
        feet.extend(xyz[(xyz[:,1] >= 0) & (xyz[:,1] < .74)][:,[0,2]])
feet = np.asarray(feet)
perimeter = feet[ConvexHull(feet).vertices]
assert 6 <= len(perimeter) <= 64
shape = [(x,h,z) for x,z in perimeter for h in (0.,.7)]
data = ','.join('%.6f' % x for x in np.ravel(shape))
(root/'game/assets/collision/Y01_root_walk.tres').write_text(
    '[gd_resource type="ConvexPolygonShape3D" format=3]\n\n[resource]\n'
    f'points = PackedVector3Array({data})\nmargin = 0.004\n'
    f'metadata/visual_bark_sha256 = "{hashlib.sha256(src.read_bytes()).hexdigest()}"\n'
    f'metadata/old_trunk_sha256 = "{hashlib.sha256(trunk.read_bytes()).hexdigest()}"\n')
print('Root footprint',len(perimeter),'points')
