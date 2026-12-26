"""Blender -b --factory-startup -P art/tools/rongwan/banyan.py"""
import math
import random
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from workshop import Batch, V, xyz, pi, sin, cos, material, raw, reset, export, MODELS


def banana():
    reset()
    o = raw("Y02")
    o.name = 'Musa_Fruiting'
    # Centre the foot rather than the asymmetric fan.
    bottom = min(v.co.z for v in o.data.vertices)
    foot = [v.co for v in o.data.vertices if v.co.z < bottom+.04]
    origin = sum(foot,V((0,0,0))) / len(foot)
    origin.z = bottom
    for v in o.data.vertices:
        v.co = (v.co-origin)*1.76
    o.data.update()
    export("Y02_banana")


def radial(a, r, h):
    return V((cos(a)*r,h,sin(a)*r))


def curve(points, samples=5):
    values = []
    for j,(b,c) in enumerate(zip(points,points[1:])):
        a,d = points[max(j-1,0)], points[min(j+2,len(points)-1)]
        for k in range(samples):
            t = k/samples
            values.append(b + .5*t*((c-a)+t*((2*a-5*b+4*c-d)+t*(3*(b-c)+d-a))))
    return values+[points[-1]]


def root_bed():
    # The tile pad under the seating stays level. A thin lip of earth tapers
    # to it at the drip edge, with a wider lobe under each landing column.
    rng=random.Random(7450)
    b=Batch('Rain_garden')
    earth=material('Garden earth','936c45',MODELS.parent/'textures/dirt.jpg')
    edge=material('Wet soil','815c44',MODELS.parent/'textures/dirt.jpg')
    greens=[material('Shade grass '+str(j),c) for j,c in enumerate(['6e8b3c','517734','7aa441','99a943'])]
    ochres=[material('Fallen leaf '+str(j),c) for j,c in enumerate(['c48f35','d7b842','93a341','aa6637'])]
    def radius(a):
        lobes=max(math.exp((cos(a-math.radians(k))-1)*10) for k in [-134,-35,97])
        return 2.049+.435*lobes+.037*sin(11*a)+.034*sin(17*a)+.039*cos(6*a)
    def uv(p):
        return (p.x*.66,p.z*.66)
    for i in range(96):
        a,a1=2*pi*i/96,2*pi*(i+1)/96
        for r,h,r1,h1 in [(.01,.038,.82,.026),(.82,.026,.968,.014),(.968,.014,1.,-.007)]:
            pts=[radial(az,radius(az)*u,y) for az,u,y in [(a,r,h),(a1,r,h),(a1,r1,h1),(a,r1,h1)]]
            b.quad(edge if r>.9 else earth,*pts,[uv(p) for p in pts])
    for j in range(50):
        a=rng.uniform(-pi,pi)
        pos=radial(a,rng.uniform(1.38,radius(a)*.953),.009)
        size=rng.uniform(.062,.235)
        for k in range(rng.randrange(5,12)):
            az=rng.uniform(-pi,pi)
            start=pos+radial(az,rng.uniform(.005,.067),0)
            length=size*rng.uniform(.55,1.25)
            mid=start+radial(az,length*.18,length*.54)
            tip=start+radial(az,length*rng.uniform(.38,1.28),length*rng.uniform(.54,1.))
            across=radial(az+pi/2,rng.uniform(.006,.016),0)
            mat=rng.choice(greens)
            for sign in [-1,1]:
                dx=across*sign
                b.quad(mat,start-dx*.4,start+dx*.4,mid+dx,mid-dx)
                b.quad(mat,mid-dx,mid+dx,tip+dx*.052,tip-dx*.052)
    for j in range(148):
        a=rng.uniform(-pi,pi)
        on_soil=j%4!=0
        r=rng.uniform(1.6,.961*radius(a)) if on_soil else rng.uniform(2.59,2.94)
        p=radial(a,r,.021 if on_soil else .002)
        d=rng.uniform(-pi,pi)
        f=radial(d,rng.uniform(.043,.087),0)
        right=radial(d+pi/2,rng.uniform(.019,.034),0)
        mat=rng.choice(ochres)
        ridge=p+V((0,.012,0))
        b.quad(mat,p-f,ridge,p+f,p+right)
        b.quad(mat,p-f,p-right,p+f,ridge)
    b.build()


def tree():
    reset()
    rng = random.Random(22917)
    u = rng.uniform
    trunk = raw("Y01")
    trunk.name = 'Buttress_Hyper3D'
    # Three generations of aerial roots, with their cut ends buried in crotches.
    # Keep overhead boughs separate from ground-level obstructions so the
    # stall underneath can use real counter space within the drip line.
    branches = Batch('Fig_Limbs')
    roots = Batch('Fig_Basal')
    lines = Batch('Fig_AerialRoots')
    crown = Batch('Foliage_RainCrown')
    bark = [material('Fig bark '+str(j), c) for j,c in enumerate(['725242','81634b','604236','987455'])]
    leaves = [material('Ficus '+str(j), c, MODELS/'T05_old_shade_tree_plaza_leaf_sprigs_atlas.png', True)
              for j,c in enumerate(['b4d1b8','e4edbd','91b2a3'])]
    column = trunk.data.copy()
    bottom = min(v.co.z for v in column.vertices)
    height = max(v.co.z for v in column.vertices)-bottom

    def prop_root(j, a, distance, scale, top):
        obj = trunk if j==0 else trunk.copy()
        if j:
            import bpy
            bpy.context.collection.objects.link(obj)
        obj.name = 'Buttress_Hyper3D_%02d'%j
        obj.data = column.copy()
        for v in obj.data.vertices:
            x,z,y = v.co.x, -v.co.y, v.co.z
            t = (y-bottom)/height
            offset = a + .09*sin(4*t+j) - .12*t
            # Leave a straight 60 cm walking lane to the west bench.
            foot = radial(a, distance - (.155 if j==0 else 0.), -.084)
            mid = foot.lerp(top,t)
            # Keep the heel planted, bend the fork inwards.
            mid += radial(a+.7,.105*sin(t*pi),0)
            spread = scale*(.83+ .32*t+.13*sin(8*t))
            v.co = xyz(mid + radial(offset,x*spread,0) + radial(offset+pi/2,z*spread*.85,0))
        obj.data.update()
        for sign in [-1,1]:
            start = top+radial(a-.17,.30*scale*sign,-.16)
            branches.stem(bark[j],curve([start, top+radial(a,.16*sign,.08),top+V((0,.23,0))]),
                [.14*scale+.03]*11,11,.11)

    def spray(p, radius, n, base):
        for j in range(n):
            a = u(-pi,pi)
            r = math.sqrt(rng.random())
            h = (1-r*r)*.54+u(-.34,.43)
            pos = p+radial(a,r*radius,h*radius)
            forward = a+u(-.95,.95)
            tilt = u(-1.12,.9)
            up = V((0,1,0))
            right = radial(forward+pi/2,1,0)
            normal = radial(forward,cos(tilt),sin(tilt))
            high = right.cross(normal).normalized()
            angle = u(-.73,.81)
            length = u(.21,.46)*base
            dx = (cos(angle)*right+sin(angle)*high)*length
            dy = (cos(angle)*high-sin(angle)*right)*length*.86
            ul = rng.randrange(2)*.5
            mat = leaves[1 if h>.33 and rng.random()<.6 else (2 if h<.15 else 0)]
            crown.quad(mat, pos-dx-dy,pos+dx-dy,pos+dx+dy,pos-dx+dy,
                       [(ul+.01,.51),(ul+.49,.51),(ul+.49,.99),(ul+.01,.99)])

    def hanging(start, length):
        # Uneven bunches taper from one live branch to individual free tips.
        for _ in range(rng.randint(4,9)):
            a = u(-pi,pi)
            p = start + radial(a,u(.002,.068),.055)
            l = min(length*u(.36,1.21),p.y-2.38)
            if l<.2:
                continue
            path = [p+radial(a,u(-.046,.046)*(.45+t),-l*t) for t in (0,.15,.42,.68,.83,1.)]
            radius = u(.007,.025)
            lines.stem(rng.choice(bark),curve(path,2),[radius*(1-t*.083) for t in range(11)],5)

    # First three limbs carry landing columns. Retain an open approach from -Z.
    angles = [-134, -35, 97, 15, 58, 142, 184, 252, 291]
    for j,degrees in enumerate(angles):
        a = math.radians(degrees)
        peak = [4.15,4.87,4.18,5.37,5.45,5.03,5.53,5.1,5.68][j]
        d = [6.65,6.88,5.7,7.25,6.38,6.7,7.1,5.9,6.18][j]
        crotch = radial(a,2.14,peak)
        path = [V((0,2.6+.24*(j%4),.39)),radial(a-.12,1.18,peak-.66),crotch,
                radial(a+.09,3.56,peak+.26), radial(a-.04,4.68,peak+.19),
                radial(a+.07,d-.7,peak+.69), radial(a+.14,d,peak+1.03)]
        main = curve(path)
        branches.stem(bark[j%3],main,curve([.47,.39,.299,.223,.157,.082,.019]),14,.17)
        if j<3:
            distance = [1.74,1.79,1.91][j]
            prop_root(j,a,distance,[.78,.65,.54][j],crotch)
            for k in range(5):
                twist = u(-pi,pi)
                side = u(.135,.31)
                strand = [radial(a,distance-.12*t+.29*t*t,peak*t-.04)+radial(twist+t*1.47,side*(1-.54*t),0)
                          for t in [0,.1,.3,.5,.75,.9,1.01]]
                roots.stem(bark[k%4],curve(strand,3),curve([.11,.081,.058,.046,.067,.093,.122],3),9,.13)
        for k in (14,17,20,22,24,27):
            if rng.random()<.83:
                hanging(main[k], u(.93,2.65))
        for k in range(6):
            side = 1 if k%2 else -1
            begin = main[13+k*3]
            end = begin + radial(a+u(.51,1.4)*side,u(1.13,1.95),u(.52,1.42))
            mid = begin.lerp(end,.56)+radial(a+.3,.18,u(-.12,.31))
            branches.stem(bark[k%3],curve([begin,mid,end]),curve([.119,.062,.013]),9,.12)
            spray(end,u(.72,1.18),rng.randint(43,64),1.17)
            if k%2:
                hanging(mid,u(.49,1.91))
        spray(path[-1],1.25,80,1.33)
        # Several ropy flutes tie the old bole to the new vault.
        for k in range(2):
            angle = a+.2*k
            foot = radial(angle,1.8+.18*k,-.053)
            profile = [foot,radial(angle,1.06,.55)+V((0,0,.49)),radial(angle-.14,.9,1.48)+V((0,0,.51)),
                       radial(angle+.05,.87,2.41)+V((0,0,.42)),path[1],main[8]]
            roots.stem(bark[(j+k)%4],curve(profile),curve([.12,.17,.124,.167,.15,.056]),10,.22)
    # Compress only buried flutes. The oblique bottom rings otherwise dive
    # deeper than the buttresses even when their centrelines are level.
    base = roots.build(True)
    for v in base.data.vertices:
        if v.co.z < 0:
            v.co.z *= .5
    base.data.update()
    branches.build(True)
    lines.build(True)
    crown.build()
    root_bed()
    export('Y01_banyan')


banana()
tree()
