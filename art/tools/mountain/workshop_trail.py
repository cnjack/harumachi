"""Build the trail's dry garden, dressed grill and five-step hill shrine in metres."""
from pathlib import Path
import sys
from math import sin, cos, pi
import bpy
from mathutils import Vector
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'rongwan'))
from workshop import RAW, Batch, material, reset, export
from rodin_parts import parts, joined, fit


def architecture(key):
    reset()
    objects=parts(RAW/'rongwan_mountain'/key/'model.glb')
    # Agentic model. All parts stay together when fitting, including the overhangs.
    temple=key=='temple'
    fit(objects, (0,0,0), (10.2,9.74,10.3) if temple else (2.94,2.84,2.1))
    if temple:
        # The original overlapping risers and nosings have coplanar tops.
        for ob in list(objects):
            if ob.name.startswith(('Stair riser','Tread nosing')):
                objects.remove(ob)
                bpy.data.objects.remove(ob,do_unlink=True)
        steps=Batch('Five sandstone treads')
        stone=material('Warm cut stone','c39a76')
        edge=material('Pale nosing','f2d8aa')
        for i in range(5):
            z=5.15-i*.475
            h=.262*(i+1)
            width=5.02-i*.135
            steps.box(stone,(0,(h-.074)/2,z-.296),(width,h-.074,.52))
            steps.box(edge,(0,h-.037,z-.25),(width+.07,.074,.5))
        steps.build(bevel=.009)
    # Retain the hand-picked colours. Compact hundreds of sub-objects to a single draw per material.
    item=joined(objects,'Yunling_'+key)
    for m in item.data.materials:
        m.use_backface_culling=False
        if m.node_tree:
            shader=m.node_tree.nodes.get('Principled BSDF')
            if shader:
                shader.inputs['Metallic'].default_value=0.
                shader.inputs['Roughness'].default_value=.94
                shader.inputs['Specular IOR Level'].default_value=.12
    mod=item.modifiers.new('Keep painted silhouettes','DECIMATE')
    mod.ratio=.56 if temple else .54
    bpy.ops.object.modifier_apply(modifier=mod.name)
    export('MT_'+key)


def cooktop():
    reset()
    b=Batch('Charcoal bed')
    metal=material('Seasoned iron','383139')
    chrome=material('Stainless','968b81')
    ember=material('Glow','f96825')
    coal=material('Charcoal','642c24')
    b.box(metal,(0,.048,0),(1.08,.096,.42))
    for side in [-1,1]:
        b.box(chrome,(side*.533,.088,0),(.018,.115,.43))
        b.box(metal,(0,.112,side*.202),(1.05,.044,.018))
    for i in range(12):
        for j in range(4):
            b.box(ember if (i+j)%3 else coal,((i-5.5)*.085,.107,(j-1.5)*.088),(.079,.033,.075),(.07*i,.12*j,.14))
    for i in range(10):
        b.stem(chrome,[(-.54,.148,(i-4.5)*.042),(.54,.148,(i-4.5)*.042)],[.0055]*2,6)
    b.build(bevel=.002)
    export('MT_grill')
    reset()
    b=Batch('Bamboo skewer')
    m=[material(a,c)for a,c in zip(('Bamboo','Paprika','Mushroom','Pepper','Barbecue','Roasted corn'),
        ('f4c774','e43d20','fbe0a9','8bb83e','af4120','ffae30'))]
    b.stem(m[0],[(0,0,-.222),(0,0,.294)],[.003,.008],7)
    for j,i in enumerate([1,4,3,4,5,2,4,3]):
        z=-.174+j*.048
        if i==5:
            for k in range(3):
                b.stem(m[i],[(0,0,z+k*.015-.021),(0,0,z+k*.015-.007)],[.038,.037],14,.002)
        else:
            b.box(m[i],(0,0,z),(.061,.056,.045),(.09*j,.06,.37*j))
    b.build(bevel=.005)
    export('MT_skewer')


def desert():
    reset()
    b=Batch('Striped Haworthia')
    base,light,tips=[material(a,c)for a,c in zip(('Pine','Olive','Ivory'),('216051','579563','d5e29f'))]
    for i in range(32):
        angle=2.4*i
        t=(i+1)/32
        axis=Vector((cos(angle),0,sin(angle)))
        def leaf(p):
            return Vector((0,.30*p*(.5+t*.6),0))+axis*(.012+(.18-.16*t)*p**1.4)
        b.stem(base if i%3 else light,[leaf(p) for p in (0,.24,.56,.81,1)],[.014,.032,.025,.013,.0006],6)
        for j,r in enumerate([.028,.025,.021,.018,.013]):
            p=.47+.083*j
            b.stem(tips,[leaf(p),leaf(p+.014)],[r+.0015,r+.001],6)
    b.build(True)
    export('MT_zebra')
    reset()
    b=Batch('Jade shrub')
    bark=material('Mature trunk','935f46')
    green,light,red=[material(a,c)for a,c in zip(('Jade','Spring','Copper'),('358664','90b555','c05835'))]
    b.stem(bark,[(0,0,0),(-.022,.13,.016),(0,.29,0)],[.037,.03,.023])
    for i in range(9):
        angle=2.4*i
        axis=Vector((cos(angle),0,sin(angle)))
        v=axis*(.22-.022*i)+Vector((0,.183+.036*i,0))
        b.stem(bark,[(0,.119+i*.02,0),v,v+Vector((0,.05,0))],[.022,.014,.006])
        for j in range(8):
            a=angle+1.57*j
            d=Vector((cos(a)*.092,.03+.009*j,sin(a)*.092))
            p=v+Vector((0,.007*j,0))
            b.stem(green if j<5 else light,[p+d*t for t in (0,.4,.74,.95,1.)],[.009,.023,.031,.021,.009],7)
            if j>4:
                b.stem(red,[p+d*.98,p+d*1.03],[.015,.008],7)
    b.build(True)
    export('MT_jade')


if __name__=='__main__':
    for key in ('temple','barbecue'):
        architecture(key)
    cooktop()
    desert()
