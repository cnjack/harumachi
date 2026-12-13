"""Blender -b --factory-startup -P art/tools/lakeside_carpentry.py
Metric source models. Use the stock MS01 upright and the existing painted cedar.
Coordinates below are (right, forward, up) in Blender. Forward points into the lake.
"""
import hashlib
import json
import math
from pathlib import Path
import bpy
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
TEX = ROOT / "game/assets/textures/lakeside_polish/bridge_wood.png"
POST = ROOT / "game/assets/models/MS01_signpost.glb"
library = ROOT / "art/library"
assets = {}


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def finish(name, colour, timber=False):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nodes = mat.node_tree.nodes
    bsdf = nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*colour, 1)
    bsdf.inputs["Roughness"].default_value = .92
    if timber:
        texture = nodes.new("ShaderNodeTexImage")
        texture.image = bpy.data.images.load(str(TEX), check_existing=True)
        mat.node_tree.links.new(texture.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def mesh(name, verts, faces, mat, axis=0, offset=.0):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    data.materials.append(mat)
    uv = data.uv_layers.new()
    for face in data.polygons:
        normal = max(range(3), key=lambda i: abs(face.normal[i]))
        long = axis if axis != normal else (axis+1) % 3
        other = 3-long-normal
        for i in face.loop_indices:
            co = data.vertices[data.loops[i].vertex_index].co
            uv.data[i].uv = (co[long]/1.96+offset, co[other]/1.16+offset)
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    return obj


def join(parts, name):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]
    bpy.ops.object.join()
    parts[0].name = name
    return parts[0]


def save(key, folder):
    dest = library / folder / (key+".glb")
    dest.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(dest), export_format="GLB", export_yup=True,
                              export_apply=True, export_animations=False, export_image_format="AUTO")
    assets[key] = {"src": str(dest.relative_to(ROOT)), "sha256": digest(dest),
                   "parts": sorted(o.name for o in bpy.context.scene.objects if o.type == "MESH")}


def cylinder(at, r, height, mat, n=12, rotation=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=n, radius=r, depth=height, location=at)
    obj = bpy.context.object
    if rotation:
        obj.rotation_euler = rotation
    obj.data.materials.append(mat)
    return obj


def arrows(key, bearings):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(POST))
    post = next(obj for obj in bpy.context.scene.objects if obj.type == "MESH")
    post.name = "Post"
    brass = finish("Brass", (.51, .31, .11))
    washers = finish("Iron", (.065, .038, .029))
    wood = finish("Cedar", (1, 1, 1), True)
    pins = []
    for i, angle in enumerate(bearings):
        verts = []
        for depth in (-.030, -.021, .021, .030):
            bevel = .009 if abs(depth) > .025 else 0.
            left = -(.529, .548, .554)[i]+bevel
            tip = (.572, .586, .551)[i]-1.7*bevel
            h = (.133, .129, .133)[i]-bevel
            shoulder = .363-.50*bevel
            verts.extend((x, -depth, y) for x, y in (
                (left+.018, -h), (left, -h+.018), (left, h-.018), (left+.018, h),
                (shoulder, h), (tip, .010), (tip, -.010), (shoulder, -h)))
        faces = [tuple(range(8)), tuple(reversed(range(24, 32)))]
        for v in range(24):
            w = v+1 if v % 8 != 7 else v-7
            faces.append((v, v+8, w+8, w))
        board = mesh("Arrow_"+str(i), verts, faces, wood, offset=i*.32)
        yaw = math.radians(angle)
        normal = 1 if math.cos(yaw) > 0 else -1
        # The angled board pivots around the post, rather than through its own centre.
        board.rotation_euler.z = yaw
        board.location = Vector((0, -.109/abs(math.cos(yaw)), 1.98-i*.4)) + Vector((.22*math.cos(yaw), .22*math.sin(yaw), 0))
        for z in [-.063, .063]:
            for mat, radius, depth, center, sides in ((washers, .019, .004, .031, 16),
                                                      (brass, .012, .008, .036, 6)):
                local = Vector((-.22, -center*normal, z))
                at = board.location + board.rotation_euler.to_matrix() @ local
                pins.append(cylinder(at, radius, depth, mat, sides, (math.pi/2, 0, yaw)))
    join(pins, "Fasteners")
    save(key, "signage")


def box(at, size, mat, bevel=.009, shift=0., slope=0.):
    x, y, z = size
    verts = [(a*x/2+at[0], b*y/2+at[1], c*z/2+at[2]+slope*b*y/2)
             for c in (-1, 1) for b in (-1, 1) for a in (-1, 1)]
    faces = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (1, 3, 7, 5),
             (3, 2, 6, 7), (2, 0, 4, 6)]
    obj = mesh("Timber", verts, faces, mat, size.index(max(size)), shift)
    if bevel:
        mod = obj.modifiers.new("Eased edges", "BEVEL")
        mod.width, mod.segments = bevel, 1
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def pier():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    timber = finish("Cedar", (1, 1, 1), True)
    iron = finish("Iron", (.045, .042, .045))
    hemp = finish("Hemp", (.51, .34, .16))
    planks, beams, posts, lashings, nails = [], [], [], [], []
    # Match the short ramp to the path at z=45.8. Each plank follows the same
    # plane as its continuous walk surface, including the transition at z=41.
    for i in range(40):
        y = -4.8+(i+.5)*.24
        wide = i >= 29
        top = .145 + min(0, y)*.025
        width = (3.02 if wide else 2.12)+.012*math.sin(i*3)
        planks.append(box((0,y,top-.042), (width,.231,.084), timber, .006, .315*i, .025 if y<0 else 0.))
        for x in [-.81, .81]:
            nails.append(cylinder((x,y,top+.0005),.014,.003,iron,8))
    join(planks, "planks_Cedar")
    for x in [-.81,.81]:
        beams.append(box((x,0,-.075),(.16,9.53,.23),timber))
    for y in [-4.38,-2.22,-.03,2.40,4.50]:
        wide = y > 2.
        beams.append(box((0,y,-.233), (2.94 if wide else 2.12,.19,.17),timber))
        for side in [-1, 1]:
            x = side*(1.405 if wide else 1.)
            head = .605 if wide else .36
            if y<0: head += y*.025
            posts.append(box((x,y,(head-1.85)/2),(.194,.20,head+1.85),timber,.014,y*.43))
            for k in range(3):
                lashings.append(box((x,y,head-.105-.026*k),(.226,.232,.027),hemp,.011))
            lashings.append(box((x,y,head-.022),(.20,.206,.044),iron,.008))
    join(posts, "Piles")
    join(beams, "Stringers")
    join(nails, "NailHeads")
    join(lashings, "Caps_and_hemp")
    # Leave the front open for the line. Short ropes return along the wide sides.
    for x in (-1.405,1.405):
        curve = bpy.data.curves.new("Mooring", "CURVE")
        curve.dimensions, curve.bevel_depth, curve.bevel_resolution = "3D", .017, 2
        spline = curve.splines.new("POLY")
        spline.points.add(16)
        for i, point in enumerate(spline.points):
            t = i/16
            point.co = (x,2.4+2.1*t,.47-.135*4*t*(1-t),1.)
        curve.materials.append(hemp)
        rope = bpy.data.objects.new("Mooring", curve)
        bpy.context.collection.objects.link(rope)
        bpy.context.view_layer.objects.active = rope
        bpy.ops.object.select_all(action="DESELECT")
        rope.select_set(True)
        bpy.ops.object.convert(target="MESH")
    deck = [box((0,-2.4,.035),(2.10,4.8,.10),iron,0.,slope=.025),
            box((0,2.4,.095),(2.10,4.8,.10),iron,0.)]
    join(deck, "Deck_collision")
    save("P_fishing_pier", "lakeside")


arrows("R09", [180, 0, 180])
arrows("P_signpost", [0, 180, 25])
pier()
report = {"generator": "art/tools/lakeside_carpentry.py",
          "inputs": {str(path.relative_to(ROOT)): digest(path) for path in [TEX, POST]},
          "assets": assets}
(ROOT / "art/manifests/models_lakeside_20261213.json").write_text(json.dumps(report, indent=2)+"\n")
