"""Fit the motion takes to each Rodin rig before export. No runtime pose overrides."""
import numpy as np
from scipy.spatial.transform import Rotation
from scipy.optimize import brentq
from cast import SIDES, align, norm, unit, mix


def put(c,q,mats,joint,basis):
    i = c.index[joint]
    parent = c.r.parents[i]
    local = mats[:,parent,:3,:3].transpose(0,2,1) @ basis if parent>=0 else basis
    q[:,i] = Rotation.from_matrix(local).as_quat()


def leg_planes(c,t,q,stand=False,lift=None):
    # Preserve the provider's ankle path and toe roll. Keep each flexion
    # plane forward, including at full extension, throughout the shoe flight.
    m = c.joints(t,q)
    for side,sign in SIDES:
        i,j,k = [c.index[side+s] for s in ('UpLeg','Leg','Foot')]
        hip,knee,heel = (m[:,idx,:3,3] for idx in (i,j,k))
        a,b = norm(knee-hip),norm(heel-knee)
        track = sign*heel[:,0]
        heel[:,0] = sign*np.maximum(track,.066 if c.who=='mio' else .037)
        if stand and c.who=='aoi':
            heel[:,0] = sign*.081
        if lift is not None:
            heel[:,1] += lift[side]
        axis = unit(heel-hip)
        distance = np.minimum(norm(heel-hip), (a+b)*(.9987 if stand else .9995))
        along = (a*a-b*b+distance**2)/(2.*distance)
        pole = unit(np.array([0.,0.,1.])-axis*axis[:,2:3])
        offset = np.sqrt(np.maximum(a*a-along*along,0.))
        upper = along*axis+offset*pole
        lower = axis*distance-upper
        c.align_chain(t,q,side+'UpLeg',side+'Leg',upper.T)
        c.align_chain(t,q,side+'Leg',side+'Foot',lower.T)
        put(c,q,c.joints(t,q),side+'Foot',m[:,k,:3,:3])


def level_shoulders(c,t,q,running):
    # Remove excess lateral lean, preserving forward pitch and the yaw of
    # each step. Work in deformation space, independent of bone roll.
    for name in ('Spine2','Head'):
        i = c.index[name]
        m = c.joints(t,q)
        now = m[:,i,:3,:3]
        delta = now @ c.rest[i,:3,:3].T
        # Keep the neck upright while twisting. A large tilt combined
        # with yaw otherwise tips the spine to the side in model space.
        z = delta[:,:,2]
        # A shorter stride needs less axial twist to let the arms
        # counterbalance the feet, particularly with a narrow shoulder span.
        yaw_weight = .53 if running and c.who=='mio' else 1.
        if running and c.who=='sora':
            # The chest used to pitch forward by 46 degrees twice a stride
            # when its yaw crossed zero. Bound pitch independently of yaw.
            yaw_weight = .50 if name=='Spine2' else .74
        front = unit(z*np.array([yaw_weight,0,1]))
        horizontal = np.cross([0,1,0],front)
        lean = np.arctan2(-z[:,1],norm(z*np.array([1,0,1])).ravel())
        # Bound lateral deviation of the up-vector even at peak yaw.
        limit = (.034 if name=='Spine2' else .012)/np.maximum(abs(front[:,0]),.01)
        if running and c.who=='sora':
            limit = np.minimum(limit,.092 if name=='Spine2' else .046)
        tilt = np.clip(lean,-limit,limit)[:,None]
        aim = front*np.cos(tilt)-np.array([0,1,0])*np.sin(tilt)
        basis = np.stack((horizontal,np.cross(aim,horizontal),aim),axis=-1)
        put(c,q,m,name,basis @ c.rest[i,:3,:3])
    for side,_ in SIDES:
        i = c.index[side+'Shoulder']
        q[:,i] = mix(c.r.q[i],q[:,i],.24)


def compact_arms(c,t,q,original):
    # Same physical target as author_crossbody_running_style.py, with the
    # Humanoid rest transforms and the actual timing of Rodin take 200.
    m = c.joints(t,q)
    ids = c.index
    def p(name):
        return m[:,ids[name],:3,3]
    up = unit(p('Neck')-p('Hips'))
    across = p('LeftArm')-p('RightArm')
    right = unit(across-up*(across*up).sum(-1,keepdims=True))
    forward = np.cross(right,up)
    chest = p('Spine2')
    if c.who=='sora':
        # Roll both shoulders forward as the runner leans over the next step.
        for side,s in SIDES:
            collar = p(side+'Arm')-p(side+'Shoulder')
            c.align_chain(t,q,side+'Shoulder',side+'Arm',(collar+.065*forward).T)
    for side,s in SIDES:
        a,b,d = [ids[side+k] for k in ('Arm','ForeArm','Hand')]
        old = original[:,b,:3,3]-original[:,a,:3,3]
        swing = np.arctan2(old[:,2],-old[:,1])
        stride = -p(side+'Foot')[:,2]
        weight = .8 if c.skirt else .46
        phase = (1-weight)*(swing-swing.min())/np.ptp(swing)+weight*(stride-stride.min())/np.ptp(stride)
        phase = ((phase-phase.min())/np.ptp(phase))[:,None]
        if c.skirt:
            # A shorter skirted stride dwells a little longer at the end
            # of the forward swing. Ease the shoulder into that reversal.
            phase = phase+.7*phase**3*(1-phase)
        # Forward elbow near the waist, forearm turned across the chest.
        flat = unit(forward*np.array([1,0,1]))
        outward = np.cross([0,1,0],flat)
        rear = unit(s*.31*right-.64*up+.60*forward)
        if c.who == 'sora':
            # Keep the hand on a fore-aft track beside the ribs. The original
            # chest yaw and elbow sweep used to add up at both reversals.
            # Filter cyclically, excluding the repeated last key.
            cycle = phase[:-1]
            phase = .66*cycle + .17*(np.roll(cycle,1,0)+np.roll(cycle,-1,0))
            phase = np.concatenate((phase,phase[:1]))
            swing_axis = unit(.38*flat+np.array([0.,0.,.62]))
            lateral = np.cross([0,1,0],swing_axis)
            upper = unit(-up+s*(.30-.215*phase)*lateral+(-.48+.91*phase)*swing_axis)
            guide = unit(swing_axis-s*lateral*(.10+.109*phase))
            preferred = guide
            flex = np.deg2rad(88.+7.*phase)
        else:
            target = 94.5
            high = np.deg2rad(16)
            yaw = np.deg2rad(49)
            raised = np.cos(high)*(np.cos(yaw)*flat-s*np.sin(yaw)*outward)+np.array([0,np.sin(high),0])
            front = []
            for j in range(len(t)):
                def bearing(lift):
                    return unit(-up[j]-s*.144*right[j]+lift*forward[j])
                pitch = brentq(lambda f: bearing(f)@raised[j]-np.cos(np.deg2rad(target)),-3,3)
                front.append(bearing(pitch))
            back = unit(-up+s*.255*right-.61*forward)
            upper = unit(back*(1.-phase)+np.asarray(front)*phase)
            preferred = unit(rear*(1.-phase)+raised*phase)
            flex = np.deg2rad(87.5+(target-87.5)*phase)
        perp = unit(preferred-upper*(upper*preferred).sum(-1,keepdims=True))
        lower = upper*np.cos(flex)+perp*np.sin(flex)
        c.align_chain(t,q,side+'Arm',side+'ForeArm',upper.T)
        c.align_chain(t,q,side+'ForeArm',side+'Hand',lower.T)
        # Keep the original closed fingers. Aim the whole metacarpal plane
        # slightly inward instead of bending the wrist toward the shoulder.
        final = c.joints(t,q)
        wrist = final[:,d,:3,3]
        tips = [ids[side+'Hand'+f+'1'] for f in ('Index','Middle','Ring','Pinky')]
        palm = final[:,tips][:,:,:3,3].mean(1)-wrist
        inward = unit(chest-wrist-lower*((chest-wrist)*lower).sum(-1,keepdims=True))
        put(c,q,final,side+'Hand',align(palm,lower+.087*inward)@final[:,d,:3,:3])


def skirt_step(c,times,t,q):
    # Reducing the stride for the long skirt also reduces knee flexion. At
    # transfer, the trailing shoe was staying down as the new heel landed.
    # Measure the two deformed soles, preserving foot pitch and stride. Lift
    # only the lower ankle and solve the knee again for a smooth handover.
    ids, coeff = c.sole
    mats = c.joints(t,q)[:,ids] @ c.inverse[ids]
    heights = mats[:,:,1,:].reshape(len(t),-1) @ coeff
    soles = {}
    for side,_ in SIDES:
        bones = [c.index[side+name] for name in ('Foot','ToeBase')]
        verts = c.shoe_vertices
        weight = (c.weights[verts]*np.isin(c.ids[verts],bones)).sum(1)
        soles[side] = heights[:,weight>.35].min(1)
    phase = times/times[-1]
    swing = .034*np.sin(2*np.pi*phase)**3
    correction = swing-(soles['Right']-soles['Left'])
    leg_planes(c,t,q,lift={'Left':np.maximum(-correction,0.),
                           'Right':np.maximum(correction,0.)})


def lin_stride(c,t,q,running):
    # The rest mesh has asymmetric toe-out. Use each shoe's length axis
    # even as the toes curl under and the ankle-to-toe vector turns vertical.
    for side,s in SIDES:
        m = c.joints(t,q)
        i = c.index[side+'Foot']
        bones = [i,c.index[side+'ToeBase']]
        feet = (c.weights*np.isin(c.ids,bones)).sum(1)>.75
        shoe = c.pos[feet & (c.pos[:,1]<.119)]
        axis = np.linalg.svd(shoe-shoe.mean(0),full_matrices=False)[2][0]
        axis *= np.sign(axis[2])
        v = (m[:,i,:3,:3] @ c.inverse[i,:3,:3]) @ axis
        pitch = np.arctan2(v[:,1],v[:,2])
        angle = np.deg2rad(3.0*s)
        aim = np.stack((np.cos(pitch)*np.sin(angle),np.sin(pitch),np.cos(pitch)*np.cos(angle)),axis=1)
        put(c,q,m,side+'Foot',align(v,aim)@m[:,i,:3,:3])

        # Roll the whole closed fist in the forearm's frame. The long axis
        # follows the swing. Keep the thumb side up when the elbow flexes.
        wrist = c.index[side+'Hand']
        elbow = c.index[side+'ForeArm']
        def point(name):
            return m[:,c.index[side+name],:3,3]
        hand = point('Hand')
        lower = unit(hand-point('ForeArm'))
        direction = unit(.5*(point('HandMiddle1')+point('HandRing1'))-hand)
        if running:
            # Preserve compact_arms' inward wrist angle around the full row of
            # knuckles. Measuring only two would push the wrist back out.
            knuckles = [point('Hand'+finger+'1') for finger in ('Index','Middle','Ring','Pinky')]
            direction = unit(np.mean(knuckles,axis=0)-hand)
        across = point('HandIndex1')-point('HandPinky1')
        normal = s*unit(np.cross(direction,across))
        target = np.array([-s,0.,0.])
        straight = direction if running else unit(.42*direction+.58*lower)
        inside = unit(target-straight*(target*straight).sum(1,keepdims=True))
        if running:
            # The forward arm crosses the chest, so the palm plane must
            # follow that turn instead of reversing at the front of a step.
            inside = unit(.55*inside+.45*normal)
        basis = np.stack((straight,inside,np.cross(straight,inside)),axis=2)
        before = np.stack((direction,normal,np.cross(direction,normal)),axis=2)
        desired = basis @ before.transpose(0,2,1) @ m[:,wrist,:3,:3]
        roll = np.arctan2((np.cross(normal,inside)*lower).sum(1),(normal*inside).sum(1))
        twist = Rotation.from_rotvec(lower*(.66*roll[:,None])).as_matrix()
        put(c,q,m,side+'ForeArm',twist@m[:,elbow,:3,:3])
        put(c,q,c.joints(t,q),side+'Hand',desired)


def refine(c,name,times,t,q):
    original = c.joints(t,q)
    leg_planes(c,t,q)
    if c.who=='mio' and name=='walk':
        skirt_step(c,times,t,q)
    level_shoulders(c,t,q,name=="run")
    if name=='run':
        compact_arms(c,t,q,original)
    else:
        # Keep hands clear of the shirt even as the torso levels.
        for side,sign in SIDES:
            upper = original[:,c.index[side+'ForeArm'],:3,3]-original[:,c.index[side+'Arm'],:3,3]
            upper[:,0] = sign*np.maximum(.047,upper[:,0]*sign)
            c.align_chain(t,q,side+'Arm',side+'ForeArm',upper.T)
    if c.who=='sora':
        lin_stride(c,t,q,name=='run')
    return dense(times,t,q)


def continuous_root(t, floor, air):
    # Rodin 200 travels a little across the cut. Close the loop with a
    # periodic filter, preserving foot timing and the two flight phases.
    from scipy.ndimage import gaussian_filter1d
    def smooth(values, sigma):
        loop = gaussian_filter1d(values[:-1], sigma, mode='wrap')
        return np.r_[loop,loop[:1]]
    t[:,0,2] = .36*smooth(t[:,0,2],2.8)
    # A change of lowest shoe (heel to toe, then across feet) must not
    # snap the hips. Smooth the flight envelope, never lower a planted sole.
    support = t[:,0,1]-floor
    height = smooth(support+.067*air,2.9)
    t[:,0,1] = np.maximum(support+.007, height+.009)


def dense(times,t,q):
    # Check the curved shoe path between stock frames at 120 Hz.
    n = 4*(len(times)-1)
    frame = np.arange(n+1)/4
    i = np.minimum(frame.astype(int),len(times)-2)
    f = (frame-i)[:,None,None]
    return np.linspace(0.,times[-1],n+1),t[i]+(t[i+1]-t[i])*f,mix(q[i],q[i+1],f)
