"""Rongwan model workshop. All design coordinates are metres, Y up, front +Z."""
from collections import defaultdict
from pathlib import Path
import math
import json
import struct
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[3]
MODELS = ROOT / "game/assets/models"
RAW = ROOT / "art/models/raw"
V = Vector
pi = math.pi
sin, cos = math.sin, math.cos


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def color(hexcode):
    return tuple(((c / 255 + .055) / 1.055) ** 2.4 for c in bytes.fromhex(hexcode)) + (1.,)


def material(name, tint, image=None, alpha=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    m.diffuse_color = color(tint)
    m.use_backface_culling = not alpha
    tree = m.node_tree
    shader = tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = m.diffuse_color
    shader.inputs["Roughness"].default_value = .94
    shader.inputs["Specular IOR Level"].default_value = .12
    if image:
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(image), check_existing=True)
        m['rongwan_tint']=list(m.diffuse_color)
        mix = tree.nodes.new("ShaderNodeMixRGB")
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1.
        mix.inputs[2].default_value = m.diffuse_color
        tree.links.new(tex.outputs[0], mix.inputs[1])
        tree.links.new(mix.outputs[0], shader.inputs["Base Color"])
        if alpha:
            tree.links.new(tex.outputs[1], shader.inputs["Alpha"])
            m.surface_render_method = "DITHERED"
    return m


def xyz(p):
    return p[0], -p[2], p[1]


class Batch:
    """Combine like materials, retaining UV scale along curved stems and timber."""
    def __init__(self, name):
        self.name = name
        self.parts = defaultdict(lambda: ([], [], []))

    def geo(self, mat, points, faces, uv):
        verts, polys, coords = self.parts[mat]
        offset = len(verts)
        verts.extend(xyz(p) for p in points)
        polys.extend([i + offset for i in f] for f in faces)
        coords.extend(uv)

    def quad(self, mat, a, b, c, d, uv=None):
        self.geo(mat, [a,b,c,d], [(0,1,2,3)], uv or [(0,0),(1,0),(1,1),(0,1)])

    def box(self, mat, center, size, rotation=(0.,0.,0.)):
        from mathutils import Euler
        m = Euler(rotation).to_matrix()
        dx, dy, dz = V(size) * .5
        pts = [V(center) + m @ V((dx*x,dy*y,dz*z)) for z in (-1,1) for y in (-1,1) for x in (-1,1)]
        for a,b,c,d in [(4,5,7,6),(1,0,2,3),(0,4,6,2),(5,1,3,7),(2,6,7,3),(0,1,5,4)]:
            u, v = (pts[b]-pts[a]).length, (pts[d]-pts[a]).length
            self.quad(mat, pts[a],pts[b],pts[c],pts[d], [(0,0),(u,0),(u,v),(0,v)])

    def stem(self, mat, points, radii, sides=9, ridges=0):
        points = [V(p) for p in points]
        verts, faces, uv = [], [], []
        perp = None
        arc = 0.
        for j,p in enumerate(points):
            tangent = (points[min(len(points)-1,j+1)] - points[max(0,j-1)]).normalized()
            if perp is None:
                perp = tangent.orthogonal()
            perp = (perp - tangent * tangent.dot(perp)).normalized()
            up = tangent.cross(perp)
            if j:
                arc += (p-points[j-1]).length
            for k in range(sides+1):
                a = 2*pi*k/sides
                r = radii[j] * (1+ridges*(.6*sin(a*3+j*.2)+.4*sin(a*5-j*.21)))
                verts.append(p + r*(perp*cos(a) + up*sin(a)))
                uv.append((k/sides,arc*.64))
                if j and k:
                    i = len(verts)-1
                    faces.append((i-sides-2,i-sides-1,i,i-1))
        faces.append(tuple(range(sides-1,-1,-1)))
        faces.append(tuple(range(len(verts)-1-sides,len(verts)-1)))
        self.geo(mat, verts, faces, uv)

    def build(self, smooth=False, bevel=0.):
        vertices, faces, coords, slots = [], [], [], []
        for i,(verts,polys,uv) in enumerate(self.parts.values()):
            faces.extend([idx+len(vertices) for idx in f] for f in polys)
            slots.extend([i]*len(polys))
            vertices.extend(verts)
            coords.extend(uv)
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(vertices, [], faces)
        mesh.update()
        for mat in self.parts:
            mesh.materials.append(mat)
        layer = mesh.uv_layers.new()
        for p,slot in zip(mesh.polygons, slots):
            p.material_index = slot
            p.use_smooth = smooth
        for loop in mesh.loops:
            layer.data[loop.index].uv = coords[loop.vertex_index]
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.collection.objects.link(obj)
        if bevel:
            mod = obj.modifiers.new('Planed edges','BEVEL')
            mod.width = bevel
            mod.segments = 2
            mod.limit_method = 'ANGLE'
        return obj


def raw(key):
    bpy.ops.import_scene.gltf(filepath=str(RAW / (key+"_hyper3d") / 'raw.glb'))
    o = next(o for o in bpy.context.scene.objects if o.type=='MESH')
    o.data.transform(o.matrix_world)
    o.parent = None
    o.matrix_world.identity()
    tree = o.data.materials[0].node_tree
    shader = tree.nodes.get('Principled BSDF')
    # Rodin's unlit preview uses emissive RGB over a black base. Reconnect
    # the original map for scene lighting and Godot's animated materials.
    if shader and shader.inputs['Emission Color'].links:
        shader.inputs['Base Color'].default_value = (1.,1.,1.,1.)
        link = shader.inputs['Emission Color'].links[0]
        tree.links.new(link.from_socket,shader.inputs['Base Color'])
        tree.links.remove(link)
        shader.inputs['Emission Strength'].default_value = 0.
    if shader:
        shader.inputs['Metallic'].default_value = 0.
        shader.inputs['Roughness'].default_value = .94
    return o


def export(name):
    bpy.ops.export_scene.gltf(filepath=str(MODELS / (name+'.glb')), export_format='GLB',
        export_apply=True, export_animations=False, export_extras=True, export_yup=True,
        export_materials='EXPORT', export_image_format='AUTO')
    # The Blender glTF exporter does not preserve MixRGB factors in every
    # version. Make each authored colour explicit, without baking the atlas.
    path=MODELS/(name+'.glb')
    chunk=path.read_bytes()
    n=struct.unpack_from('<I',chunk,12)[0]
    doc=json.loads(chunk[20:20+n])
    for m in doc['materials']:
        tint=bpy.data.materials[m['name']].get('rongwan_tint')
        if tint is not None:
            m['pbrMetallicRoughness']['baseColorFactor']=list(tint)
        if m['name']=='Grey tile':
            m['doubleSided']=True
            m.pop('alphaMode',None)
    desc=json.dumps(doc,separators=(',',':')).encode()
    desc+=b' '*(-len(desc)%4)
    data=chunk[20+n:]
    path.write_bytes(struct.pack('<4sIIII',b'glTF',2,20+len(desc)+len(data),len(desc),0x4e4f534a)+desc+data)
