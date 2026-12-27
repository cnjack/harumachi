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
SOURCE = RAW/'cloud_craft'
# width, height, depth, upper triangle budget, texture edge
DIMS = dict(
    sign=(1.92,1.94,.52,40800,2048),arrow=(1.22,.355,.075,30000,1024),
    post=(.334,2.46,.334,19800,1024),chalk=(.78,1.16,.574,45000,1024),
    wall=(3.35,1.55,.413,10700,1536),pier=(.455,1.68,.455,8200,1024),
    bench=(1.55,.47,.39,28000,1024),fence=(2.52,1.02,.204,11800,1024),
    pillar=(.56,4.28,.56,23000,1536),panel=(3.23,4.24,.208,19600,1536),
    roof=(11.65,5.25,10.72,105000,2048),portal=(3.24,4.24,.61,67000,2048),
    floor=(10.16,1.34,9.08,32000,2048),stairs=(4.32,1.329,2.43,33000,1536),
    buddha=(2.62,3.52,2.07,96000,2048),censer=(.88,.694,.67,44500,1536),
    altar=(3.79,1.04,.97,46000,1536),flowers=(.454,.592,.438,23600,1024),
    offering=(.65,.423,.527,24000,1024),lamp=(.534,1.09,.534,21100,1024),
    mat=(1.08,.046,.746,29500,1024),vessel=(.87,.7,.87,18000,1024),
    grass=(.52,.44,.471,1160,512),fern=(.93,.69,.854,2800,768),
    herbs=(.58,.294,.47,1900,768),stone=(1.,.58,.913,2450,768),
    jade=(.548,.63,.49,23500,1024),zebra=(.352,.337,.329,21400,1024),
    crock=(.296,.166,.296,19300,1024),
    grill=(1.08,.193,.426,38900,1536),skewer=(.076,.073,.51,17200,1024),
    table=(1.72,.808,.75,36000,1024),plaque=(1.495,.435,.078,27000,1536),
    pail=(.61,.795,.61,25000,1024),
    rail=(2.2,.102,.105,2170,768),stake=(.15,1.06,.15,3170,768))

def points(o):
    vertices = np.empty((len(o.data.vertices),3),np.float32)
    o.data.vertices.foreach_get('co',vertices.ravel())
    index = np.empty(len(o.data.loops),np.int32)
    o.data.loops.foreach_get('vertex_index',index)
    return vertices[np.unique(index)]

def paving(o,key):
    # Rodin supplied the masonry topology and bevels. Its flat white studio
    # finish is replaced with the village's original painted stone courses.
    stone='town_detail/stone.png' if key=='floor' else 'aged/stone.jpg'
    image=bpy.data.images.load(str(MODELS.parent/'textures'/stone))
    data=o.data
    if not data.uv_layers: data.uv_layers.new()
    uv=data.uv_layers.active.data
    span=3.8 if key=='floor' else 2.2
    for polygon in data.polygons:
        normal=polygon.normal
        major=max(range(3),key=lambda i:abs(normal[i]))
        u,v=[(1,2),(0,2),(0,1)][major]
        for index in polygon.loop_indices:
            pos=data.vertices[data.loops[index].vertex_index].co
            uv[index].uv=(pos[u]/span,pos[v]/span)
    for i,mat in enumerate(data.materials):
        graph=mat.node_tree
        bs=graph.nodes['Principled BSDF']
        color=bs.inputs['Base Color']
        for link in list(color.links):graph.links.remove(link)
        node=graph.nodes.new('ShaderNodeTexImage')
        node.image=image
        graph.links.new(node.outputs['Color'],color)
        color.default_value=(1.,1.,1.,1.)

def paint(o,key,atlas):
    if key in ['floor','stairs']:paving(o,key)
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
                img.name='CC_'+key+'_colour'
                img.file_format='JPEG'
                img.pack()
        # Remove baked studio lighting maps from the realtime toon pass.
        for channel,value in [('Alpha',1.),('Metallic',0.),('Roughness',.89),('Normal',None)]:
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
    if key=='skewer':
        obj.data.transform(Matrix.Rotation(-math.pi/2.,4,'X'))
    if key=='roof':
        obj.data.transform(Matrix.Rotation(math.radians(-2.3),4,'Z'))
    p=points(obj)
    low,high=p.min(0),p.max(0)
    center=(low+high)*.5
    if key not in ('rail','arrow','plaque','skewer'):
        center[2]=low[2]
    scale=np.array([x,z,h])/(high-low)
    obj.data.transform(Matrix.Diagonal((*scale,1.))@Matrix.Translation(-Vector(center)))
    if key=='grill':
        # Ground the four displaced feet on the measured support plane.
        obj.data.transform(Matrix.Rotation(math.radians(-8.03),4,'X'))
        obj.data.transform(Matrix.Translation((0.,0.,-float(points(obj)[:,2].min()))))
    obj.data.update()
    paint(obj,key,atlas)
    obj['rodin_task']=job['generation_id']
    obj['rodin_module']=key
    print('FIT',key,old,len(obj.data.polygons),'raw',np.round(high-low,3),'target',np.round(np.ptp(points(obj),axis=0),3))
    return obj

def wayfinder(key):
    # Preserve the routes and names consumed by engraving, navigation and old saves.
    post=fit('post','Post')
    arrows=fit('arrow','Arrow_0')
    for i in range(3):
        a=arrows
        if i:
            a=arrows.copy()
            a.name='Arrow_'+str(i)
            bpy.context.collection.objects.link(a)
        angle=([180,0,180] if key=='R09' else [0,180,25])[i]
        sign=-1 if angle==180 else 1
        # glTF imports use quaternion mode. Export the actual arrow tip along the route.
        a.rotation_mode='XYZ'
        a.rotation_euler=(0.,0.,math.radians(angle))
        a.location=(sign*.228,-(.117 if i==0 else .106),1.94-.404*i)
        if angle==25:
            a.location=(.251,-.004,1.94-.404*i)

def modular(key):
    # Same authored Rodin modules in the old metric sockets, including
    # the counter sign, the garden gate and both seasonal market boards.
    def resize(kind, name, size, shift=(0,0,0), role=None):
        ob=fit(kind,name)
        w,h,d=DIMS[kind][:3]
        ob.data.transform(Matrix.Translation(Vector((0,0,shift[1]))) @
                          Matrix.Diagonal((size[0]/w,size[2]/d,size[1]/h,1)))
        ob.location=(shift[0],-shift[2],0)
        for m in ob.data.materials:
            m.name='Hyper3D_OriginalAtlas_'+(role or key)
        return ob
    if key=='MS14_event_board':
        # Centre the socket on the wood between the two flat writing faces.
        # The projecting blossoms move the AABB centre 10.2 mm forward.
        board=resize('plaque','EventBoard',(1.31,.30,.065),(0,.12,.073),'MS04_wall_plaque')
        board.data.transform(Matrix.Translation((0.,-.0102,0.)))
        for sign in [-1,1]:
            resize('post','Post_'+str(sign*55),(.163,1.42,.14),(.55*sign,0,0),'MS01_signpost')
    elif key=='MS03_garden_board':
        resize('sign','GardenTeak',(1.43,1.75,.343))
    elif key=='MS05_table_sign':
        resize('plaque','CounterPlate',(.442,.226,.048),(0,.165,.027))
        for sign in [-1,1]:
            resize('post','Foot_'+str(sign),(.068,.298,.143),(.162*sign,0,0))
    elif key=='MS04_wall_plaque':
        resize('plaque','WallPlaque',(1.2,.24,.04),(0,.12,0))
    elif key=='MS02_arrow_board':
        resize('arrow','Arrow',(1.1,.26,.05),(0,.13,0))
    elif key=='MS01_signpost':
        resize('post','Post',(.20,2.2,.20))
    else:
        raise ValueError(key)

def make(key):
    reset()
    if key.startswith('MS'):
        modular(key)
        name=key
    elif key in ('R09','P_signpost'):
        wayfinder(key)
        name=key
    elif key=='chalk':
        fit(key,'Teak_menu')
        name='A13_chalkboard'
    else:
        fit(key)
        name='CC_'+key
    bpy.context.scene.render.image_settings.quality=95
    export(name)

if __name__=='__main__':
    selected=sys.argv[sys.argv.index('--')+1:]
    for key in selected:
        make(key)
