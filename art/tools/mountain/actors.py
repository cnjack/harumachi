"""Retain the original Rodin skin on each animal. Ground every sample in metres."""
from pathlib import Path
import sys, json
from hashlib import sha256
import numpy as np

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'rongwan'))
from motion import Reader, Writer, MODELS
import cast
from cast import Cast, mix

RAW = Path(__file__).resolve().parents[2]/'models/raw/rongwan_mountain'
HEIGHTS = dict(elephant=2.78,macaque=.68,muntjac=.94,ayan=1.61)
PRESETS = dict(elephant={3:'idle',27:'amble',13:'walk',14:'look',23:'listen'},
               macaque={1:'idle',7:'walk',17:'forage',23:'trot',32:'rest'},
               muntjac={3:'idle',13:'walk',5:'gallop',14:'look',7:'listen',10:'trot'})


class Wildlife(Cast):
    def __init__(self,key):
        self.who=key
        self.folder=RAW/(key+'-rig')
        self.src=self.folder/'base_basic_pbr.glb'
        r=self.r=Reader(self.src)
        self.w=Writer()
        self.h=HEIGHTS[key]
        self.index=r.idx
        self.data=np.load(self.folder/'surface.npz')
        assert self.data['source_hash'].item()==sha256(self.src.read_bytes()).hexdigest()
        assert self.data['bones'].tolist()==r.names and len(r.names)==33 and r.names[0]=='Hips'
        p=self.data['pos'].astype(float)
        self.scale=self.h/np.ptp(p[:,1])
        self.origin=(p.max(0)+p.min(0))/2
        self.origin[1]=p[:,1].min()
        self.pos=(p-self.origin)*self.scale
        self.t=r.t*self.scale
        self.t[0]-=self.origin*self.scale
        self.rest=r.frames(self.t[None],r.q[None])[0]
        self.inverse=np.linalg.inv(self.rest)
        self.ground={}
        self.contact=[]
        self.ids=self.data['ids'][:,:4]
        w=self.data['weights'][:,:4]
        self.weights=w/w.sum(1,keepdims=True)
        # Hind, front, tail and trunk can all touch the floor. Include the entire animal.
        pts=np.c_[self.pos,np.ones(len(p))]
        coeff=np.zeros((len(r.names),4,len(p)),np.float32)
        for j in range(len(r.names)):
            coeff[j]=(pts*((self.ids==j)*self.weights).sum(1)[:,None]).T
        self.sole=np.arange(len(r.names)),coeff.reshape(-1,len(p))

    def run(self):
        self.mesh()
        r=self.r
        self.w.doc['skins'][0]['name']='Quadruped'
        self.w.doc['images'][0]['name']='Forest_'+self.who
        for bone in self.w.doc['nodes'][:len(r.names)]:bone['name']=bone['name'].split(':')[-1]
        presets={}
        for source in r.anim:
            name=PRESETS[self.who][int(source.split('_')[-1])]
            times,t,q=r.clip(source)
            presets[name]=source
            # The original animal proportions and the authored bone lengths stay fixed.
            # Keep the step rhythm, damp movement of the shoulders and the elephant skull.
            travel=name in ('walk','trot','gallop','amble')
            amount=.68 if self.who=='elephant' else .86
            if name=='rest':amount=.80
            q=mix(r.q,q,amount)
            t=(t-r.t)*self.scale+self.t
            t[:,1:]=self.t[1:]
            t[:,0,[0,2]]-=np.mean(t[:,0,[0,2]],axis=0)-self.t[0,[0,2]]
            if not travel and name!='rest':
                for i,j in enumerate(r.names):
                    if j not in ('Head','Neck','Neck1','Jaw') and not j.startswith('Tail'):
                        q[:,i]=r.q[i]
                t[:,0]=self.t[0]
            else:
                t[:,0,0]*=.75
            # Crossfade the seam on the quaternion hemisphere, never across zero.
            length=min(6,len(t)//5)
            for i in range(length):
                a=(i+1)/length
                q[-length+i]=mix(q[-length+i],q[0],a*a)
                t[-length+i]=t[-length+i]*(1-a*a)+t[0]*a*a
            self.add(name,times,t,q,source)
            self.contact.clear()
        self.w.doc['nodes'][self.root]['extras']=dict(rig_task=json.loads((self.folder/'job.json').read_text())['generation_id'],rodin_presets=presets)
        self.w.save(MODELS/('MT_'+self.who+'.glb'))
        (self.folder/'ground.json').write_text(json.dumps(self.ground,indent=2))
        print(self.who, self.ground)


def leader():
    cast.HEIGHT['ayan']=HEIGHTS['ayan']
    cast.RAW=RAW
    cast.MODELS=RAW/'ayan-rig'
    actor=Cast('ayan')
    actor.run()
    actor.w.doc['images'][0]['name']='Mountain_ayan'
    actor.w.save(MODELS/'MT_ayan.glb')


if __name__=='__main__':
    for who in sys.argv[1:]:
        if who=='ayan':leader()
        else:Wildlife(who).run()
