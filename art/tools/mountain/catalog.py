"""Update image provenance, measured inventory and export configuration after a local rebuild."""
import argparse
import json
import shutil
import struct
import sys
from pathlib import Path

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'rongwan'))
from village_catalog import ROOT, ART, GAME, STATS, MANIFESTS, digest, relative, save

SERIES='rongwan_mountain'
RAW=ART/'models/raw'/SERIES
MODELS=ART/'models/game_assets.json'
SHEETS={
  "wildlife": [
    "elephant",
    "macaque",
    "muntjac",
    "baobab"
  ],
  "canopy": [
    "coconut",
    "palm",
    "parashorea",
    "ironwood"
  ],
  "orchard": [
    "rubber",
    "plumeria",
    "bamboo",
    "tea"
  ],
  "buildings": [
    "temple",
    "barbecue",
    "cup",
    "orchid"
  ],
  "desert": [
    "echeveria",
    "sedum",
    "barrel",
    "opuntia"
  ]
}
SHEETS['ayan']=['ayan']
ACTORS=('ayan','elephant','macaque','muntjac')
PROPS=('jade','zebra','skewer','grill')
TOOLS=('temple','barbecue')+PROPS


def images():
    path=MANIFESTS/'images_codex.json'
    catalog=json.loads(path.read_text())
    rows=[r for r in catalog['images'] if r.get('series')!=SERIES]
    mapping={}
    for sheet,keys in SHEETS.items():
        src=ART/'references'/SERIES/(sheet+'.png')
        prompt=MANIFESTS/'prompts'/SERIES/(sheet+'.txt')
        assert prompt.is_file()
        size=list(struct.unpack('>II',src.read_bytes()[16:24]))
        rows.append(dict(file=relative(src),exists=True,series=SERIES,tool='codex image_gen built-in',
                 date='2026-12-27',prompt=relative(prompt),prompt_key=sheet,references=[],
                 status='Hyper3D modelling reference',size=size,sha256=digest(src)))
        for i,key in enumerate(keys):
            upload=RAW/'references'/(key+'.png')
            target=src if key==sheet else src.parent/'parts'/upload.name
            if target!=src:
                target.parent.mkdir(exist_ok=True)
                shutil.copyfile(upload,target)
            mapping[key]=dict(board=relative(src),panel=i+1,reference=relative(target),reference_sha256=digest(upload))
    catalog['images']=rows
    save(path,catalog)
    return mapping


def jobs():
    refs=images()
    sources={}
    for key in list(refs)+[k+'-rig' for k in ACTORS]:
        data=json.loads((RAW/key/'job.json').read_text())
        assert data['status']=='completed'
        row={k:data[k] for k in ['method','status','generation_id','display_url','producer'] if k in data}
        assert row['display_url']=='https://hyper3d.ai/workspace/rodin/'+row['generation_id']
        allow={'tier','export_type','prompt','geometry_file_format','mesh_mode','quality_override',
               'asset_id','bone_template','in_place','animation_preset'}
        row['params']={k:v for k,v in data['params'].items() if k in allow}
        if key in refs:
            row.update(refs[key])
        row['downloaded']=[]
        for raw in json.loads((RAW/key/'files.json').read_text()):
            f=RAW/key/raw['name']
            assert digest(f)==raw['sha256'] and f.stat().st_size==raw['size']
            row['downloaded'].append({k:raw[k] for k in ('size','sha256','name')})
        sources[key]=row
    return sources


def survey(levels,audit):
    old_level=json.loads((STATS/'_level.json').read_text())
    old_audit=json.loads((STATS/'_audit.json').read_text())
    assert all(audit['checks'].values()) and not audit['errors']
    assert set(audit['models'])=={f.stem for f in GAME.glob('*.glb')}
    assert set(levels)=={f.stem for f in GAME.glob('MT_*.glb')}
    for k,previous in old_audit['models'].items():
        if k not in levels:
            assert audit['models'][k]['sha256']==previous['sha256']
            audit['models'][k]=previous
    old_level.update(levels)
    old_audit.update(audit)
    (STATS/'_level.json').write_text(json.dumps(old_level,indent=2,sort_keys=True)+'\n')
    (STATS/'_audit.json').write_text(json.dumps(old_audit,indent=2))


def publish(level,audit):
    survey(level,audit)
    sources=jobs()
    config=json.loads(MODELS.read_text())
    catalog=dict(date='2026-12-27',basis='46eac464',units='metres, Y-up, front +Z',sources=sources,assets={})
    for name in sorted(level):
        key=name.removeprefix('MT_')
        src=GAME/(name+'.glb')
        sha=digest(src)
        m=audit['models'][name]
        assert level[name]['source_sha256']==sha==m['sha256']
        ref=RAW/'exports'/src.name
        ref.parent.mkdir(exist_ok=True)
        shutil.copyfile(src,ref)
        size=[round(x,4) for x in m['size_m']]
        item=dict(file=relative(src),sha256=sha,triangles=m['triangles'],dimensions_m=size,
                  sources=[] if key in PROPS else [key])
        spec=dict(src=str(ref.relative_to(ART/'models')),tex=max([max(v) for v in m['albedo_image_sizes']]+[256]),
                  provider='Rongwan Blender workshop' if key in PROPS else 'Hyper3D Rodin + Rongwan Blender workshop')
        if key not in PROPS:spec['source_page']=sources[key]['display_url']
        if key in ACTORS:
            rig=key+'-rig'
            item.update(tool='actors.py',sources=[key,rig],reduction='reduce.py')
            with src.open('rb') as f:
                length=struct.unpack('<I',f.read(20)[12:16])[0]
                data=json.loads(f.read(length))
            item['bones']=len(data['skins'][0]['joints'])
            item['animations']=[a['name'] for a in data['animations']]
            item['presets']=next(n['extras']['rodin_presets'] for n in data['nodes'] if n['name']=='Rig')
            options=dict(preserve_rigged_character=True,character_pipeline=SERIES)
            spec.update(options,fit='h',size=size[1],rig_page=sources[rig]['display_url'],
                        rig_review_manifest='art/manifests/models_mountain.json',
                        note='Keep original skin and clips from art/tools/mountain/actors.py.')
            options.update(bones=item['bones'],animations=item['animations'])
        else:
            item['tool']='workshop_trail.py' if key in TOOLS else 'flora.py'
            spec.update(preserve_parts=True,preserve_origin=True,level=False,image_format='AUTO',
                        note='Retain the measured origin and scale. See docs/game-design/CLOUD_TRAIL.md.')
            options=dict(preserve_parts=True,origin_preserved=True,tex=spec['tex'],godot_size_m_xyz=size)
        config['assets'][name]=spec
        catalog['assets'][name]=item
        save(STATS/(name+'.json'),dict(id=name,src=spec['src'],provider=spec['provider'],tris=m['triangles'],
             sha256=sha,bytes=src.stat().st_size,**options))
    save(MODELS,config)
    save(MANIFESTS/'models_mountain.json',catalog)
    print(len(sources),'completed jobs,',len(level),'shipped meshes')


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('level',type=Path)
    parser.add_argument('audit',type=Path)
    args=parser.parse_args()
    publish(json.loads(args.level.read_text()),json.loads(args.audit.read_text()))
