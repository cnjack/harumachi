"""Make the family dwelling, postbox, a rest stop and the summer stage.
Blender -b --factory-startup --python-exit-code 4 -P art/tools/rongwan/houses.py
Metre-scale design for game navigation, not an architectural reconstruction.
"""
from pathlib import Path
import math
import sys
sys.path.insert(0,str(Path(__file__).parent))
from workshop import V,Batch,cos,sin,pi,material,reset,MODELS,export

TEX=MODELS.parent/'textures'/'aged'


def begin():
    reset()
    global wood,post,trim,bamboo,stone,roof,ridge,paper,shadow,teal,honey,berry,brass,plaster
    wood=material('Timber','ffcf9c',TEX/'wood.jpg')
    post=material('Oiled hardwood','ae775a',TEX/'wood.jpg')
    trim=material('Rattan','ffe8bd',TEX/'wood.jpg')
    bamboo=material('Split bamboo','ffd888',TEX/'cloth.jpg')
    stone=material('Stone footing','ddd9d1',TEX/'stone.jpg')
    roof=material('Grey tile','f8e7cb',TEX/'roof.jpg',True)
    ridge=material('Ridge cap','525257',TEX/'stone.jpg')
    paper=material('lamp','ffdda1',TEX/'cloth.jpg')
    shadow=material('Shade','383343')
    teal=material('cloth_towel_jade','157575',TEX/'cloth.jpg')
    honey=material('cloth_towel_gold','ffc857',TEX/'cloth.jpg')
    berry=material('cloth_towel_pomegranate','ae3948',TEX/'cloth.jpg')
    brass=material('Brass','c68d49')
    plaster=material('Lime plaster','fff6d8',TEX/'cloth.jpg')


def rail(batch,mat,a,b,w):
    batch.stem(mat,[a,b],[w,w],8)


def lantern(b,x,top,z,s=1.):
    def pt(h): return V((x,top-s*h,z))
    rail(b,post,pt(0),pt(.19),.014*s)
    rings=[(.17,.07),(.21,.142),(.29,.175),(.41,.16),(.50,.081)]
    b.stem(paper,[pt(h) for h,r in rings],[r*s for h,r in rings],14)
    for i in range(10):
        a=2*pi*i/10
        b.stem(wood,[pt(h)+V((cos(a),0,sin(a)))*(s*r) for h,r in rings],[.009*s]*len(rings),5)
    for h in [.17,.496]: rail(b,post,pt(h-.018),pt(h+.02),.09*s)
    rail(b,brass,pt(.505),pt(.64),.019*s)


def hip(b,w,d,y,rise,cap=0.,scale=1.):
    # Continuous hipped planes, shallow lower pitch, massive hip and ridge caps.
    def ring(t):
        return [V((sx*w*(1-t),y+rise*(t*.76+.24*t*t),sz*(d*(1-t)+t*cap)))
                for sx,sz in [(-1,1),(1,1),(1,-1),(-1,-1)]]
    for side in range(4):
        n=(side+1)%4
        path=[]
        for a,e in [(0,.27),(.27,.60),(.60,1.)]:
            p,q=ring(a),ring(e)
            mid=(w if side%2==0 else d)/1.1
            u0=(p[side]-p[n]).length/2/1.1
            u1=(q[side]-q[n]).length/2/1.1
            v=math.hypot(w,rise)/1.03
            uv=[(mid-u0,a*v),(mid+u0,a*v),(mid+u1,e*v),(mid-u1,e*v)]
            face=[p[side],p[n],q[n],q[side]]
            if u1<1e-4:
                b.geo(roof,face[:3],[(0,1,2)],uv[:3])
            else:
                b.quad(roof,*face,uv)
            path.append(p[side])
        path.append(ring(1)[side])
        b.stem(ridge,path,[.108*scale]*4,10)
        a,e=ring(0)[side],ring(0)[n]
        rail(b,post,a-V((0,.083*scale,0)),e-V((0,.083*scale,0)),.102*scale)
        rail(b,trim,a-V((0,.146*scale,0)),e-V((0,.146*scale,0)),.038*scale)
        rail(b,ridge,a,e,.067*scale)
        steps=round((e-a).length/(.24*scale))
        for i in range(steps):
            at=a.lerp(e,(i+.5)/steps)
            rail(b,wood,at+V((0,-.16*scale,0)),at*.87+V((0,y*.13+.01,0)),.034*scale)
    rail(b,ridge,(0,y+rise,-cap-.12),(0,y+rise,cap+.12),.147*scale)
    for side in [-1,1]:
        rail(b,ridge,(0,y+rise,side*cap),(0,y+rise+.255*scale,side*(cap+.14*scale)),.063*scale)


def cloth(b,x,y,z,w,h,base,turn=0,loom=False):
    """Hang a real patterned cloth on a top rail. The weft follows the folds."""
    def point(u,v,lift=0.):
        off=w*(u-.5)
        ripple=.012*cos(6*pi*u)+.011*sin(4*pi*u+.5+.7*v)+lift
        return (x+off*cos(turn)+ripple*sin(turn),y-v*h,z-off*sin(turn)+ripple*cos(turn))
    def strip(mat,a,d,lift):
        for j in range(16):
            u=j/16;t=(j+1)/16
            b.quad(mat,point(u,d,lift),point(t,d,lift),point(t,a,lift),point(u,a,lift),
                   [(u,d),(t,d),(t,a),(u,a)])
    for k in range(8):strip(base,k/8,(k+1)/8,0)
    for v in [.034,.10,.24,.739,.874,.94]:
        strip(honey,v,v+.025,.004)
    cols=5 if w>.75 else 4
    for i in range(cols):
        u=(i+.5)/cols
        for v in [.18,.818,.495]:
            for factor,m in [(1.,honey),(.60,berry if base==teal else teal)]:
                du=.44/cols*factor
                dv=(.115 if v==.495 else .046)*factor
                b.quad(m,point(u,v+dv,.026-.012*factor),point(u+du,v,.026-.012*factor),
                       point(u,v-dv,.026-.012*factor),point(u-du,v,.026-.012*factor))
    for j in range(17):
        rail(b,base,point(j/16,.99),point(j/16,1.055),.008)


def house():
    begin()
    b=Batch('Footings_and_frame')
    for x in [-2.58,0,2.58]:
        for z in [-3.28,-1.06,1.12,3.31]:
            if x==0 and z==3.31:continue
            b.box(stone,(x,.146,z),(.36,.292,.36))
            b.box(post,(x,2.45,z),(.205,4.62,.205))
            b.box(trim,(x,.342,z),(.237,.11,.237))
            for h in [2.065,4.43]:b.box(wood,(x,h,z),(.31,.145,.31))
            if x:
                rail(b,post,(x,1.45,z),(x*.72,2.24,z),.078)
                rail(b,post,(x,3.95,z),(x*.72,4.72,z),.073)
            if z==3.31:
                rail(b,post,(x,3.87,z),(x*1.35,4.66,z+.37),.078)
    for y in [2.17,4.62]:
        for z in [-3.32,-1.06,1.12,3.31]:
            b.box(post,(0,y,z),(6.03,.21,.21))
        for x in [-2.63,2.63]:
            b.box(wood,(x,y,0),(.19,.24,7.48))
    b.box(wood,(0,2.338,0),(5.67,.158,7.1))
    b.box(post,(0,4.74,0),(5.62,.12,7.02))
    b.box(plaster,(0,1.09,-.41),(5.13,2.18,5.76))
    b.box(stone,(1.54,.071,3.47),(1.82,.142,1.69))
    b.box(stone,(1.54,.19,3.03),(1.5,.122,1.12))
    b.build()
    b=Batch('Split_bamboo_walls')
    b.box(wood,(0,3.47,-.566),(5.11,2.09,5.42))
    for z in [2.175,-3.3]:
        # Interlaced bands on the sun-facing walls.
        for row in range(30):
            y=2.43+row*.07
            for i in range(12):
                b.box(bamboo if (i+row)%2 else trim,(-2.365+i*.43,y,z),(.429,.065,.057))
        for i in range(13):
            b.box(wood,(-2.58+i*.43,3.48,z+.04),(.027,2.07,.043))
    for s in [-1,1]:
        for j in range(30):
            b.box(trim if j%6 else wood,(s*2.57,2.45+j*.07,-.56),(.055,.061,5.44))
        for z in [-2.55,-.01,1.62]:
            b.box(post,(s*2.635,3.48,z),(.084,2.04,.133))
        for y in [1.24,3.57]:
            for z in [-2.06,.55]:
                b.box(post,(s*2.625,y,z),(.15,1.37,1.57))
                b.box(shadow,(s*2.71,y,z),(.049,1.17,1.33))
                for j in range(6):b.box(trim,(s*2.745,y,z-.53+j*.212),(.057,1.16,.035))
                b.box(wood,(s*2.747,y,z),(.07,.066,1.31))
                b.box(wood,(s*2.85,y+.76,z),(.65,.084,1.92),(0,0,-s*.17))
    b.build()
    b=Batch('Doors_and_lattice')
    for y,z,x in [(1.205,2.523,1.54),(3.435,2.22,-.07)]:
        b.box(post,(x,y,z),(1.55,2.05,.145))
        for side in [-1,1]:
            a=x+side*.329
            b.box(wood,(a,y,z+.079),(.64,1.92,.083))
            b.box(shadow,(a,y+.31,z+.13),(.498,.881,.027))
            for j in range(4):
                b.box(trim,(a-.185+j*.123,y+.31,z+.15),(.027,.9,.027))
            for h in [-.82,-.18,.32,.78]:
                b.box(post,(a,y+h,z+.154),(.59,.053,.044))
            b.box(brass,(x+side*.079,y-.112,z+.19),(.045,.225,.061))
        for a in ([-1.63,-.23] if y<2 else [-1.63,1.73]):
            width=.95 if y<2 else 1.14
            b.box(post,(a,y+.116,z),(width+.145,1.21,.142))
            b.box(paper,(a,y+.116,z+.08),(width,1.08,.036))
            for j in range(8):
                b.box(wood,(a+width*(j/7-.5),y+.116,z+.109),(.033,1.1,.039))
            for h in [-.4,.12,.622]:b.box(post,(a,y+h,z+.117),(width,.043,.054))
            b.box(wood,(a,y-.482,z+.129),(width+.22,.096,.32))
    b.build()
    b=Batch('Veranda_and_steps')
    for x in [-2.67,2.67]:
        for z in [2.15,3.39]:b.box(post,(x,2.91,z),(.128,1,.13))
        for y in [2.51,3.30]:b.box(wood,(x,y,2.805),(.104,.091,1.18))
    for j in range(13):
        # Stairs rise parallel to the facade to a landing on its right end.
        x=-2.22+j*.301
        y=(j+1)*2.41/13
        b.box(wood,(x,y-.038,3.757),(.36,.076,.89))
        b.box(trim,(x-.162,y-.025,3.76),(.034,.041,.906))
        if j%3==0:
            b.box(post,(x,y+.29,4.17),(.094,.953,.098))
    for z in [3.38,4.127]:rail(b,post,(-2.49,.025,z),(1.59,2.33,z),.086)
    for h in [.31,.92]:rail(b,wood,(-2.33,h,4.17),(1.487,h+2.35,4.17),.057)
    b.box(wood,(2.,2.337,3.675),(1.35,.156,1.1))
    b.box(post,(2.59,1.24,4.107),(.17,2.47,.17))
    b.box(post,(2.59,2.844,4.107),(.108,.982,.108))
    for y in [2.515,3.294]:
        b.box(post,(-.854,y,3.36),(3.84,.095,.10))
        b.box(post,(2.01,y,4.106),(1.21,.095,.1))
    for x in [-2.52+i*.17 for i in range(22)]+[1.54+i*.16 for i in range(7)]:
        b.box(wood,(x,2.895,3.36 if x<1.25 else 4.106),(.058,.7,.069))
    b.build()
    b=Batch('Village_weaving')
    cloth(b,-1.75,3.33,3.46,.86,.914,teal)
    cloth(b,-.74,3.33,3.46,.782,.82,berry)
    cloth(b,.175,3.33,3.46,.73,.938,teal)
    b.build()
    b=Batch('Lamp_baskets')
    for x in [-2.23,2.25]:
        lantern(b,x,4.59,3.64,1.24)
    lantern(b,-.68,2.23,2.943,.80)
    b.build()
    b=Batch('Hipped_tile_roof')
    hip(b,3.64,4.55,4.638,2.305,1.83)
    b.build()
    export('Y03_stilt_home')


def postbox():
    begin()
    b=Batch('Green_gate_box')
    paint=material('Jade enamel','217363',TEX/'cloth.jpg')
    light=material('Weathered edges','469379',TEX/'cloth.jpg')
    b.box(stone,(0,.079,0),(.34,.158,.35))
    b.box(post,(0,.76,0),(.178,1.43,.142))
    b.box(wood,(0,1.388,0),(.555,.093,.145))
    b.box(paint,(0,1.104,.185),(.513,.401,.298))
    b.box(post,(0,.893,.162),(.575,.062,.366))
    b.box(light,(0,1.317,.19),(.599,.055,.438),(.16,0,0))
    b.box(shadow,(0,1.214,.336),(.417,.075,.014))
    b.box(light,(0,1.003,.343),(.441,.157,.027))
    for x in [-.225,.225]:
        b.box(light,(x,1.112,.34),(.024,.377,.018))
        for h in [.962,1.25]:rail(b,brass,(x,h,.352),(x,h,.362),.012)
    for x in [-.144,.144]:b.box(brass,(x,.924,.362),(.064,.037,.021))
    b.box(brass,(0,1.071,.373),(.067,.116,.025))
    rail(b,shadow,(0,1.077,.386),(0,1.077,.391),.012)
    for sign in [-1,1]:
        rail(b,bamboo,(sign*.176,1.021,.362),(sign*.14,1.037,.365),.013)
        rail(b,trim,(sign*.153,1.021,.362),(sign*.118,1.003,.365),.012)
    b.build()
    b=Batch('GrandmasEnvelope')
    b.box(plaster,(.012,1.194,.396),(.309,.012,.195),(.31,.102,-.057))
    for x in [-.124,.15]:rail(b,wood,(x,1.211,.346),(.024,1.173,.478),.0022)
    rail(b,honey,(.024,1.17,.469),(.024,1.179,.472),.022)
    b.build()
    export('Y04_postbox')


def rest():
    begin()
    b=Batch('Riverside_refuge')
    for x in [-.914,.914]:
        for z in [-.5,.5]:
            b.box(stone,(x,.109,z),(.245,.218,.245))
            rail(b,wood,(x,.218,z),(x,2.166,z),.086)
            rail(b,trim,(x,1.6,z),(x*.59,2.078,z),.052)
            rail(b,trim,(x,1.61,z),(x,2.075,0),.053)
    for z in [-.5,.5]:b.box(post,(0,2.074,z),(2.313,.108,.109))
    for x in [-.914,.914]:b.box(post,(x,2.115,0),(.107,.12,1.65))
    for i in range(8):b.box(wood,(0,.449,-.483+i*.069),(2.014,.061,.066))
    for x in [-.705,.705]:b.box(post,(x,.215,-.231),(.118,.43,.412))
    for j in range(6):rail(b,trim,(-.95,.496+j*.096,-.5),(.95,.496+j*.096,-.5),.04)
    for x in [-.914,.914]:
        for h in [.56,.83]:rail(b,wood,(x,h,-.5),(x,h,.5),.05)
    b.build()
    b=Batch('Painted_suns')
    red=material('Painted cord','ac422c')
    for i,x in enumerate([-.48,-.18,.197,.508]):
        y=1.67+i%2*.113
        rail(b,red,(x,2.078,.502),(x,y+.041,.52),.009)
        b.box(bamboo,(x,y,.52),(.24,.193,.044))
        rail(b,brass,(x,y,.544),(x,y,.549),.06)
        for k in range(8):
            a=pi*k/4
            rail(b,red,(x+.071*cos(a),y+.071*sin(a),.547),(x+.085*cos(a),y+.085*sin(a),.547),.006)
        for s in [-1,1]:rail(b,post,(x+s*.021,y+.01,.55),(x+s*.021,y+.011,.554),.006)
        b.stem(post,[(x+v,y-.029+v*v*20,.55) for v in [-.023,-.014,0,.014,.023]],[.004]*5,6)
    hip(b,1.285,.889,2.048,.678,.05,.72)
    b.build()
    export('Y05_shelter')




def market():
    begin()
    b=Batch("Raised_market_platform")
    for j in range(18):
        b.box(wood,(0,.587,-1.477+j*.173),(3.13,.102,.168))
    for s in [-1,1]:
        b.box(post,(0,.453,s*1.39),(3.1,.205,.161))
        b.box(trim,(s*1.426,.45,0),(.146,.21,2.82))
        for t in [-1,1]:
            x,z=s*1.365,t*1.365
            b.box(post,(x,1.49,z),(.173,2.98,.173))
            for y in [.54,.778,2.713]:b.box(trim,(x,y,z),(.208,.067,.208))
            rail(b,wood,(x,2.351,z),(x*.58,2.905,z),.058)
            rail(b,wood,(x,2.351,z),(x,2.905,z*.58),.058)
            lantern(b,x*.73,2.88,z,1.05)
        for y in [.751,1.303,2.893]:
            b.box(wood,(s*1.376,y,0),(.105,.085,2.77))
            if y>2:
                b.box(post,(0,y,s*1.374),(2.78,.118,.122))
            elif s==1:b.box(wood,(0,y,1.375),(2.72,.078,.097))
        for j in range(6):
            z=-1.284+j*.43
            rail(b,trim,(s*1.376,.745,z),(s*1.376,1.301,z+.43),.034)
            rail(b,trim,(s*1.376,1.31,z),(s*1.376,.735,z+.43),.034)
        for z in [-.93,-.47,0,.47,.93]:
            b.box(wood,(s*1.24,.244,z),(.11,.492,.113))
    for i in range(3):
        b.box(wood,(0,.084+i*.172,-2.035+i*.243),(1.255,.168,.25))
    for i in range(-3,4):
        x=i*.345
        rail(b,wood,(x,.74,1.375),(x,1.323,1.375),.038)
    b.build()
    b=Batch('Market_eaves')
    hip(b,1.887,1.877,2.902,1.198,.21,.81)
    b.build()
    b=Batch('Night_market_weaving')
    for sign in [-1,1]:
        for x in [-.92,0,.92]:
            cloth(b,x,.64,sign*1.586,.894,.553,teal if x!=0 else berry,0 if sign==1 else pi)
            cloth(b,sign*1.577,.64,x,.89,.551,berry if x!=0 else teal,sign*pi*.5)
        cloth(b,sign*1.22,2.875,-1.487,.43,1.48,teal,pi)
    b.build()
    export('Y06_market_stage')


def lamp():
    begin()
    b=Batch('Cotton_paper')
    lantern(b,0,0,0,.79)
    b.build()
    export('Y07_basket_lamp')


def flower():
    begin()
    b=Batch('Sunflower_charm')
    gold=material('Ochre textile','ffaf18',TEX/'cloth.jpg')
    red=material('Red cord','bc2c26')
    green=material('Leaves','5a8844')
    rail(b,red,(0,0,0),(0,-.48,0),.006)
    centre=V((0,-.298,0))
    for i in range(9):
        angle=2*pi*i/9
        p=V((cos(angle),sin(angle),0))
        b.stem(gold,[centre+p*d for d in [.046,.081,.127,.144,.153]],[.015,.034,.042,.024,.002],9)
    b.stem(bamboo,[centre+V((0,0,d)) for d in [-.035,0,.042,.053]],[.074,.094,.083,.051],16)
    for s in [-1,1]:
        rail(b,post,(s*.03,-.29,.052),(s*.03,-.29,.061),.01)
        b.stem(green,[(0,-.498,0),(s*.049,-.468,0),(s*.085,-.448,0)],[.008,.022,.004],7)
    b.stem(post,[(a,-.336+a*a*17,.055) for a in [-.028,-.015,0,.015,.028]],[.005]*5,6)
    rail(b,red,(0,-.442,0),(0,-.528,0),.008)
    for k in range(8):rail(b,red,(0,-.512,0),((k-4)*.007,-.623,.005*cos(k)),.005)
    b.build(True)
    export('Y08_sunflower')


def path_lamp():
    # Small modern garden light, split rattan cage and a dusk sensor.
    begin()
    b=Batch('Cane_path_light')
    green=material('Weatherproof enamel','1a5145')
    panel=material('Small solar cells','243654')
    glass=material('Frosted core','ffdf96',TEX/'cloth.jpg')
    def ring(mat,h,r,thickness=.011):
        pts=[V((cos(a)*r,h,sin(a)*r)) for a in [2*pi*i/24 for i in range(25)]]
        b.stem(mat,pts,[thickness]*len(pts),6)
    def post_at(mat,y1,y2,r1,r2):
        b.stem(mat,[(0,y1,0),(0,y2,0)],[r1,r2],16)
    b.box(stone,(0,.069,0),(.386,.138,.386))
    post_at(green,.116,.19,.151,.151)
    post_at(post,.18,.796,.112,.09)
    for y in [.22,.257,.631,.699]:
        ring(trim,y,.111 if y<.3 else .099,.014)
    post_at(green,.715,.79,.141,.185)
    post_at(glass,.786,1.206,.143,.143)
    for i in range(14):
        a=i*2*pi/14
        path=[(cos(a)*r,y,sin(a)*r) for y,r in [(.77,.165),(.82,.202),(.983,.229),(1.14,.208),(1.205,.163)]]
        b.stem(wood,path,[.015]*5,7)
    for h,r in [(.788,.184),(.821,.205),(.868,.218),(1.101,.216),(1.155,.2),(1.195,.184)]:
        ring(post,h,r)
    post_at(green,1.173,1.206,.223,.22)
    post_at(green,1.205,1.25,.236,.154)
    b.box(green,(0,1.253,0),(.285,.02,.265))
    for i in range(4):
        for j in range(3):
            b.box(panel,((i-1.5)*.066,1.268,(j-1)*.08),(.061,.012,.075))
    b.build()
    export('Y09_path_lamp')


if __name__ == "__main__":
    house()
    postbox()
    rest()
    market()
    lamp()
    flower()
    path_lamp()
