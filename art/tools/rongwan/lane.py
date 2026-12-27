"""Small buildings and furnishings in metres. Blender -b -P lane.py -- [cycle ...]"""
from pathlib import Path
import sys
import math
sys.path.insert(0,str(Path(__file__).resolve().parent))
import street as st
import houses as h
from workshop import Batch, material, export
from rodin_parts import sculpt


def porch(b,w,d,eave,rise,accent):
    h.hip(b,w,d,eave,rise,max(0,d-w),.65)
    for x in (-w+.29,w-.29):
        for z in (-d+.27,d-.27):
            st.posts(b,x,z,eave,accent)
        b.box(h.post,(x,eave-.057,0),(.141,.164,d*1.89))
    for z in (-d+.27,d-.27):
        b.box(h.post,(0,eave-.08,z),(w*1.9,.163,.132))


def cycle(b):
    porch(b,1.96,1.04,2.10,.89,h.teal)
    st.twill(b,-1.61,1.61,.26,2.,-.73)
    for i in range(6):
        x = .55*(i-2.5)
        b.stem(h.ridge,[(x-.061,0,.02),(x-.061,.39,-.12),
                          (x,.451,-.15),(x+.061,.39,-.12),(x+.061,0,.02)],[.023]*5,8)
    b.box(h.ridge,(0,.036,.01),(3.20,.072,.13))


def shed(b):
    porch(b,1.14,1.23,2.19,.92,h.teal)
    b.box(h.bamboo,(0,1.01,-.16),(1.69,2.02,1.58))
    st.twill(b,-.87,.87,.29,2.02,.63)
    for i in (-1,1):
        b.box(h.stone,(i*.80,.094,0),(.18,.188,2.07))
        for k in range(7):
            b.box(st.chestnut,(i*.85,1.,-.84+k*.226),(.076,1.98,.032))
    st.door(.08,.719,1.,1.84,h.teal)
    st.rolled_blind(b,0,2.09,1.,1.6,.213)


def recycle(b):
    porch(b,1.43,.72,1.62,.65,st.leaf)
    st.twill(b,-1.12,1.12,.17,1.57,-.48)
    for i,finish in enumerate((st.blue,st.leaf,st.chestnut)):
        x = (i-1)*.64
        b.box(finish,(x,.536,.014),(.55,1.072,.65))
        b.box(h.shadow,(x,.86,.341),(.371,.121,.016))
        b.box(h.post,(x,1.076,.011),(.59,.05,.69))
        b.box(h.plaster,(x,.583,.351),(.465,.162,.026))


def books(b):
    h.hip(b,.845,.512,1.87,.55,0,.56)
    for s in [-1,1]:
        b.box(h.post,(s*.593,.91,0),(.103,1.82,.51))
        b.box(h.stone,(s*.593,.095,0),(.232,.19,.64))
        st.bar(b,h.wood,(s*.593,.105,0),(-s*.59,.64,0),.039)
    st.twill(b,-.576,.576,.65,1.79,-.235)
    for j in range(3):
        y = .681+.379*j
        b.box(st.chestnut,(0,y,0),(1.35,.073,.68))
        for i in range(13 if j==0 else 11):
            x = i*.077-.48
            ht = .19+.025*((j*3+i*7)%6)
            b.box([st.moss,st.tan,st.brick,st.blue,h.wood][(i*3+j)%5],
                  (x,y+.039+ht/2,.05),(.071,ht,.346))
            b.box(h.plaster,(x,y+.10,.225),(.045,.031,.007))


def tea(b):
    # Two display trays, return chute, coin slot and an eave over the buttons.
    jade = material('Baked jade enamel','307967')
    b.box(jade,(0,.905,0),(1.04,1.81,.725))
    b.box(h.shadow,(0,1.206,.361),(.917,.80,.031))
    for j in range(3):
        y = .828+.255*j
        for i in range(8):
            x = (i-3.5)*.11
            colour = (st.leaf,h.honey,st.brick,h.teal)[(i//2+j)%4]
            b.stem(colour,[(x,y+ht,.386) for ht in (0,.13,.153,.19)],
                   [.040,.04,.019,.018],10)
            st.bar(b,h.plaster,(x,y+.044,.386),(x,y+.107,.386),.042)
            st.bar(b,colour,(x,y+.177,.386),(x,y+.20,.386),.021)
            st.bar(b,h.paper,(x,y-.013,.422),(x,y-.013,.437),.024)
        b.box(h.wood,(0,y-.017,.377),(.96,.05,.097))
    b.box(h.shadow,(.29,.649,.379),(.27,.112,.046))
    b.box(h.brass,(.29,.649,.417),(.13,.024,.04))
    b.box(h.shadow,(0,.334,.391),(.776,.252,.075))
    b.box(st.chestnut,(0,.228,.446),(.84,.064,.170))
    for side in (-1,1):
        st.bar(b,h.bamboo,(side*.535,0,.32),(side*.535,1.96,.32),.045)
        for j in range(12):
            b.box(h.post,(side*.522,.105+.146*j,-.02),(.031,.095,.63))
    h.hip(b,.666,.50,1.987,.406,0,.51)
    b.box(st.chestnut,(0,1.734,.39),(1.013,.198,.056))


def lamppost(b):
    b.stem(h.stone,[(0,y,0) for y in [0,.083,.407,.545]],[.219,.196,.168,.113],8)
    b.stem(st.chestnut,[(0,.31,0),(0,4.10,0)],[.13,.081],12)
    for y in [.51,.57,2.82,2.89,3.80,4.02]:
        st.bar(b,h.brass,(0,y-.024,0),(0,y+.024,0),.137 if y<1 else .108)
    for s in (-1,1):
        st.bar(b,h.post,(0,3.94,0),(s*.572,3.94,0),.047)
        st.bar(b,h.post,(0,3.30,0),(s*.406,3.94,0),.037)
        st.bar(b,h.brass,(s*.434,3.766,0),(s*.434,3.957,0),.015)
    h.hip(b,.274,.274,4.12,.313,0,.40)
    # The two real Rodin pendants are instanced in Godot to share their atlas.


def pennant(b):
    b.stem(h.stone,[(0,0,0),(0,.12,0),(0,.54,0)],[.182,.184,.126],9)
    b.stem(h.post,[(0,.26,0),(0,4.54,0)],[.084,.066],12)
    for y in [.54,.61,1.98,3.87,4.07,4.31]:
        st.bar(b,h.brass,(0,y-.03,0),(0,y+.03,0),.088)
    st.bar(b,h.wood,(-.60,4.14,0),(.60,4.14,0),.043)
    h.cloth(b,.309,4.136,0,.391,1.98,h.berry,0,True)
    h.cloth(b,-.308,4.136,0,.392,1.53,h.teal,0,True)
    for x in [-.455,-.30,-.155,.155,.30,.455]:
        y = 2.61 if x<0 else 2.16
        b.stem(h.honey,[(x,y,0),(x,y-.096,0),(x,y-.195,0)],[.009,.022,.012],7)


def canopy(b):
    # Cap for the existing working farm shed. The original walls, oak
    # texture, tools, contact and door are retained.
    h.hip(b,1.37,1.50,1.895,1.34,.55,.74)
    for s in (-1,1):
        for z in (-1.07,1.09):
            st.posts(b,1.09*s,z,1.88,st.leaf)


if __name__=='__main__':
    designs = dict(cycle=cycle,shed=shed,recycle=recycle,books=books,tea=tea,
                   lamppost=lamppost,pennant=pennant,canopy=canopy)
    for key in sys.argv[sys.argv.index('--')+1:] or designs:
        st.begin()
        batch = Batch('Reedwork_'+key)
        designs[key](batch)
        batch.build()
        export('RV_'+key)
