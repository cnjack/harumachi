"""Make the in-game cast from the ten motion takes in each skinned Agentic GLB.

Run reduce_cast.py first. No legacy geometry, bones or animation tracks are read.
The input and output are glTF Y-up. Actor height and movement units are metres.
"""
from hashlib import sha256
import json
import sys

import numpy as np
from scipy.spatial.transform import Rotation
from motion import Reader, Writer, MODELS, HEIGHT, RAW

PRESETS = {93:'idle',89:'walk',200:'run',85:'sit',25:'happy',9:'dance',66:'dance',
           114:'dance',30:'jump',41:'point',16:'cast',64:'throw',65:'throw',129:'collect'}
GESTURES = dict(wave=2.10, bow=1.9, talk=3.1, look=3.45, stretch=3.6, cheer=1.9,
                tend=3.2, scoop=1.7, splash=1.4, sprinkle=1.8, beat=1.0, circle=3.2)
SIDES = [('Left',1.),('Right',-1.)]


def norm(a):
    return np.linalg.norm(a, axis=-1, keepdims=True)


def unit(a):
    return a / np.maximum(norm(a),1e-10)


def smooth(u):
    v = np.clip(u,0.,1.)
    return v*v*(3.-2.*v)


def align(a, b):
    x, y = unit(a), unit(b)
    cross = np.cross(x,y)
    angle = np.arctan2(norm(cross), (x*y).sum(-1,keepdims=True))
    return Rotation.from_rotvec(unit(cross)*angle).as_matrix()


def mix(q, target, amount):
    target = np.where((q*target).sum(-1,keepdims=True)<0.,-target,target)
    return unit(q + amount*(target-q))


class Cast:
    def __init__(self, who):
        self.who = who
        self.folder = RAW / (who+'-rig')
        self.src = self.folder / 'base_basic_pbr.glb'
        r = self.r = Reader(self.src)
        self.w = Writer()
        self.h = HEIGHT[who]
        self.skirt = who in ('mio','haru')
        self.index = r.idx
        self.data = np.load(self.folder/'surface.npz')
        assert self.data['source_hash'].item()==sha256(self.src.read_bytes()).hexdigest()
        assert self.data['bones'].tolist()==r.names and len(r.names)==52 and r.names[0]=='Hips'
        p = self.data['pos'].astype(float)
        self.scale = self.h / np.ptp(p[:,1])
        self.origin = np.array([r.rest[0,0,3],p[:,1].min(),r.rest[0,2,3]])
        self.pos = (p-self.origin)*self.scale
        self.t = r.t*self.scale
        self.t[0] -= self.origin*self.scale
        self.rest = r.frames(self.t[None],r.q[None])[0]
        self.inverse = np.linalg.inv(self.rest)
        self.presets = {}
        self.leg = [i for i,name in enumerate(r.names) if name.endswith(('Leg','Foot','ToeBase'))]
        self.foot = [r.idx[s+'Foot'] for s,_ in SIDES]
        self.ground = {}
        self.speeds = {}
        self.fit_weights()

    def fit_weights(self):
        # A tube skirt spans both knees. Give its middle a broad continuous
        # transition; keep the separate calves below the hem on their own legs.
        r = self.r
        ids = self.data['ids']
        weights = self.data['weights']
        w = np.zeros((len(ids),len(r.names)))
        np.add.at(w,(np.arange(len(ids))[:,None],ids),weights)
        w /= w.sum(1,keepdims=True)
        x, y, z = self.pos.T/self.h
        if self.skirt:
            lower = w[:,self.leg].sum(1)
            panel = (y > .137) & (y < .552) & (lower > .3)
            blend = smooth((y-.142)/.036)*smooth((.552-y)/.10)*panel
            left = smooth((x+.102)/.204)
            if self.who=='haru':
                # The solver assigned the entire embroidered band to the
                # thighs. Redistribute by distance from the real knee pivot,
                # including the underside of the rolled hem. Preserve calves.
                knee = self.rest[r.idx['LeftLeg'],1,3]/self.h
                tube = (y>.134) & (y<.38) & (lower>.65)
                shin = 1.-smooth((y-knee+.055)/.106)
                across = smooth((x+.104)/.208)
                for side, _ in SIDES:
                    thigh, calf = r.idx[side+'UpLeg'], r.idx[side+'Leg']
                    weight = (w[:,thigh]+w[:,calf])[tube]
                    w[tube,thigh] = weight*(1.-shin[tube])
                    w[tube,calf] = weight*shin[tube]
                # Blend across the centre seam, while preserving the two
                # individual calf tracks behind the fabric.
                hem = (lower>.30) & (y<.552)
                blend = smooth((y-.117)/.027)*smooth((.552-y)/.10)*hem
                left = across
            for segment in ['UpLeg','Leg']:
                a,b = [r.idx[s+segment] for s,_ in SIDES]
                pair = w[:,a]+w[:,b]
                w[:,a] += (pair*left-w[:,a])*blend
                w[:,b] = pair-w[:,a]
            # Bound opposite-calf influence changes along the welded
            # embroidered hem. Work on original topology, before UV seams
            # split the shared vertices. Preserve each vertex's total
            # thigh, calf and ankle weights separately.
            hem = (.095,.245) if self.who=='haru' else (.119,.267)
            triangles = self.data['vi'].reshape(-1,3)
            edges = triangles[:,[0,1,1,2,2,0]].reshape(-1,2)
            valid = (y>hem[0]) & (y<hem[1]) & (lower>.83)
            edge = np.unique(np.sort(edges[valid[edges].all(1)],axis=1),axis=0)
            a,b = edge.T
            limit = .008+2.86*np.linalg.norm(self.pos[a]-self.pos[b],axis=1)
            legs = [[r.idx[side+joint] for joint in ['UpLeg','Leg']] for side,_ in SIDES]
            total = w[:,legs[0]]+w[:,legs[1]]
            u = w[:,legs[0]].sum(1)/np.maximum(total.sum(1),1.e-9)
            for _ in range(35):
                delta = u[b]-u[a]
                over = delta-np.clip(delta,-limit,limit)
                links = np.r_[a,b]
                active = np.abs(np.r_[over,over])>1.e-6
                if not active.any(): break
                weight = np.maximum(1,np.bincount(links[active],minlength=len(u)))
                u += .41*np.bincount(links,weights=np.r_[over,-over],minlength=len(u))/weight
            w[np.ix_(valid,legs[0])] = total[valid]*u[valid,None]
            w[np.ix_(valid,legs[1])] = total[valid]*(1.-u[valid,None])
        # Prevent thigh influence on shirts, shoulder seams and the
        # upper apron. Fade it into the pelvis above the hip crease.
        hip = self.rest[r.idx['Hips'],1,3]/self.h
        crease = smooth((y-hip+.013)/.054)
        if self.who=='kazuko':
            crease = smooth((y-hip+.071)/.118)
        transfer = w[:,self.leg]*crease[:,None]
        w[:,self.leg] -= transfer
        w[:,r.idx['Hips']] += transfer.sum(1)
        self.ids = np.argsort(-w,axis=1)[:,:4]
        self.weights = np.take_along_axis(w,self.ids,axis=1)
        self.weights /= self.weights.sum(1,keepdims=True)
        # Pre-blend the bind-space coefficients of the actual soles so each
        # source sample can be grounded before engine terrain adaptation.
        shoe = y<.112
        pts = np.c_[self.pos[shoe], np.ones(shoe.sum())]
        joints = np.unique(self.ids[shoe][self.weights[shoe]>0.])
        coeff = np.zeros((len(joints),4,len(pts)))
        for i,k in enumerate(joints):
            ww = np.sum(self.weights[shoe]*(self.ids[shoe]==k),axis=1)
            coeff[i] = (pts*ww[:,None]).T
        self.sole = (joints, coeff.reshape(-1,len(pts)))
        self.shoe_vertices = np.where(shoe)[0]
        self.contact = []

    def mesh(self):
        r, w = self.r, self.w
        d = self.data
        vi = d['vi']
        uv = d['uv']
        _, index, faces = np.unique(np.c_[vi,uv],axis=0,return_index=True,return_inverse=True)
        v = vi[index]
        dims = {'POSITION':w.array(self.pos[v],'VEC3',limit=True),
                'NORMAL':w.array(unit(d['normal'][v]),'VEC3'),
                'TEXCOORD_0':w.array(uv[index],'VEC2'),
                'JOINTS_0':w.array(self.ids[v],'VEC4',5123),
                'WEIGHTS_0':w.array(self.weights[v],'VEC4')}
        tex = r.doc['materials'][0]['pbrMetallicRoughness']['baseColorTexture']['index']
        im = r.doc['images'][r.doc['textures'][tex]['source']]
        view = r.doc['bufferViews'][im['bufferView']]
        start = view.get('byteOffset',0)
        raw = r.bin[start:start+view['byteLength']]
        w.add('images',dict(bufferView=w.view(raw),name='Dai_'+self.who,mimeType=im['mimeType']))
        w.add('textures',dict(source=0))
        w.add('materials',dict(name='Village_'+self.who,doubleSided=True,
             pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0.,roughnessFactor=.98)))
        w.add('meshes',dict(name='Rodin_'+self.who,primitives=[dict(attributes=dims,
              indices=w.array(faces,'SCALAR',5125),material=0)]))
        w.add('skins',dict(name='Human',skeleton=0,joints=list(range(len(r.names))),
              inverseBindMatrices=w.array(self.inverse.transpose(0,2,1),'MAT4')))
        for i,name in enumerate(r.names):
            children = [j for j,k in enumerate(r.parents) if k==i]
            n = dict(name='mixamorig:'+name,rotation=unit(r.q[i]).tolist(),translation=self.t[i].tolist())
            if children:
                n['children']=children
            w.add('nodes',n)
        body = w.add('nodes',dict(name='Rodin_'+self.who,skin=0,mesh=0))
        root = w.add('nodes',dict(name='Rig',children=[0,body]))
        w.add('scenes',dict(nodes=[root],name='Village_'+self.who))
        self.root = root

    def joints(self, t, q):
        return self.r.frames(t,q)

    def floor(self, t, q):
        ids, coeff = self.sole
        mats = self.joints(t,q)[:,ids] @ self.inverse[ids]
        return (mats[:,:,1,:].reshape(len(t),-1) @ coeff).min(1)

    def sole_landmarks(self):
        # Measure the deforming sole across the actual motion library. Pick
        # the worst represented stance at each iteration. Coordinates survive
        # the engine's vertex re-indexing and UV splits.
        verts = self.shoe_vertices
        samples = np.concatenate(self.contact)
        result = {}
        for side, _ in SIDES:
            joint = [self.index[side+name] for name in ('Foot','ToeBase')]
            group = np.isin(self.ids[verts],joint)*self.weights[verts]
            active = group.sum(axis=1)>.35
            heights = samples[:,active]
            diff = heights-heights.min(1,keepdims=True)
            points = self.pos[verts[active]]
            picks = [int(points[:,1].argmin())]
            gap = diff[:,picks[0]]
            while gap.max()>.0008 and len(picks)<18:
                chosen = int(diff[gap.argmax()].argmin())
                picks.append(chosen)
                gap = np.minimum(gap,diff[:,chosen])
            result[side[0]] = points[picks].round(6).tolist()
            print(self.who,side,len(picks),'sole residual',round(float(gap.max()),5))
        return result

    def add(self, name, times, t, q, source):
        w, r = self.w, self.r
        if self.who == 'sora':
            from arm_clearance import fit
            fit(self, name, times, t, q)
        # Keep the jump's flight. Sitting is already at chair height. Use
        # the actual skinned lower envelope for all contact poses.
        ids, coeff = self.sole
        mats = self.joints(t,q)[:,ids] @ self.inverse[ids]
        heights = mats[:,:,1,:].reshape(len(t),-1) @ coeff
        self.contact.append(heights.astype(np.float32))
        floor = heights.min(1)
        if name=='jump':
            t[:,0,1] += .002-np.minimum(floor,.004)
        elif name=='sit':
            t[:,0,1] += .002-floor
        elif name in ('walk','run'):
            phase = times/times[-1]
            # Two brief flight phases per stride, centred on toe-off.
            air = np.maximum(0.,np.cos(4.*np.pi*(phase-.422)))**3 if name=='run' else 0.
            if name=='run' and self.who=='sora':
                from gait import continuous_root
                continuous_root(t,floor,air)
            else:
                t[:,0,1] += .009+.052*air-floor
        else:
            t[:,0,1] += (.008 if name=='dance' else .002)-floor
        self.ground[name] = [float(v) for v in np.round([self.floor(t,q).min(),self.floor(t,q).max()],5)]
        a = dict(name=name,channels=[],samplers=[],extras=dict(rodin=source))
        tin = w.array(times,'SCALAR',limit=True)
        def track(i, path, data):
            target = dict(node=i,path=path)
            a['channels'].append(dict(sampler=len(a['samplers']),target=target))
            a['samplers'].append(dict(input=tin,output=w.array(data,'VEC4' if path=='rotation' else 'VEC3')))
        track(0,'translation',t[:,0])
        for i in range(len(r.names)):
            samples = unit(q[:,i])
            flips = np.where((samples[:-1]*samples[1:]).sum(-1)<0.,-1.,1.)
            samples[1:] *= np.cumprod(flips)[:,None]
            track(i,'rotation',samples)
        w.add('animations',a)

    def align_chain(self,t,q,bone,end,bearing,amount=1.):
        m = self.joints(t,q)
        i, j = self.index[bone],self.index[end]
        parent = m[:,self.r.parents[i],:3,:3]
        now = m[:,j,:3,3]-m[:,i,:3,3]
        goal = np.stack([np.zeros(len(t))+v for v in bearing],axis=1)
        rot = parent.transpose(0,2,1) @ align(now,goal) @ m[:,i,:3,:3]
        q[:,i] = mix(q[:,i],Rotation.from_matrix(rot).as_quat(),amount)

    def balance(self, t, q, seated):
        r = self.r
        # The neutral stock take leans into one hip. Remove that constant
        # twist before blending from the parallel legs into a greeting.
        for bone in ['Spine','Spine1','Spine2','LeftShoulder','RightShoulder','Head','Neck']:
            i = self.index[bone]
            ref = Rotation.from_quat(q[0,i])
            movement = Rotation.from_quat(q[:,i])*ref.inv()
            neutral = (movement*Rotation.from_quat(r.q[i])).as_quat()
            q[:,i] = mix(q[:,i],neutral,.86 if not seated else .53)
        for side,s in SIDES:
            if seated:
                # The original take crosses a shin over the other knee.
                # Keep its torso and lap gestures. Fit both feet to a
                # parallel seated stance, with the knee aligned over the toe.
                self.align_chain(t,q,side+'UpLeg',side+'Leg',(s*.065,-.16,1.))
                self.align_chain(t,q,side+'Leg',side+'Foot',(0.,-1.,.04))
                j = self.index[side+'Foot']
                parent = self.joints(t,q)[:,r.parents[j],:3,:3]
                q[:,j] = Rotation.from_matrix(parent.transpose(0,2,1) @ self.rest[j,:3,:3]).as_quat()
                q[:,self.index[side+'ToeBase']] = r.q[self.index[side+'ToeBase']]
                self.align_chain(t,q,side+'Arm',side+'ForeArm',(s*.12,-.96,.16),.68)
                self.align_chain(t,q,side+'ForeArm',side+'Hand',(-s*.35,-.15,1.),.8)
            else:
                spread = .32 if self.who in ('haru','kazuko','aoi') else .23
                self.align_chain(t,q,side+'Arm',side+'ForeArm',(s*spread,-.96,-.08),.81)
                self.align_chain(t,q,side+'ForeArm',side+'Hand',(s*.045,-1.,.24),.83)

    def native(self, animation):
        number = int(animation.split('_')[-1])
        name = PRESETS[number]
        self.presets[name] = animation
        r = self.r
        times,t,q = r.clip(animation)
        t[:,0] -= self.origin
        t *= self.scale
        if name in ('throw','collect'):
            # These actions take a travelling step in the source. Keep the
            # hand trajectory local to a stationary gameplay interaction.
            t[:,0,[0,2]] -= np.linspace(0.,1.,len(times))[:,None]*(t[-1,0,[0,2]]-t[0,0,[0,2]])
        if name in ('walk','run'):
            if name=='run':
                # Preset 200 contains four strides. Keep one full stride,
                # from heel-down to heel-down, so phase survives a gait change.
                t,q = t[18:38].copy(),q[18:38].copy()
                times = times[18:38]-times[18]
                t[:,0,2] -= t[:,0,2].mean()
            else:
                # Align the left foot plant to the start of each cycle.
                for v in (t,q):
                    v[:-1] = np.roll(v[:-1],-8,axis=0)
            leg = self.leg
            if self.skirt:
                factor = .77 if name=='walk' else .61
                q[:,leg] = mix(r.q[leg],q[:,leg],factor)
            t[-1],q[-1] = t[0],q[0]
            from gait import refine
            times,t,q = refine(self,name,times,t,q)
            foot = self.joints(t,q)[:,self.foot,:,:]
            dz = np.diff(foot[:,:,2,3],axis=0) / np.diff(times)[:,None]
            velocity = float(-np.median(np.minimum(dz.min(1),-.3)))
            self.speeds[name+'_speed'] = round(velocity,4)
        elif name=='idle':
            # Bake a balanced, relaxed stance under the preset's upper body.
            q[:,self.leg] = r.q[self.leg]
            q[:,0] = r.q[0]
            t[:,0] = self.t[0]
            self.balance(t,q,False)
            from gait import leg_planes
            leg_planes(self,t,q,True)
            self.idle = t.copy(),q.copy()
        elif name=='sit':
            q[:,0] = r.q[0]
            t[:,0,[0,2]] = self.t[0,[0,2]]
            self.balance(t,q,True)
        elif name=='dance':
            if self.skirt:
                q[:,self.leg] = mix(r.q[self.leg],q[:,self.leg],.72)
            from gait import dense
            times,t,q = dense(times,t,q)
        self.add(name,times,t,q,animation)

    def run(self):
        self.mesh()
        for anim in self.r.anim:
            self.native(anim)
        from gestures import bake
        for name, seconds in GESTURES.items():
            bake(self, name, seconds)
        args = json.loads((self.folder/'job.json').read_text())
        extra = dict(character_id=self.who,sole_landmarks=self.sole_landmarks(), rodin_presets=self.presets, rig_task=args['generation_id'],
                     source_pose_foundation={'standing':True, 'idle':True,'walk':True},
                     source_running_style=dict(version=1,pose_revision=5 if self.who=='sora' else 4,
                         profile='forward_jog' if self.who=='sora' else 'lower_compact_crossbody',
                         arms_authored=True,wrists_authored=True,grip_authored=True,runtime_arm_style_required=False),
                     source_flat_floor_contact=dict(version=1,verified_flat_clips=[name for name in ('walk','run')
                         if self.ground[name][0]>=.006],clearance_m=.009),
                     locomotion_rebuild=dict(rebuilt_clips=['walk','run']), **self.speeds)
        self.w.doc['nodes'][self.root]['extras']=extra
        self.w.save(MODELS/('RV_'+self.who+'.glb'))
        print(self.who,self.speeds,self.ground)
        (self.folder/'ground.json').write_text(json.dumps(self.ground,indent=2))


if __name__ == '__main__':
    for arg in sys.argv[1:]:
        Cast(arg).run()
