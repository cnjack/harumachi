"""Dye seven GLB wardrobes in the bind pose. Input is a directory of LFS originals
from 8e28788: game/assets/models/CH_*.glb. Keep skins and clips. Ease the skirt at the measured left knee contact.
The second UV set measures the textile in metres before skinning and morphs.
"""
import hashlib
import io
import json
import struct
import sys
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[3]
sys.path[:0] = [str(ROOT/'art/tools'),str(ROOT/'art/tools/characters')]
from glb_io import load
from model_audit import accessor

DEST = ROOT / 'game/assets/models'
CAST = 'sora mio ren haru kazuko tanaka aoi'.split()


def write(g, data, path):
    g['buffers'][0]['byteLength']=len(data)
    desc = json.dumps(g, ensure_ascii=False, separators=(',',':')).encode()
    desc += b' '*(-len(desc)%4)
    data += b'\0'*(-len(data)%4)
    path.write_bytes(struct.pack('<4sIIII', b'glTF', 2, 28+len(data)+len(desc), len(desc), 0x4E4F534A)
                     +desc+struct.pack('<II',len(data),0x004E4942)+data)


def stream(g, data, arr, pos=False, norm=False):
    typ = {1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4'}[arr.shape[1]]
    out = {'bufferView':len(g['bufferViews']), 'componentType':{'f':5126,'B':5121,'H':5123,'I':5125}[arr.dtype.char],
           'type':typ, 'count':len(arr)}
    if pos:
        out.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
    if norm:
        out['normalized']=True
    data += bytes(-len(data)%4)
    g['bufferViews'].append({'buffer':0,'byteLength':arr.nbytes,'byteOffset':len(data),
                             'target':34963 if typ=='SCALAR' else 34962})
    data.extend(arr.tobytes())
    g['accessors'].append(out)
    return len(g['accessors'])-1


def frangipani(g, data):
    # A real five-petal clip. Mount beside the temple, on the same head bind
    # as the fringe. Its forward offset keeps the centre clear of the bangs.
    head=next(j for j,i in enumerate(g['skins'][0]['joints']) if g['nodes'][i]['name'].endswith('Head'))
    n=np.array([.60,.18,.78]);n/=np.linalg.norm(n)
    r=np.cross([0.,1.,0.],n);r/=np.linalg.norm(r)
    up=np.cross(n,r)
    anchor=np.array([.132,1.463,.074])
    verts=[];faces=[];colors=[]
    for j in range(5):
        theta=j*np.pi*.4+.35
        d=np.cos(theta)*r+np.sin(theta)*up
        side=np.cross(n,d)
        for i,width in enumerate([.0028,.007,.0115,.0136,.012,.008,.0007]):
            t=i/6
            for k in range(7):
                s=k/3-1
                centre=anchor+.041*t*d+.006*np.sin(np.pi*t)*side
                verts.append(centre+side*s*width+n*(.003+.010*t-.004*s*s+.003*t*s))
                colors.append([1.,.55+.43*min(1,t*2),.035+.84*min(1,t*1.6)**2,1.])
                if i and k:
                    q=len(verts)-1
                    faces.extend([(q-8,q-1,q),(q-8,q,q-7)])
    import trimesh
    core=trimesh.creation.icosphere(subdivisions=2,radius=.008)
    faces.extend((core.faces+len(verts)).tolist())
    verts.extend(core.vertices+anchor+.006*n)
    colors.extend([[1.,.43,.025,1.]]*len(core.vertices))
    m=trimesh.Trimesh(verts,faces,process=False)
    attr={'POSITION':stream(g,data,np.float32(verts),True),
          'NORMAL':stream(g,data,np.float32(m.vertex_normals)),
          'TEXCOORD_0':stream(g,data,np.float32([[np.dot(p-anchor,r)*11+.5,np.dot(p-anchor,up)*11+.5] for p in verts])),
          'COLOR_0':stream(g,data,np.float32(colors)),
          'JOINTS_0':stream(g,data,np.tile(np.uint16([head,0,0,0]),(len(verts),1))),
          'WEIGHTS_0':stream(g,data,np.tile(np.float32([1,0,0,0]),(len(verts),1)))}
    prim={'attributes':attr,'indices':stream(g,data,np.uint16(faces).reshape(-1,1)),'material':len(g['materials'])}
    g['materials'].append({'name':'PorcelainPetals','doubleSided':True,
        'pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.8}})
    g['meshes'].append({'name':'Frangipani','primitives':[prim]})
    body=next(i for i,v in enumerate(g['nodes']) if v['name']=='CharacterBody')
    parent=next(v for v in g['nodes'] if body in v.get('children',[]))
    parent['children'].append(len(g['nodes']))
    g['nodes'].append({'name':'Frangipani','mesh':len(g['meshes'])-1,'skin':0})


def dye(who,v,c):
    colors=np.ones((len(v),4),np.float32)
    x,y,z=v.T
    r,g,b=c.astype(np.int16).T
    def paint(mask,dye):
        colors[mask,:3]=np.power(np.array(dye)/255.,2.2)
    if who=='sora':
        shirt=(g>r+7)&(g>b+1)&(y>.71)&(y<1.42)
        paint(shirt,(62,86,142))
        paint((y>1.32)&(r<163)&(g<111)&(b<95),(132,154,192))
        paint((y<.815)&(y>.122)&(b<196)&(g>86)&(r>g)&(r-g<41)&(abs(x)<.226),(186,188,183))
    if who=='mio':
        paint((b>r+10)&(g>r)&(y>.79)&(y<1.3),(92,202,168))
        paint((b>r+7)&(y>.39)&(y<.88),(161,244,197))
        paint((y>1.26)&(r<135)&(g<92)&(b<86),(186,191,219))
    if who=='ren':
        paint((r>b+35)&(g>b+23)&(y>1.59),(50,151,191))
        paint((y>.36)&(y<1.47)&(r>137)&(abs(g-r)<17)&(abs(g-b)<28),(242,212,166))
        paint((y>1.01)&(y<1.49)&(r<175)&(r>g+27),(209,175,178))
    if who=='haru':
        paint((y>.69)&(y<1.27)&(r<156)&(g>b)&(r<g+14),(111,244,254))
        paint((y>.64)&(y<1.25)&(b>g+8)&(b>r+5),(254,159,146))
    if who=='kazuko':
        paint((y>.455)&(y<1.24)&(g>b+45)&(r>b+69)&(abs(x)<.235),(216,96,116))
        paint((y>.94)&(y<1.32)&(r>g+37)&(b>g-15),(168,110,144))
    if who=='tanaka':
        paint((y>.6)&(y<1.369)&(b>r+20)&(g>r),(196,250,148))
        paint((y>.97)&(y<1.337)&(r>160)&(abs(r-g)<23)&(b>154),(251,227,184))
    if who=='aoi':
        paint((y>.67)&(y<1.025)&(r>136)&(abs(r-g)<18)&(abs(g-b)<21),(255,202,78))
        paint((y>.389)&(y<1.009)&(b>r+25)&(g>r),(145,234,150))
    return colors


def ease_hem(v,normal):
    # At 1/8 of the dance, a triangle edge met the forward knee 6.27mm
    # inside the hem. Give the front fold 4.3mm ease in the rest mesh.
    # Compact support in 3D preserves the leg, rear panel and UV twins.
    radius=np.array([.041,.052,.039])
    rel=(v-np.array([-.103,.475,.106]))/radius
    q=np.maximum(0.,1.-np.sum(rel**2,axis=1))
    delta=.0043*q**3
    assert 10 < np.count_nonzero(delta) < 1500
    dv=-.0258*q[:,None]**2*rel/radius
    out_normal=normal-dv*normal[:,2:]/(1+dv[:,2:])
    out_normal/=np.maximum(1e-9,np.linalg.norm(out_normal,axis=1,keepdims=True))
    out_normal[q==0]=normal[q==0]
    v[:,2]+=delta
    return v,np.float32(out_normal)


def tailor(who, base):
    key='CH_'+who
    path=base/(key+'.glb')
    g,b=load(path)
    data=bytearray(b)
    atlas={}
    for mesh in g['meshes']:
        if mesh['name'].startswith('HiddenArm'): continue
        for p in mesh['primitives']:
            a=p['attributes']
            assert 'COLOR_0' not in a and 'TEXCOORD_1' not in a
            mat=g['materials'][p['material']]['pbrMetallicRoughness']
            if 'baseColorTexture' not in mat: continue
            idx=g['textures'][mat['baseColorTexture']['index']]['source']
            if idx not in atlas:
                view=g['bufferViews'][g['images'][idx]['bufferView']]
                ofs=view.get('byteOffset',0)
                atlas[idx]=np.asarray(Image.open(io.BytesIO(b[ofs:ofs+view['byteLength']])).convert('RGB'))
            img=atlas[idx]
            v=accessor(g,b,a['POSITION'])
            uv=accessor(g,b,a['TEXCOORD_0'])
            u,t=(uv%1*img.shape[:2][::-1]).astype(int).T
            if who=='mio' and mesh is g['meshes'][0]:
                v,normals=ease_hem(v,accessor(g,b,a['NORMAL']))
                a['POSITION']=stream(g,data,v,pos=True)
                a['NORMAL']=stream(g,data,normals)
            colors=dye(who,v,img[t,u])
            a['COLOR_0']=stream(g,data,np.uint8(colors*255+.5),norm=True)
            a['TEXCOORD_1']=stream(g,data,np.float32(v[:,:2]))
    if who=='mio': frangipani(g,data)
    rig=next(i for i in g['nodes'] if i['name']=='Rig')
    rig['extras']['rongwan_wardrobe']=who
    dest=DEST/path.name
    write(g,data,dest)
    new,raw=load(dest)
    assert raw[:len(b)]==b
    stats=DEST/'_stats'/(key+'.json')
    row=json.loads(stats.read_text())
    digest=hashlib.sha256(dest.read_bytes()).hexdigest()
    row.update(src='raw/rongwan/exports/'+path.name,sha256=digest,bytes=dest.stat().st_size,
        tris=sum(g['accessors'][p['indices']]['count']//3 for m in g['meshes'] for p in m['primitives']))
    stats.write_text(json.dumps(row,indent=1))
    if who=='ren':
        fixture=ROOT/'game/scripts/tests/fixtures/ren_certified_revision2/source.json'
        meta=json.loads(fixture.read_text())
        old=meta['uncertified_production']['source_model_sha256']
        fixture.write_text(fixture.read_text().replace(old,digest))
    print(key,digest[:10],row['tris'])


if __name__=='__main__':
    for name in CAST: tailor(name,Path(sys.argv[1]))
