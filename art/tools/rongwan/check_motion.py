"""Independently skin the shipping GLBs at source keys, without the runtime IK.

Python with numpy and scipy. Writes a compact optional JSON report. All measurements
are in metres and do not depend on local Rodin downloads or Blender state.
"""
import argparse
import json
from pathlib import Path
import numpy as np
from motion import Reader, MODELS

CAST = 'sora mio ren haru kazuko tanaka aoi'.split()
FESTIVAL = ['scoop','sprinkle','splash','circle','beat']
SIDES = ['Left','Right']


def skin_points(mesh, ids, weights, deformations):
    out = np.zeros_like(mesh)
    for k in range(4):
        xf = deformations[ids[:,k]]
        placed = (xf[:,:3,:3] @ mesh[:,:,None])[:,:,0]+xf[:,:3,3]
        out += placed*weights[:,k:k+1]
    return out


def character(key):
    reader = Reader(MODELS/('RV_'+key+'.glb'))
    skin = reader.doc['skins'][0]
    bind = reader.read(skin['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
    error = np.max(np.abs(reader.rest@bind-np.eye(4)))
    assert error<1e-5
    primitive = reader.doc['meshes'][0]['primitives'][0]
    attrs = {k:reader.read(v) for k,v in primitive['attributes'].items()}
    hi = attrs['POSITION'][:,1].max()
    ids = attrs['JOINTS_0']
    weights = attrs['WEIGHTS_0']
    mesh = attrs['POSITION'].astype(float)
    assert len(bind)==52 and ids.max()<52 and weights.min()>=0
    assert np.isfinite(mesh).all() and np.allclose(weights.sum(1),1.,atol=1e-5)
    triangles = reader.read(primitive['indices']).reshape(-1,3)
    assert triangles.max()<len(mesh)
    edges = triangles[:,[0,1,1,2,2,0]].reshape(-1,2)
    edges = np.unique(np.sort(edges,axis=1),axis=0)
    def lengths(position):
        return np.linalg.norm(position[edges[:,0]]-position[edges[:,1]],axis=1)
    reference = lengths(mesh)
    landmarks = next(node['extras']['sole_landmarks'] for node in reader.doc['nodes']
                     if 'sole_landmarks' in node.get('extras', {}))
    shoes = []
    samples = []
    for side in SIDES:
        foot = [reader.idx[side+part] for part in ['Foot','ToeBase']]
        on_foot = np.sum(weights*np.isin(ids,foot),axis=1)
        select = np.where((on_foot>.35)&(mesh[:,1]<.14*hi))[0]
        assert len(select)>100
        reference_points = np.array(landmarks[side[0]])
        assert 1 <= len(reference_points) <= 18
        distance = np.linalg.norm(mesh[select,None,:]-reference_points[None,:,:],axis=2)
        assert distance.min(0).max()<.000002
        samples.append(distance.argmin(0))
        shoes.append(select)
    summary = {'bind_error':float(error),'vertices':len(mesh),'edges':len(edges),
               'shoe_vertices':[len(foot) for foot in shoes],'clips':{}}
    assert len(reader.anim)==22
    for name in reader.anim:
        for sampler in reader.anim[name]['samplers']:
            times=reader.read(sampler['input']).ravel()
            assert times[0]>=0 and np.all(np.diff(times)>0)
            assert np.isfinite(reader.read(sampler['output'])).all()
        times,t,q = reader.clip(name)
        assert np.isfinite(q).all() and np.max(abs(np.linalg.norm(q,axis=2)-1))<1e-4
        matrices = reader.frames(t,q)
        m = matrices@bind
        record = {'frames':len(times),'seconds':round(float(times[-1]),4)}
        summary['clips'][name]=record
        gaps = []
        max_error = 0.
        for select,probes in zip(shoes,samples):
            coef = np.zeros((52,4,len(select)))
            homogeneous = np.c_[mesh[select],np.ones(len(select))]
            for k in range(4):
                coef[ids[select,k],:,np.arange(len(select))] += homogeneous*weights[select,k:k+1]
            live = np.flatnonzero(np.any(coef,axis=(1,2)))
            heights = m[:,live,1,:].reshape(len(t),-1) @ coef[live].reshape(-1,len(select))
            gaps.append(heights.min(1))
            max_error = max(max_error,float((heights[:,probes].min(1)-gaps[-1]).max()))
        record['probe_error_m'] = round(max_error,6)
        assert max_error < .002,(key,name,max_error)
        bottom = np.min(gaps,axis=0)
        record['min_sole'] = round(float(bottom.min()),5)
        record['max_planted_sole'] = round(float(bottom.max()),5)
        record['lift_each'] = np.max(gaps,axis=1).round(5).tolist()
        if key=='mio' and name=='walk':
            # Test every key, including both transfers between support feet.
            support = np.where(times<times[-1]*.5,gaps[0],gaps[1])
            record['stance_range_m'] = [round(float(v),6) for v in (support.min(),support.max())]
            assert support.min()>=.003 and support.max()<=.026,record
        if key=='aoi' and name in ('idle','talk'):
            width = matrices[:,reader.idx['LeftFoot'],0,3]-matrices[:,reader.idx['RightFoot'],0,3]
            record['stance_width_m'] = [round(float(v),6) for v in (width.min(),width.max())]
            assert width.min()>=.13 and width.max()<=.18,record
        if key=='sora' and name=='run':
            # A pitch singularity used to kick the head down twice each
            # stride. Test the root-relative motion including the loop seam.
            head = matrices[:,reader.idx['Head'],:3,3]-matrices[:,reader.idx['Hips'],:3,3]
            step = np.max(np.linalg.norm(np.roll(head,1,axis=0)-head,axis=1))
            chest = matrices[:,reader.idx['Spine2'],0,3]
            widths = [np.ptp(matrices[:,reader.idx[s+'Hand'],0,3]-chest) for s in SIDES]
            record['head_step_m'] = round(float(step),6)
            record['wrist_span_m'] = [round(float(v),6) for v in widths]
            assert step<.009 and max(widths)<.19,(key,name,record)
        if key=='sora':
            # Test the whole palm, including the outside edge of the little finger.
            bends = []
            for side in SIDES:
                wrist = matrices[:,reader.idx[side+'Hand'],:3,3]
                forearm = wrist-matrices[:,reader.idx[side+'ForeArm'],:3,3]
                row = [reader.idx[side+'Hand'+finger+'1'] for finger in ('Index','Middle','Ring','Pinky')]
                palm = matrices[:,row][:,:,:3,3].mean(axis=1)-wrist
                dot = np.sum(forearm*palm,axis=1)
                bends.append(np.rad2deg(np.arctan2(np.linalg.norm(np.cross(forearm,palm),axis=1),dot)))
            record['palm_bend_deg'] = round(float(np.max(bends)),3)
            assert np.max(bends)<49.,(key,name,record)
            if name in ('idle','scoop','sprinkle','walk'):
                assert np.max(bends)<11.,(key,name,record)
        if key=='sora' and name in ('idle','scoop','sprinkle'):
            # At either end of the clip the hands hang beside the thighs.
            # Include the curled pinky, which can clip while the wrist clears.
            dominant = ids[np.arange(len(ids)),weights.argmax(1)]
            gaps = []
            for side,sign in [('Left',1.),('Right',-1.)]:
                hand = np.isin(dominant,[i for i,b in enumerate(reader.names) if b.startswith(side+'Hand')])
                thigh = (dominant==reader.idx[side+'UpLeg']) & (mesh[:,1]<.475*hi)
                for frame in (0,1,2,-3,-2,-1):
                    fingers = skin_points(mesh[hand],ids[hand],weights[hand],m[frame])
                    leg = skin_points(mesh[thigh],ids[thigh],weights[thigh],m[frame])
                    gaps.append((sign*fingers[:,0]).min()-(sign*leg[:,0]).max())
            record['resting_hand_gap_m'] = round(float(min(gaps)),5)
            assert min(gaps)>.004,(key,name,record)
        if name in FESTIVAL:
            assert bottom.min()>=-.003 and bottom.max()<.018,(key,name,record)
            if name=='circle':
                assert min(record['lift_each'])>=.046
                assert np.max(np.abs(matrices[0]-matrices[-1]))<.001
        # Stress the entire welded silhouette at nine phases. One isolated
        # long triangle can hide in an average over nearly 90k faces.
        worst = 0.
        worst_span = 0.
        for frame in np.linspace(0,len(t)-1,9).round().astype(int):
            surface = skin_points(mesh,ids,weights,m[frame])
            dist = lengths(surface)
            torn = (dist>reference*3+.01*hi)&(dist>hi*.04)
            worst = max(worst,float((dist[torn]-reference[torn]).sum()))
            worst_span = max(worst_span,float(dist.max()))
        record['stretched_edges_m']=round(worst,6)
        record['longest_edge_m']=round(worst_span,6)
        assert worst<.50,(key,name,record)
    return summary


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--out',type=Path)
    args=parser.parse_args()
    summary={name:character(name) for name in CAST}
    if args.out: args.out.write_text(json.dumps(summary,indent=2)+'\n')
    print('Validated',sum(len(d['clips']) for d in summary.values()),'clips and',
          sum(sum(c['frames'] for c in d['clips'].values()) for d in summary.values()),'source poses')
