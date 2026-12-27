"""Read the Rodin skeleton in its native space. All motion is Y-up, +Z forward."""
from pathlib import Path
import struct
import json
import sys

import numpy as np
from scipy.spatial.transform import Rotation

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'characters'))
from glb_io import load

ROOT = Path(__file__).resolve().parents[3]
MODELS = ROOT / 'game/assets/models'
RAW = ROOT / 'art/models/raw/rongwan_village'
DIM = dict(VEC2=2, VEC3=3, VEC4=4, SCALAR=1, MAT4=16)
TYPE = {5126:'<f4', 5125:'<u4', 5123:'<u2', 5121:'u1'}
HEIGHT = dict(mio=1.58, sora=1.62, ren=1.76, haru=1.52, kazuko=1.56, tanaka=1.60, aoi=1.30)


class Reader:
    def __init__(self, path):
        self.doc, self.bin = load(path)
        self.nodes = self.doc['nodes']
        self.joints = self.doc['skins'][0]['joints']
        self.names = [self.nodes[i]['name'].split(':')[-1] for i in self.joints]
        self.idx = {s: i for i, s in enumerate(self.names)}
        parent = {child: k for k, n in enumerate(self.nodes) for child in n.get('children', [])}
        self.parents = [self.joints.index(parent[i]) if parent.get(i) in self.joints else -1 for i in self.joints]
        self.order = []
        def register(i):
            if i in self.order:
                return
            if self.parents[i] != -1:
                register(self.parents[i])
            self.order.append(i)
        for i in range(len(self.names)):
            register(i)
        self.anim = {a['name']:a for a in self.doc.get('animations', [])}
        self.t = np.array([self.nodes[i].get('translation',[0,0,0]) for i in self.joints], float)
        self.q = np.array([self.nodes[i].get('rotation',[0,0,0,1]) for i in self.joints], float)
        self.rest = self.frames(self.t[None], self.q[None])[0]

    def read(self, i):
        a = self.doc['accessors'][i]
        b = self.doc['bufferViews'][a['bufferView']]
        dt = np.dtype(TYPE[a['componentType']])
        width = DIM[a['type']]
        return np.ndarray((a['count'],width), dt, self.bin,
                          b.get('byteOffset',0)+a.get('byteOffset',0),
                          (b.get('byteStride',width*dt.itemsize),dt.itemsize))

    def frames(self, t, q):
        m = np.zeros(t.shape[:2]+(4,4))
        m[:,:,:3,:3] = Rotation.from_quat(q.reshape(-1,4)).as_matrix().reshape(*q.shape[:2],3,3)
        m[:,:,:3,3] = t
        m[:,:,3,3] = 1.
        for i in self.order:
            parent = self.parents[i]
            if parent != -1:
                m[:,i] = m[:,parent] @ m[:,i]
        return m

    def clip(self, name):
        a = self.anim[name]
        times = self.read(a['samplers'][0]['input']).flatten()
        t = np.tile(self.t,(len(times),1,1))
        q = np.tile(self.q,(len(times),1,1))
        for ch in a['channels']:
            i = self.joints.index(ch['target']['node'])
            s = a['samplers'][ch['sampler']]
            v = self.read(s['output'])
            assert len(v)==len(times)
            if ch['target']['path']=='rotation':
                q[:,i] = v
            elif ch['target']['path']=='translation':
                t[:,i] = v
        return times, t, q


class Writer:
    def __init__(self):
        self.buf = bytearray()
        self.doc = dict(asset=dict(version='2.0', generator='Rongwan / Rodin'), scene=0,
                        accessors=[], bufferViews=[], meshes=[], animations=[], nodes=[])

    def view(self, data):
        start = len(self.buf)
        self.buf.extend(data)
        self.buf.extend(b'\0'*(-len(self.buf)%4))
        return self.add('bufferViews', dict(buffer=0, byteOffset=start, byteLength=len(data)))

    def add(self, key, entry):
        seq = self.doc.setdefault(key, [])
        seq.append(entry)
        return len(seq)-1

    def array(self, data, kind, component=5126, limit=False):
        data = np.asarray(data,dtype=TYPE[component]).reshape(-1, DIM[kind])
        assert np.isfinite(data).all()
        spec = dict(bufferView=self.view(data.tobytes()), componentType=component,
                    type=kind, count=len(data))
        if limit:
            spec.update(min=data.min(0).tolist(),max=data.max(0).tolist())
        return self.add('accessors', spec)

    def save(self, path):
        self.doc['buffers']=[dict(byteLength=len(self.buf))]
        raw = json.dumps(self.doc,separators=(',',':'),allow_nan=False).encode()
        raw += b' ' * (-len(raw)%4)
        header = struct.pack('<4sIIII',b'glTF',2,28+len(raw)+len(self.buf),len(raw),0x4e4f534a)
        path.write_bytes(header+raw+struct.pack('<II',len(self.buf),0x004e4942)+self.buf)


def diagnose(key):
    r = Reader(RAW/(key+'-rig')/'base_basic_pbr.glb')
    for name in ['Hips','LeftUpLeg','LeftLeg','LeftFoot','LeftToeBase','LeftArm','LeftHand','Head']:
        print(name, r.rest[r.idx[name],:3,3].round(3))
    for name in r.anim:
        ts, t, q = r.clip(name)
        m = r.frames(t,q)
        root = m[:,r.idx['Hips'],:3,3]
        foot = m[:,r.idx['LeftFoot'],:3,3]
        hand = m[:,r.idx['RightHand'],:3,3]
        print(name,round(float(ts[-1]),2),'root',root[[0,-1]].flatten().round(2),
              'foot',foot.min(0).round(2),foot.max(0).round(2),'hand',hand.min(0).round(2),
              hand.max(0).round(2),'diff',float(np.abs(t[:,1:]-r.t[None,1:]).max()).__round__(5))


if __name__ == '__main__':
    diagnose(sys.argv[1])
