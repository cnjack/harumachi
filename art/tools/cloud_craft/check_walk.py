"""Measure the shipping skinned shoes and the actual inward side of each fist."""
from pathlib import Path
import sys
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'rongwan'))
from motion import Reader, MODELS
from cast import SIDES, unit
from check_motion import skin_points


def check(path):
    r = Reader(path)
    bind = r.read(r.doc['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    attrs = r.doc['meshes'][0]['primitives'][0]['attributes']
    v,j,w = [r.read(attrs[k]) for k in ('POSITION','JOINTS_0','WEIGHTS_0')]
    fail = []
    for clip in ['walk','run']:
        times,t,q = r.clip(clip)
        m = r.frames(t,q)
        for side,s in SIDES:
            def p(bone):
                return m[:,r.idx[side+bone],:3,3]
            ids = [r.idx[side+joint] for joint in ['Foot','ToeBase']]
            sel = ((w*np.isin(j,ids)).sum(1)>.75)&(v[:,1]<.119)
            assert sel.sum()>90
            shoes = np.stack([skin_points(v[sel].astype(float),j[sel],w[sel],xf)
                              for xf in m@bind])
            # Heading is defined while the sole bears weight. At toe-off
            # the vertical shoe's overhead silhouette is nearly circular.
            extent = np.ptp(shoes,axis=1)
            ground = (shoes[:,:,1].min(axis=1)<.027)&(extent[:,2]>extent[:,1])
            soles = shoes[ground][:,:,[0,2]]
            center = soles-soles.mean(1,keepdims=True)
            horizontal = np.linalg.eigh(center.transpose(0,2,1)@center)[1][:,:,-1]
            yaw = np.degrees(np.arctan(horizontal[:,0]/horizontal[:,1]))*s
            palm = unit((p('HandMiddle1')+p('HandRing1'))*.5-p('Hand'))
            plane = p('HandIndex1')-p('HandPinky1')
            n = s*unit(np.cross(palm,plane))
            inside = -s*n[:,0]
            curl = unit(p('HandMiddle3')-p('HandMiddle1'))
            print(clip,side,'support samples',ground.sum(),'toe out',np.percentile(yaw,[0,50,100]).round(2),
                  'palm',np.percentile(inside,[0,50,100]).round(3),'curl',round((n*curl).sum(1).mean(),2))
            if not (len(yaw)>6 and abs(np.median(yaw)-3)<3 and np.abs(yaw).max()<10):
                fail.append((clip,side,'shoe'))
            if clip=='walk' and (inside.min()<.92 or (n*curl).sum(1).min()<.70):
                fail.append((clip,side,'hand'))
            if clip=='run':
                fore = unit(p('Hand')-p('ForeArm'))
                chest = m[:,r.idx['Spine2'],:3,3]-p('Hand')
                inward = unit(chest-fore*(fore*chest).sum(1,keepdims=True))
                knuckles = [p('Hand'+f+'1') for f in ('Index','Middle','Ring','Pinky')]
                hand = unit(np.mean(knuckles,axis=0)-p('Hand'))
                projection = (hand*fore).sum(1)
                signed = np.degrees(np.arctan2((hand*inward).sum(1),projection))
                angle = np.degrees(np.arccos(projection.clip(-1,1)))
                print(clip,side,'wrist inward min',round(signed.min(),2),'total max',round(angle.max(),2))
                if not (signed.min()>=2. and angle.max()<=10.):
                    fail.append((clip,side,'wrist'))
    assert not fail,fail


if __name__=='__main__':
    check(Path(sys.argv[1]) if len(sys.argv)>1 else MODELS/'RV_sora.glb')
