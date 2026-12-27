"""Assemble the Rongwan street in metres around the registered doors and glass.

Blender -b --factory-startup --python-exit-code 4 -P art/tools/rongwan/street.py -- [store ...]
"""
import sys
import math
from pathlib import Path
import bpy
from mathutils import Matrix

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE),str(HERE.parent)]
import houses as h
from workshop import V, Batch, MODELS, export, material
from rodin_parts import parts, woodwork
from open_shop_display_cavities import PANES

# address, half width, back and front limits, eave height, roof rise,
# tile group, front wall plane, front door, shop sign plane, trim
STREET = {
    'store':('S01',3.51,-1.34,3.81,5.34,2.14,0,2.782,None,3.74,'jade'),
    'bakery':('S02',2.20,-3.93,3.82,5.66,2.48,1,2.944,.88,3.75,'ochre'),
    'flowers':('S03',2.93,-1.87,4.23,3.56,1.84,2,3.045,-.72,4.12,'rose'),
    'weaving':('S08',3.59,-2.49,4.25,5.76,2.52,3,3.04,-2.54,4.12,'indigo'),
    'post':('S05',4.88,-4.22,4.83,3.92,2.71,2,3.74,1.23,4.57,'jade'),
    'hall':('S06',6.45,-8.52,5.45,4.38,3.38,0,2.62,0.,5.18,'rose'),
    'rental':('H02',6.09,-3.58,2.89,5.47,2.32,1,1.74,-1.1,None,'ochre'),
    'garden':('H03',2.85,-1.65,2.40,4.40,1.95,2,1.69,1.205,None,'jade'),
    'library':('Library',2.85,-1.65,2.40,3.54,1.92,0,1.68,0.,2.23,'ochre'),
    'photo':('Photo',3.76,-2.15,4.13,5.06,2.53,3,3.15,1.40,None,'indigo')
}


def begin():
    h.begin()
    global paint,leaf,moss,brick,blue,chestnut,tan,wheat
    tex = h.TEX/'wood.jpg'
    leaf = material('Meadow lacquer','328070',tex)
    moss = material('Painted reed','55705d',tex)
    brick = material('Lacquer red','c9513e',tex)
    blue = material('Rainy indigo','385071',tex)
    chestnut = material('Ironwood','754534',tex)
    tan = material('Split reeds','efc079',tex)
    wheat = material('Wet reeds','facb80',tex)
    paint = dict(jade=leaf,ochre=tan,rose=brick,indigo=blue)


def bar(b, mat, a, z, size=.046):
    b.stem(mat,[a,z],[size,size],7)


def board(b,mat,x0,x1,y0,y1,z,d=.095):
    if x1-x0 > .001 and y1-y0 > .001:
        b.box(mat,((x0+x1)*.5,(y0+y1)*.5,z), (x1-x0,y1-y0,d))


def twill(b,x0,x1,y0,y1,z,reverse=False):
    """Bias-woven slats across the solid inset. Alternate the diagonal at each column."""
    board(b,h.bamboo,x0,x1,y0,y1,z,.075)
    n = max(1,round((x1-x0)/.116))
    w = (x1-x0)/n
    count = max(1,round((y1-y0)/.076))
    step = (y1-y0)/count
    for col in range(n):
        for row in range(count-1):
            x = x0+w*col
            y = y0+row*step+.014
            p,q = (.0,step*.81) if ((col%2)==0)^reverse else (step*.81,.0)
            def pt(dx,dy):
                return (x+dx,y+dy,z+.042)
            b.quad((wheat,tan,h.wood,wheat)[(row+col//3)%4],pt(0,p),pt(w,q),
                   pt(w,q+step*.88),pt(0,p+step*.88))
    for y in (y0,y1):
        b.box(h.wood,((x0+x1)*.5,y,z+.036),(x1-x0+.047,.075,.084))
    for x in (x0+.032,x1-.032):
        b.box(h.post,(x,(y0+y1)*.5,z+.045),(.092,y1-y0+.07,.092))


def shutter(b,x,y,z,w,height,accent,blind=True):
    board(b,h.shadow,x-w*.5,x+w*.5,y,y+height,z,.064)
    for i in (-1,1):
        edge = x+i*(w*.5+.042)
        b.box(chestnut,(edge,y+height*.5,z+.046),(.09,height+.18,.086))
        for row in range(4):
            b.box(accent,(edge+i*.149,y+height*(row+.5)/4,z+.17),
                  (.32,height*.25-.012,.06),(0.,-i*.64,0.))
    for d in (-.04,height+.04):
        b.box(h.wood,(x,y+d,z+.08),(w+.26,.095,.18))
    for i in range(5):
        b.box(h.post,(x+w*(i-2)/5,y+height*.5,z+.04),(.024,height,.03))
    if blind:
        rolled_blind(b,x,y+height+.10,z+.20,w+.3,height*.42)


def rolled_blind(b,x,y,z,w,drop):
    rows = max(round(drop/.041),3)
    for i in range(rows):
        d = drop*i/rows
        b.box(tan if i%3==1 else wheat,(x,y-d,z+d*.19),(w,drop/rows*.92,.036),(-.18,0,0))
    for s in (-.37,.37):
        bar(b,chestnut,(x+w*s,y,z+.025),(x+w*s,y-drop,z+.025+drop*.19),.009)
    bar(b,h.bamboo,(x-w*.515,y-drop,z+drop*.19),(x+w*.515,y-drop,z+drop*.19),.044)


def door(x,z,w,hi,accent,y=0.):
    b = Batch('DoorFrame_1')
    board(b,h.shadow,x-w*.5,x+w*.5,y,y+hi,z)
    for i in range(8):
        xp = x+w*((i+.5)/8-.5)
        b.box(h.wood if i%2 else h.post,(xp,y+hi*.5,z+.065),(w/8-.01,hi-.06,.079))
    for d in [-1,1]:
        b.box(chestnut,(x+d*w*.5,y+hi*.5+.036,z+.068),(.132,hi+.072,.16))
        b.box(h.brass,(x+d*.092,y+.99,z+.16),(.04,.28,.056))
        for lift in [.24,hi-.24]:
            b.box(accent,(x+d*w*.231,y+lift,z+.12),(w*.423,.116,.042))
    b.box(h.post,(x,y+hi,z+.083),(w+.42,.151,.185))
    b.box(h.stone,(x,y+.048,z+.143),(w+.30,.096,.44))
    b.build()


def posts(b,x,z,top,accent):
    b.box(h.stone,(x,.157,z),(.324,.314,.324))
    b.stem(h.post,[(x,.248,z),(x,top,z)],[.123,.108],12)
    for y,mat,thick in [(.33,chestnut,.11),(top-.26,accent,.14),(top-.178,h.honey,.035)]:
        bar(b,mat,(x,y-thick/2,z),(x,y+thick/2,z),.14)
    for s in [-1.,1.]:
        bar(b,h.wood,(x,top-.65,z),(x+s*.46,top-.1,z),.061)


def balustrade(b,x0,x1,z,deck):
    b.box(h.post,((x0+x1)*.5,deck+.78,z),(x1-x0+.07,.093,.124))
    b.box(h.post,((x0+x1)*.5,deck+.12,z),(x1-x0,.082,.081))
    n = max(2,round((x1-x0)/.164))
    for i in range(n+1):
        x = x0+(x1-x0)*i/n
        b.stem(h.wood,[(x,deck+y,z) for y in [.13,.24,.36,.49,.60,.76]],
               [.038,.031,.051,.028,.032,.046],6)


def flight(b,x0,z,run,height,width):
    count = math.ceil(height/.19)
    for i in range(count):
        u = (i+.5)/count
        b.box(h.wood,(x0+run*u,(i+1)*height/count-.055,z),(abs(run)/count+.012,.11,width))
    for s in [-1.,1.]:
        zz = z+s*(width*.5-.052)
        for amt in [.0,.84]:
            bar(b,h.post,(x0,amt,zz),(x0+run,amt+height,zz),.056)
        for i in range(count+1):
            at = i/count
            bar(b,h.post,(x0+at*run,height*at,zz),(x0+at*run,height*at+.855,zz),.027)


def wall(b,w,rear,z,top):
    b.box(h.stone,(0,.115,(rear+z)*.5),(w*2,.23,z-rear))
    b.box(h.bamboo,(0,top*.5,rear),(w*2,top,.13))
    for s in (-1,1):
        b.box(h.bamboo,(s*w,top*.5,(rear+z)*.5),(.12,top,z-rear))
        for y in [.27,top-.14,top*.51]:
            b.box(h.wood,(s*w,y,(rear+z)*.5),(.194,.104,z-rear+.14))
        for i in range(6):
            zz = rear+(z-rear)*i/5
            b.box(h.post,(s*w,top*.5,zz),(.17,top,.138))
            xx = s*w*i/5
            b.box(h.post,(xx,top*.5,rear),(.146,top,.163))
        for j in [1,3]:
            x = s*(w+.079)
            center = rear+(z-rear)*(j+.5)/5
            pane = (z-rear)*.143
            b.box(h.shadow,(x,top*.60,center),(.03,top*.33,pane))
            for n in range(5):
                b.box(h.wood,(x+s*.038,top*.60,center+pane*(n-2)*.238),(.048,top*.34,.038))


def frontage(key,b,aid,w,z,height,at,accent):
    openings = list(PANES.get(aid,[]))
    if at is not None and key!='bakery':
        span = {'photo':1.12,'hall':2.16,'post':1.29,'library':1.16,'weaving':.80}.get(key,1.)
        openings.append([at-span*.5,at+span*.5,0,2.21,z])
        door(at,z-.074,span,2.21,accent)
    left = -w
    for x0,x1,y0,y1,depth in sorted(openings):
        if x0-left>.09:
            twill(b,left,x0,.11,height,z)
        elif x0>left:
            board(b,h.post,left,x0,.07,height,z)
        left = x1
        if y0<=0:
            board(b,h.bamboo,x0,x1,y1,height,z)
            continue
        board(b,h.wood,x0,x1,.04,y0,depth-.045)
        board(b,h.bamboo,x0,x1,y1,height,depth-.04)
        for x in [x0-.033,x1+.033]:
            b.box(h.post,(x,height*.5,(z+depth)*.5),(.082,height,abs(z-depth)+.144))
        for y in [y0-.038,y1+.04]:
            b.box(h.wood,((x0+x1)*.5,y,depth+.024),(x1-x0+.074,.084,.182))
        for k in range(max(1,round((x1-x0)/.132))):
            x = x0+(k+.5)*(x1-x0)/max(1,round((x1-x0)/.132))
            b.box(h.post,(x,y0*.5,depth+.007),(.045,y0,.043))
    if w-left>.08:
        twill(b,left,w,.10,height,z,True)
    if key=='bakery':
        for x in [.478,1.273]:
            b.box(accent,(x,1.155,z+.102),(.11,2.28,.105))
        b.box(h.brass,(1.275,1.12,z+.2),(.024,.3,.098))
    if not PANES.get(aid):
        for x in {'hall':[-4.62,-2.27,2.25],'rental':[-3.64,1.46,3.53],
                  'library':[-1.52,1.52]}.get(key,[-.90]):
            shutter(b,x,.886,z+.114,1.1 if key!='hall' else 1.42,1.12,accent)


def upper(key,b,w,back,z,eave,deck,accent):
    # A recessed upper room. Light passes between the colonnade and wall.
    face = z-.84
    wall(b,w,back,face,eave-deck)
    obj = b.build()
    obj.location.z = deck
    b = Batch('Upper_gallery')
    b.box(h.wood,(0,deck-.091,(z+back)*.5),(2*w+.38,.185,z-back+.18))
    b.box(h.post,(0,deck-.165,z),(2*w+.54,.218,.194))
    twill(b,-w,w,deck+.032,eave,face)
    n = max(2,round(w/1.22))
    for i in range(n):
        x = -w+2*w*(i+.5)/n
        shutter(b,x,deck+.47,face+.116,min(w*1.23/n,1.25),.97,accent,i%2==0)
    open_end = w-1.12 if key=='rental' else w
    balustrade(b,-w,open_end,z-.09,deck)
    for i in range(n+1):
        x = -w+2*w*i/n
        b.box(h.post,(x,(eave+deck)*.5,z-.07),(.125,eave-deck+.09,.125))
        if i<n:
            bar(b,h.wood,(x,eave-.52,z-.07),(x+.38,eave-.036,z-.07),.046)
    b.box(h.post,(0,eave-.04,z-.07),(2*w+.24,.147,.148))
    for x in [-w,w]:
        b.box(h.post,(x,deck+.77,face+.416),(.076,.103,.87))
    if key=='rental':
        flight(b,w-4.02,z+.43,3.16,deck,.81)
    b.build()
    textile = Batch('Veranda_weaving')
    colors = {'store':[h.teal,h.berry],'bakery':[h.honey],'weaving':[h.berry,h.teal,h.honey],
              'photo':[h.teal,h.honey],'garden':[h.teal],'rental':[h.honey,h.berry,h.teal]}.get(key,[])
    for i,col in enumerate(colors):
        x = -w+.72+(i*.83 if key!='rental' else i*1.46)
        if key=='photo':x = -.85+i*.84
        h.cloth(textile,x,deck+.82,z+.018,.696,.77,col)
    if colors:textile.build()


def cornice(b,key,w,z,y,accent):
    # A distinct rigid fascia for lettering, extending to the plane of the
    # projecting outer posts. The visible ink is placed by the engine.
    length = min(w*1.65,3.6 if key!='hall' else 4.14)
    b.box(chestnut,(0,y,z-.064),(length+.2,.674,.116))
    b.box(chestnut if accent==tan else accent,(0,y,z),(length,.536,.07))
    for d in [-1.,1.]:
        b.box(h.honey,(0,y+d*.243,z+.041),(length-.075,.021,.012))
        for i in range(2):
            b.box(h.honey,(d*(length*.5-.155-.132*i),y,z+.05),
                  (.128-.028*i,.128-.028*i,.03),(0,0,.785))
        b.box(h.post,(d*(length*.5-.18),y+.28,z-.129),(.072,.56,.09))


def market_tables():
    # Only the loose produce and its supporting crates from the original
    # asset. No walls, floor, awning or original lettering are retained.
    for ob in parts(MODELS/'S01.glb'):
        if '__display' not in ob.name or ob.name.startswith(('Lettering','ink')):
            bpy.data.objects.remove(ob,do_unlink=True)
        else:
            ob.name = 'Fruit_'+ob.name


def build(key):
    aid,extent,back,front,eave,rise,tile,z,at,sign,tone = STREET[key]
    begin()
    accent = paint[tone]
    w = extent-(.37 if key in ('flowers','bakery') else .54)
    if key=='store':w=3.22
    deck = {'garden':2.35,'photo':2.64,'rental':2.96,'store':3.08,'bakery':3.17,'weaving':3.18}.get(key)
    lower = deck or eave
    frame = Batch('Street_joinery')
    wall(frame,w,back+.41,z,lower)
    frontage(key,frame,aid,w,z,lower,at,accent)
    frame.build()
    near = front-(1.24 if key=='rental' else .39)
    if deck:
        upper(key,Batch('Bamboo_loft'),w,back+.36,near,eave,deck,accent)
    porch = Batch('Shaded_veranda')
    for x in [-w,w]:
        posts(porch,x,near,lower,accent)
    if key=='hall':
        for x in [-2.22,2.22]:
            posts(porch,x,near,eave,accent)
        for i in range(3):
            porch.box(h.stone,(0,.067+i*.124,3.86-.13*i),(5.12-.06*i,.136,2.77-.3*i))
        for x in [-2.51,2.51]:
            bar(porch,h.post,(x,.65,3.),(x,.65,4.6),.057)
            for zz in [3.,4.6]:
                bar(porch,h.post,(x,.28,zz),(x,.76,zz),.059)
        for x in [-4.67,-2.27,2.25]:
            rolled_blind(porch,x,3.58,near-.09,1.82,.73)
    if key=='post':
        shutter(porch,3.19,1.02,z+.09,1.04,1.17,accent)
        shutter(porch,-3.17,1.02,z+.09,1.04,1.17,accent)
    if key=='flowers':
        for x in [-1.74,1.63]:
            rolled_blind(porch,x,3.33,near,1.3,.71)
    if key=='rental':
        for x in (-2.82,.11,2.96):
            posts(porch,x,near,lower,accent)
    porch.box(h.post,(0,lower-.06,near),(w*2+.52,.157,.192))
    porch.build()
    if sign:
        b = Batch('Painted_fascia')
        cornice(b,key,w,sign,sign_height(key),accent)
        b.build()
    if key in ('store','bakery','weaving'):
        b = Batch('Canvas_pergola')
        for i in range(20):
            u = i/19.
            b.box(h.bamboo if i%3 else tan,(0,2.922-.24*u,2.58+1.09*u),
                  (2*w+.36,.045,.067),(.21,0.,0.))
        for i in range(10):
            x = -w+2*w*i/9
            bar(b,h.post,(x,2.84,2.59),(x,2.60,3.73),.035)
        b.build()
    if key=='store':market_tables()
    woodwork('teahouse','Rodin_hip_tiles',(0,eave-.16,(front+back)*.5),
             (extent*2,rise+.16,front-back),True,tile)
    if key=='hall':
        woodwork('teahouse','Upper_lantern_roof',(0,eave+1.62,-1.42),(7.21,2.48,7.51),True,3)
    export('RV_'+key)


def sign_height(key):
    return {'store':3.095,'bakery':3.16,'flowers':2.68,'weaving':3.18,
            'post':3.18,'hall':3.34,'library':2.80}[key]


if __name__=='__main__':
    for key in sys.argv[sys.argv.index('--')+1:] or STREET:
        build(key)
