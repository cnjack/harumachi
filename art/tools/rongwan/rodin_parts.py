"""Level and fit the actual Rodin parts in Y-up metres for the village workshop."""
from pathlib import Path
import sys
import math

import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0,str(Path(__file__).parent))
from workshop import material, MODELS, RAW, reset, export

SOURCE = RAW/'rongwan_village'
TEX = MODELS.parent/'textures/aged'
ROOF = ('Swept hip ceramic tiles','Collared ridge caps','Fascia and rafter tails')


def parts(path):
    before = set(bpy.context.scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(path), merge_vertices=True)
    added = [o for o in bpy.context.scene.objects if o not in before]
    meshes = [o for o in added if o.type=='MESH']
    for o in meshes:
        o.data = o.data.copy() if o.data.users>1 else o.data
        o.data.transform(o.matrix_world)
        o.parent = None
        o.matrix_world.identity()
    for o in added:
        if o not in meshes:
            bpy.data.objects.remove(o,do_unlink=True)
    return meshes


def fit(pieces, base, size):
    # Base is horizontal centre and bottom. Dimensions are x, height, depth.
    lo = np.full(3,np.inf)
    hi = -lo
    for ob in pieces:
        coords = np.empty(len(ob.data.vertices)*3,np.float32)
        ob.data.vertices.foreach_get('co',coords)
        lo = np.minimum(lo,coords.reshape(-1,3).min(0))
        hi = np.maximum(hi,coords.reshape(-1,3).max(0))
    scale = [size[0],size[2],size[1]]/(hi-lo)
    diff = Vector((base[0],-base[2],base[1]))
    offset = Vector(((lo[0]+hi[0])*.5,(lo[1]+hi[1])*.5,lo[2]))
    xf = Matrix.Translation(diff) @ Matrix.Diagonal([*scale,1.]) @ Matrix.Translation(-offset)
    for ob in pieces:
        ob.data.transform(xf)
        ob.data.update()


def joined(pieces, name):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in pieces:
        ob.select_set(True)
    obj = pieces[0]
    bpy.context.view_layer.objects.active = obj
    if len(pieces)>1:
        bpy.ops.object.join()
    obj.name = obj.data.name = name
    return obj


def woodwork(key,name,base,size,only_roof=False,roof_hue=0):
    # Agentic CAD output supplies individually modelled tiles, twill, canopy,
    # stair and balustrade. Batch the pieces after fitting, retaining colours.
    pieces = parts(SOURCE/key/'model.glb')
    if only_roof:
        for ob in pieces[:]:
            if not ob.name.startswith(ROOF):
                pieces.remove(ob)
                bpy.data.objects.remove(ob,do_unlink=True)
    fit(pieces,base,size)
    ob = joined(pieces,name)
    geo = ob.data
    colors = {}
    tiles = [('606572','545663','444958'), ('96543d','a5674c','784331'),
             ('697266','555c55','484946'), ('555459','454348','33343f')][roof_hue]
    for i,mat in enumerate(geo.materials):
        if mat in colors:
            geo.materials[i] = colors[mat]
            continue
        label = mat.name.split('.')[0]
        fabric = label in ('Jade','Ruby','Madder','Gold','Saffron')
        tile = label in ('Smoke','Slate','Ash')
        stone = label in ('Stone','Sandstone')
        image = 'cloth' if fabric or tile else 'stone' if stone else 'wood'
        rgb = mat.diffuse_color
        tint = ''.join('%02x'%min(255,round((max(c,0.)**.455)*292)) for c in rgb[:3])
        if tile:
            tint = tiles[('Smoke','Slate','Ash').index(label)]
        mapped = material('Agentic_'+mat.name,tint,TEX/(image+'.jpg'))
        mapped.use_backface_culling = False
        colors[mat] = mapped
        geo.materials[i] = mapped
    # The n-gon exports have flat material factors and no UV atlas. Project
    # texture grain in metres on the dominant plane of each individual face.
    uv = geo.uv_layers.active or geo.uv_layers.new()
    for poly in geo.polygons:
        nx,ny,nz = map(abs,poly.normal)
        i,j = (0,1) if nz>=max(nx,ny) else ((1,2) if nx>ny else (0,2))
        for loop in poly.loop_indices:
            v = geo.vertices[geo.loops[loop].vertex_index].co
            uv.data[loop].uv = (v[i]*.74,v[j]*.74)
    return ob


def sculpt(key, name, base, size):
    pieces = parts(SOURCE/key/'base_basic_pbr.glb')
    if key=='granary-sculpt':
        sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
        from level_util import squareness
        angle,_ = squareness([v.co[:] for ob in pieces for v in ob.data.vertices])
        for item in pieces:
            item.data.transform(Matrix.Rotation(-math.radians(angle),4,'Z'))
    fit(pieces,base,size)
    ob = joined(pieces,name)
    for m in ob.data.materials:
        m.name = 'Hyper3D_'+name
        bs = m.node_tree.nodes['Principled BSDF']
        # Retain the hand-painted albedo. Remove packed metal/gloss and
        # tangent-space normal assumptions after nonuniform physical fitting.
        for key, value in [('Metallic',0.),('Roughness',.92),('Normal',None)]:
            slot = bs.inputs[key]
            for link in list(slot.links):
                m.node_tree.links.remove(link)
            if value is not None:
                slot.default_value = value
    return ob


def make(key):
    reset()
    if key=='stilt':
        woodwork('teahouse','Raised_gallery',(0,0,-1.25),(4.70,5.74,4.80))
    elif key=='gate':
        woodwork('entry','Woven_garden_gate',(0,0,0),(5.,3.09,2.14))
    elif key=='granary':
        sculpt('granary-sculpt','Winnowing_loft',(0,0,-.33),(3.17,4.47,3.28))
    else:
        size = {'bowl':(.67,.338,.67),'drum':(.436,.916,.45),
                'shade':(.324,.671,.32),'finial':(.284,.80,.62)}[key]
        sculpt(key,'Craft_'+key,(0,0,0),size)
    export('RV_'+key)


if __name__=='__main__':
    for label in sys.argv[sys.argv.index('--')+1:]:
        make(label)
