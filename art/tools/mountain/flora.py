"""Plant original textured Rodin meshes at their actual collar. Blender Z up."""
from pathlib import Path
import sys, json, math
import bpy
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'rongwan'))
from workshop import MODELS, RAW, reset, export
from rodin_parts import parts, joined

SRC = RAW/'rongwan_mountain'
# target height in metres, canopy width adjustment, max triangles, albedo edge
SPEC = dict(coconut=(7.7,.91,12900,1024), palm=(4.35,.92,9900,1024),
    parashorea=(18.6,.66,15500,1024),ironwood=(10.5,.96,12900,1024),
    baobab=(8.4,.91,16700,1024),plumeria=(3.65,1.17,14100,1024),
    rubber=(8.6,.85,13700,1024),bamboo=(7.9,.78,13000,1024),
    tea=(2.3,1.,8500,1024),orchid=(.62,1.08,7500,768),
    echeveria=(.26,1.,4100,512),sedum=(.41,1.,5200,512),
    barrel=(.51,1.,4900,512),opuntia=(1.14,.94,5800,768),
    cup=(.166,1.,3100,768))


def vertices(ob):
    v=np.empty((len(ob.data.vertices),3),np.float32)
    ob.data.vertices.foreach_get('co',v.ravel())
    # Rodin can leave unreferenced vertices below a decimated root. glTF
    # exports the indexed faces only. Measure the exact same footprint.
    used=np.empty(len(ob.data.loops),np.int32)
    ob.data.loops.foreach_get('vertex_index',used)
    return v[np.unique(used)]


def make(k):
    reset()
    height,spread,budget,atlas=SPEC[k]
    meshes=parts(SRC/k/'base_basic_pbr.glb')
    ob=joined(meshes,'Mountain_'+k)
    m=ob.data
    bpy.context.view_layer.objects.active=ob
    old=len(m.polygons)
    mod=ob.modifiers.new('Continuous silhouettes','DECIMATE')
    mod.ratio=min(1.,budget/old)
    mod.use_collapse_triangulate=True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    m=ob.data
    p=vertices(ob)
    floor=p[:,2].min()
    span=np.ptp(p[:,2])
    root=p[p[:,2]<=floor+span*.03]
    center=(root.min(axis=0)+root.max(axis=0))*.5
    if k in ['cup','orchid','barrel','sedum','opuntia','echeveria']:
        center=(p.min(axis=0)+p.max(axis=0))*.5
    center[2]=floor
    magnification=height/span
    scale=Matrix.Diagonal((magnification*spread,magnification*spread,magnification,1.))
    if k=='cup':
        size=np.ptp(p,axis=0)
        scale=Matrix.Diagonal((.296/size[0],.296/size[1],magnification,1.))
    m.transform(scale@Matrix.Translation(-Vector(center)))
    m.update()
    p=vertices(ob)
    # Rigid tap assembly is fitted to the real cross-section above the feet.
    if k=='rubber':
        slice0=p[np.abs(p[:,2]-1.17)<.53]
        center=(slice0[:,:2].min(0)+slice0[:,:2].max(0))*.5
        m.transform(Matrix.Translation((-center[0],-center[1],0.)))
        p=vertices(ob)
        for h in [.85,1.0,1.2,1.35,1.5,1.65,1.8]:
            section=p[np.abs(p[:,2]-h)<.14]
            if len(section):
                print('TRUNK',h,section[:,:2].min(0),section[:,:2].max(0))
    for mat in m.materials:
        mat.name='Yunling_'+k
        mat.use_backface_culling=False
        bs=mat.node_tree.nodes.get('Principled BSDF')
        slot=bs.inputs['Base Color']
        assert slot.links
        image=slot.links[0].from_node.image
        image.name='MT_'+k+'_paint'
        image.scale(atlas,atlas)
        image.file_format='JPEG'
        image.pack()
        for key,val in [('Metallic',0.),('Normal',None),('Roughness',.95),('Alpha',1.)]:
            sock=bs.inputs[key]
            for link in list(sock.links):
                mat.node_tree.links.remove(link)
            if val is not None:sock.default_value=val
    bpy.context.scene.render.image_settings.quality=94
    path=MODELS/('MT_'+k+'.glb')
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',export_apply=True,export_animations=False,
                              export_yup=True,export_materials='EXPORT',export_image_format='JPEG',export_jpeg_quality=94)
    print('PLANT',k,old,len(m.polygons),np.ptp(p,axis=0).round(3),path.stat().st_size)


if __name__=='__main__':
    for key in sys.argv[sys.argv.index('--')+1:] or SPEC:
        make(key)
