"""Fit supplied Hyper3D meshes in metres. No construction or mesh repair.
Run with Blender in background. Originals, bindings and generation IDs stay intact.
"""
from pathlib import Path
import sys, json, math
import bpy
import numpy as np
from mathutils import Matrix, Vector

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'rongwan'))
from workshop import reset, MODELS, RAW, export
from rodin_parts import parts, joined
SOURCE = RAW/'roadside'
# width, height, depth (m), maximum triangle budget, texture edge
DIMS = dict(
    booth=(3.12,2.84,2.09,118000,2048),peppers=(.297,.262,.213,27800,1536),
    satay=(.078,.08,.51,22600,1024),vegetables=(2.4,1.79,1.67,67000,2048),
    cedar=(1.12,1.22,.151,43500,1536),milestone=(1.13,.79,.305,55000,1536),
    menu=(.73,.93,.45,32800,1536),mailbox=(.54,1.47,.52,45000,1536),
    envelope=(.23,.133,.016,14200,1024),letter=(.041,.041,.011,11800,512),
    bicycle=(1.74,1.06,.62,64000,2048),pennant=(1.36,4.54,.33,29700,1536),
    lamppost=(1.24,4.55,.52,34700,1536),lantern=(.323,.72,.321,19400,1024),
    gardenlamp=(.49,1.27,.48,23200,1024),kiosk=(1.436,2.54,1.1,46200,2048),
    bench=(2.807,1.675,1.405,52500,2048),shed=(2.71,3.13,2.6,53500,2048),
    stool=(.46,.58,.46,24700,1024),seat=(.55,.38,.51,23600,1024),
    barrel=(.72,.95,.86,34700,1536),basin=(1.2,.379,.62,23300,1024),
    vine=(.479,.58,.421,25200,1024),tomato=(.479,.58,.421,28500,1536),
    hydrangea=(.72,.75,.61,28700,1536),porcelain=(.626,.649,.607,27900,1536),
    potted=(.605,.8,.605,22800,1024),flowerbox=(1.1,.494,.466,23900,1024),
    camellia=(1.03,.85,1.05,19400,1024),shrub=(.91,.75,.932,12300,1024),
    fern=(.477,.38,.52,11200,768),wildflowers=(.29,.4,.31,11500,768),
    silvergrass=(.63,.9,.314,14800,1024),rosette=(.56,.4,.6,16400,1024),
    straw=(.41,.75,.21,13000,1024),grass=(.345,.28,.32,5870,768),
    grassblade=(.43,.42,.375,9920,768),agave=(.5165,.345,.534,22100,1024),
    sedum=(.4168,.32,.32,26500,1024),prickly=(1.0486,1.14,.544,30400,1024),
    echino=(.5688,.51,.5526,27900,1024),boulder=(1.14,.7,1.13,26700,1536),
    reed=(2.2,.102,.105,9400,1024),stake=(.15,1.06,.15,10600,1024),
    hevea=(6.367,8.6,5.78,76000,2048),spout=(.211,.036,.056,13100,1024),
    holder=(.321,.39,.097,18000,1024))

def points(o):
    vertices = np.empty((len(o.data.vertices),3),np.float32)
    o.data.vertices.foreach_get('co',vertices.ravel())
    index = np.empty(len(o.data.loops),np.int32)
    o.data.loops.foreach_get('vertex_index',index)
    return vertices[np.unique(index)]


def paint(o,key,atlas):
    for i,mat in enumerate(o.data.materials):
        mat.name='Rodin_'+key+'_'+str(i)
        mat.use_backface_culling=False
        if not mat.node_tree:continue
        bs=mat.node_tree.nodes.get('Principled BSDF')
        if not bs:continue
        # Unlit Rodin GLBs import as black BSDF + an emissive colour texture.
        # Feed that original painting into diffuse so it receives sun, shade and lamplight.
        base=bs.inputs['Base Color']
        emit=bs.inputs['Emission Color']
        if emit.links and not base.links:
            mat.node_tree.links.new(emit.links[0].from_socket,base)
            base.default_value=(1.,1.,1.,1.)
        for link in list(emit.links):mat.node_tree.links.remove(link)
        bs.inputs['Emission Strength'].default_value=0.
        for node in mat.node_tree.nodes:
            if node.type=='TEX_IMAGE' and node.image and node.image.colorspace_settings.name=='sRGB':
                img=node.image
                if max(img.size)>atlas:
                    ratio=atlas/max(img.size)
                    img.scale(*(round(n*ratio) for n in img.size))
                img.name='RS_'+key+'_colour'
                img.file_format='JPEG'
                img.pack()
        # Remove baked studio lighting maps from the realtime toon pass.
        for channel,value in [('Alpha',1.),('Metallic',0.),('Roughness',.97 if key in ('porcelain','seat','vegetables') else .89),('Normal',None)]:
            sock=bs.inputs[channel]
            for link in list(sock.links):mat.node_tree.links.remove(link)
            if value is not None:sock.default_value=value

def fit(key,name=None):
    x,h,z,budget,atlas=DIMS[key]
    job=json.loads((SOURCE/key/'job.json').read_text())
    assert job['status']=='completed' and job['generation_id']
    obj=joined(parts(SOURCE/key/'model.glb'),name or 'Hyper3D_'+key)
    old=len(obj.data.polygons)
    if old>budget*1.04:
        mod=obj.modifiers.new('Game LOD','DECIMATE')
        mod.ratio=min(1.,budget/old)
        mod.use_collapse_triangulate=True
        bpy.ops.object.modifier_apply(modifier=mod.name)
    if key=='satay':
        # The exposed handle points toward +Z, out over the customer edge.
        obj.data.transform(Matrix.Rotation(-math.pi/2,4,'X'))
    if key=='bicycle':
        obj.data.transform(Matrix.Rotation(math.pi/2,4,'Z'))
    p=points(obj)
    lo,hi=p.min(0),p.max(0)
    center=(lo+hi)*.5
    if key not in ('reed','spout','envelope','letter','holder','satay'):
        center[2]=lo[2]
    scale=np.array([x,z,h])/(hi-lo)
    obj.data.transform(Matrix.Diagonal((*scale,1.))@Matrix.Translation(-Vector(center)))
    if key in ('hevea','pennant'):
        p=points(obj)
        base=p[p[:,2]<.22]
        offset=(base.max(0)+base.min(0))*.5
        obj.data.transform(Matrix.Translation((-offset[0],-offset[1],0)))
    obj.data.update()
    paint(obj,key,atlas)
    mat=obj.data.materials[0]
    if key=='satay':
        mat['rongwan_tint']=(.79,.50,.36,1.)
    if key=='basin':
        # Give the soil already modelled inside the rim a separate wetness
        # material slot. Keep all Rodin faces, positions and UVs intact.
        soil=mat.copy()
        soil.name='M_soil'
        obj.data.materials.append(soil)
        for f in obj.data.polygons:
            a,b,c=f.center
            if abs(a)<.525 and abs(b)<.233 and .267<c<.352 and f.normal.z>.1:
                f.material_index=1
    if key=='bench':
        mat.name='Hyper3D_potting_cedar'
    if key=='gardenlamp':
        mat.name='Frosted core'
    if key=='mailbox':
        mat.name='Jade enamel'
        mat['rongwan_tint']=(.63,1.,.88,1.)
    obj['rodin_task']=job['generation_id']
    obj['rodin_module']=key
    print('FIT',key,old,len(obj.data.polygons))
    return obj


def assemble_mail():
    fit('mailbox','Green_gate_box')
    letter=fit('envelope','GrandmasEnvelope')
    wax=fit('letter')
    wax.location=(0.,-.009,.006)
    bpy.context.view_layer.update()
    letter=joined([letter,wax],'GrandmasEnvelope')
    letter['seal_task']=json.loads((SOURCE/'letter'/'job.json').read_text())['generation_id']
    letter.rotation_mode='XYZ'
    letter.rotation_euler.x=math.radians(-77)
    letter.location=(0.,-.244,1.124)


if __name__=='__main__':
    keys=sys.argv[sys.argv.index('--')+1:] or list(DIMS)
    for key in keys:
        if key in ('letter','envelope'):continue
        reset()
        if key=='mailbox':assemble_mail()
        else:fit(key)
        export('RS_'+key)
