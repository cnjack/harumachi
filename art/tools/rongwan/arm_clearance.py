"""Fit the hero's free hands to the palm axis and the loose trousers at export."""
import numpy as np
from scipy.ndimage import gaussian_filter1d, maximum_filter1d
from scipy.spatial.transform import Rotation
from cast import SIDES, align, mix, norm, smooth, unit


def fit(c, name, times, t, q):
    # Keep the take's wrist roll and finger animation. Measure bend from
    # the middle of the four knuckles, not the off-centre middle finger.
    m = c.joints(t, q)
    idx = c.index
    for side, _ in SIDES:
        hand, fore = (idx[side+k] for k in ('Hand','ForeArm'))
        fingers = [idx[side+'Hand'+k+'1'] for k in ('Index','Middle','Ring','Pinky')]
        wrist = m[:,hand,:3,3]
        palm = m[:,fingers][:,:,:3,3].mean(1)-wrist
        lower = wrist-m[:,fore,:3,3]
        theta = np.arctan2(norm(np.cross(palm,lower)),(lower*palm).sum(1,keepdims=True))
        # Preserve active flexion for a cast or a dance. Keep a resting
        # hand closer to the forearm, without locking the joint.
        limit = np.radians(38. if name in ('dance','cast','throw','collect','sit') else 7.)
        turn = np.maximum(0.,theta-limit)/np.maximum(theta,1e-6)
        if turn.any():
            goal = m[:,fore,:3,:3].transpose(0,2,1) @ align(palm,lower) @ m[:,hand,:3,:3]
            q[:,hand] = mix(q[:,hand], Rotation.from_matrix(goal).as_quat(), turn)

    if name in ('cast','sit','talk','scoop','splash','dance'):
        clear_shirt(c,name,times,t,q)

    # Keep the arms of seated, raised or already clear poses as authored.
    if name in ('run','dance','cast','sit','beat','circle','scoop'):
        return
    m = c.joints(t,q)
    for side, sign in SIDES:
        arm = idx[side+'Arm']
        shoulder = m[:,arm,:3,3]
        thigh = m[:,idx[side+'UpLeg'],:3,3]
        shin = m[:,idx[side+'Leg'],:3,3]
        leg = unit(shin-thigh)
        lateral = sign*unit(m[:,idx['LeftUpLeg'],:3,3]-m[:,idx['RightUpLeg'],:3,3])
        # Include the heel of the palm, both edges and the curled fingertips.
        names = ['Hand','HandIndex1','HandPinky1','HandThumb3','HandIndex3','HandMiddle3','HandPinky3']
        probes = m[:,[idx[side+n] for n in names]][:,:,:3,3]
        gap = probes-thigh[:,None]
        depth = (gap*leg[:,None]).sum(2,keepdims=True)
        radial = gap-leg[:,None]*np.clip(depth,0.,.29)
        distance = norm(radial)
        thickness = np.array([.052,.042,.042,.027,.027,.027,.027])
        radius = .107+.020*(1.-smooth((depth[:,:,0]-.05)/.08))
        need = np.maximum(0.,radius+thickness-distance[:,:,0])
        # Open the upper arm in a small arc before the fingers reach the
        # side seam. Where the hand swings in front, follow the fabric round.
        closest = need.argmax(1)
        rows = np.arange(len(t))
        travel = probes[rows,closest]-shoulder
        away = unit(unit(radial[rows,closest])+.65*lateral)
        push = away*need.max(1,keepdims=True)
        width = max(1.,.041*(len(t)-1)/times[-1])
        swing(c, m, q, arm, travel, push, width, 1.2, loop=name=='walk')


def clear_shirt(c, name, times, t, q):
    # Sweep the forearm round the shirt as the hand crosses the body.
    # Fit in the moving chest plane, not the world axes of the dance.
    m = c.joints(t,q)
    def p(joint):
        return m[:,c.index[joint],:3,3]
    rise = unit(p('Neck')-p('Hips'))
    ahead = unit(np.cross(p('LeftArm')-p('RightArm'),rise))
    across = np.cross(rise,ahead)
    for side, sign in SIDES:
        shoulder = p(side+'Arm')
        elbow, wrist = p(side+'ForeArm'),p(side+'Hand')
        ray = np.linspace(0.,1.,7)[None,:,None]
        probes = np.concatenate([elbow[:,None]*(1.-ray)+wrist[:,None]*ray,
                                 p(side+'HandThumb3')[:,None],p(side+'HandMiddle1')[:,None]],1)
        offset = probes-p('Hips')[:,None]
        if name=='dance':
            # The turn carries the chest sideways over the planted foot.
            center = p('Spine2')-p('Hips')
            offset -= (center-rise*(center*rise).sum(1,keepdims=True))[:,None]
        h = (offset*rise[:,None]).sum(2)
        radial = offset-rise[:,None]*np.clip(h,0.,.29)[:,:,None]
        x = (radial*across[:,None]).sum(2)
        z = (radial*ahead[:,None]).sum(2)
        margin = np.array([.051,.056,.058,.056,.050,.044,.038,.046,.048])
        shell = np.sqrt((x/.156)**2+(z/.129)**2+((h-np.clip(h,0.,.29))/.12)**2)
        need = np.maximum(0.,.148*(1.-shell)+margin)
        contact = np.arange(len(t)),need.argmax(1)
        travel = probes[contact]-shoulder
        outward = unit(radial[contact]+.052*sign*across)
        ahead_turn = unit(outward+.45*ahead)
        shift = ahead_turn*need.max(1,keepdims=True)
        width = max(.9,.039*(len(t)-1)/times[-1])
        swing(c, m, q, c.index[side+'Arm'], travel, shift, width, 1.25)


def swing(c, m, q, arm, travel, shift, width, allowance, loop=False):
    # Spread the peak clearance over neighbouring frames before smoothing.
    # Otherwise filtering the contact frame alone pulls it back into cloth.
    pitch = Rotation.from_matrix(align(travel,travel+shift)).as_rotvec()
    mode = 'wrap' if loop else 'nearest'
    margin = maximum_filter1d(norm(pitch),2*round(width)+1,axis=0,mode=mode)
    delta = gaussian_filter1d(unit(pitch)*margin*allowance,width,axis=0,mode=mode)
    if loop:
        delta[-1] = delta[0]
    if np.any(delta):
        parent = m[:,c.r.parents[arm],:3,:3]
        rot = parent.transpose(0,2,1) @ Rotation.from_rotvec(delta).as_matrix() @ m[:,arm,:3,:3]
        q[:,arm] = Rotation.from_matrix(rot).as_quat()
