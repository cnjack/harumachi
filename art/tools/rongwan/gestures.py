"""Author local gestures on the real Rodin upper-body motion and rest lengths.

Targets are directions in the actor's coordinates, independent of bone roll.
The curved blends, wrist lag and the pre-contact wind-up are baked into GLB.
"""
import numpy as np
from scipy.spatial.transform import Rotation


def bake(c, name, seconds):
    from cast import smooth, SIDES
    r = c.r
    times = np.linspace(0.,seconds,round(seconds*30)+1)
    u = times/seconds
    phase = 2*np.pi*u
    rise = smooth(u/.26) * smooth((1.-u)/.25)
    pulse = np.sin(phase)**2
    wind = np.sin(phase)
    t, q = [v[np.arange(len(u))%len(v)].copy() for v in c.idle]
    t[-1],q[-1] = t[0],q[0]
    ii = r.idx

    def local(joint,axis,angle):
        k = ii[joint]
        delta = Rotation.from_euler(axis,angle[:,None],degrees=True)
        q[:,k] = (Rotation.from_quat(q[:,k])*delta).as_quat()

    def aim(bone, end, direction, fraction):
        c.align_chain(t,q,bone,end,direction,fraction[:,None])

    # Hips and legs are held through greeting transitions. Flex the spine in
    # successive arcs, leaving the neck free to look toward the other player.
    bend = {
        'bow':34*rise, 'tend':30*rise, 'scoop':36*rise, 'splash':-10*wind*rise+13*rise,
        'sprinkle':11*rise, 'beat':7+6*pulse, 'stretch':-11*rise,
        'talk':4*pulse, 'circle':2*pulse,
    }.get(name,3*rise)
    local('Spine','x',bend*.55)
    local('Spine1','x',bend*.45)
    local('Neck','x',bend*(-.42 if name!='bow' else .3))
    local('Head','y',wind*(34. if name=='look' else 5.))
    if name in ('circle','talk','look'):
        local('Spine2','y',wind*(16. if name!='talk' else 7.))
    if name=='circle':
        local('Spine','z',7.*wind)
        side_step(c,t,q,phase)

    for side,s in SIDES:
        amount = rise
        upper, lower = (s*.18,-1,.02),(s*.04,-1,.16)
        if name=='wave':
            if s==1.: continue
            upper = (s*.86,.1,.38)
            lower = (s*.31*np.sin(phase*3.),1.,.18)
        elif name in ('bow','tend','scoop'):
            upper = (s*.17,-1,.24)
            lower = (-s*.47,-.75,.74)
            if name=='scoop':
                lower = (-s*.5,-1.+1.25*smooth((u-.39)/.29),.76)
            elif name=='tend':
                lower = (-s*.26,-.95+s*.5*wind,.47)
        elif name=='talk':
            upper = (s*.24,-1,.05)
            lower = (-s*.42,.24+s*.3*wind,1.)
            amount = rise*(.62+s*.36*wind)
        elif name=='look':
            continue
        elif name in ('stretch','cheer'):
            upper = (s*.75,.94,.26)
            lower = (s*.12,1.,.17)
            if name=='cheer':
                amount = rise*(.91+.09*np.cos(phase*3.))
        elif name=='splash':
            push = smooth((u-.27)/.26)
            upper = (s*(.23+.12*push),-.98+1.14*push,.28+.72*push)
            lower = (-s*.46+.6*s*push,.54-.48*push,1.)
        elif name=='sprinkle':
            upper = (s*.16,-.85,.65)
            lower = (-s*.48,.46,1.)
            if s>0:
                upper = (s*.27,-1.+.92*rise,.6)
                lower = (-s*.27+.20*wind,.71-.68*pulse,1.)
        elif name=='beat':
            beat = .5+.5*np.cos(phase*2.+(np.pi if s<0 else 0.))
            upper = (s*.25,-1.,.27+.26*beat)
            lower = (-s*.24,-.76+.99*beat,1.)
            amount = np.ones_like(u)
        elif name=='circle':
            upper = (s*.95,-.32+s*.40*wind,.25)
            lower = (s*.57,.38+s*.69*wind,.82)
            amount = np.ones_like(u)
        aim(side+'Arm',side+'ForeArm',upper,amount)
        aim(side+'ForeArm',side+'Hand',lower,amount)
        if name in ('wave','splash','circle','beat','sprinkle'):
            flick = .23*np.sin(phase*3.) if name=='wave' else .14*np.sin(phase*2.)
            aim(side+'Hand',side+'HandMiddle1',
                (lower[0]+s*flick,lower[1]+flick,lower[2]),amount*.86)
        if c.who=='sora' and name=='scoop':
            # Curled fingertips must clear the trousers when the arms hang.
            # Aim the forearms on both ends of the clip. Preserve the wrist
            # keys and let the original scooping motion take over at depth.
            hanging = 1.-smooth((np.minimum(u,1.-u)-.064)/.125)
            spread = .33 if side=='Left' else .285
            aim(side+'ForeArm',side+'Hand',(s*spread,-1.,.32+.68*rise),hanging)
    c.add(name,times,t,q,c.presets['idle'])


def side_step(c,t,q,phase):
    # Two weight transfers. Shift towards the support leg, then bend and
    # lift the free foot. Target ankles relative to the original ground
    # plane and preserve the sole angle rather than rotating the model.
    from cast import SIDES, norm, unit
    from gait import put
    source = c.joints(t,q)
    shift = np.sin(phase)
    scale = c.h/1.62
    t[:,0,0] += .051*scale*shift
    t[:,0,1] -= (.019+.021*np.sin(phase*2.)**2)*scale
    hips = c.joints(t,q)
    for side,sign in SIDES:
        i,j,k = [c.index[side+s] for s in ('UpLeg','Leg','Foot')]
        hi,knee,heel = [source[:,idx,:3,3] for idx in (i,j,k)]
        a,b = norm(hi-knee),norm(knee-heel)
        weight = np.maximum(-sign*shift,0.)**2
        goal = heel+weight[:,None]*np.array([sign*.048,.075,.105])*scale
        path = goal-hips[:,i,:3,3]
        forward = unit(path)
        length = np.minimum(norm(path),(a+b)*.999)
        projected = (a*a-b*b+length*length)/(2*length)
        pole = unit(np.array([0,0,1.])-forward*forward[:,2:3])
        thigh = projected*forward+np.sqrt(np.maximum(0,a*a-projected**2))*pole
        shin = length*forward-thigh
        c.align_chain(t,q,side+'UpLeg',side+'Leg',thigh.T)
        c.align_chain(t,q,side+'Leg',side+'Foot',shin.T)
        put(c,q,c.joints(t,q),side+'Foot',source[:,k,:3,:3])
