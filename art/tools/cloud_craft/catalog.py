"""Record original Rodin jobs, art references and measured game assets.
Publish only after scanning the actual exports with level_check and model_audit.
"""
import argparse
import json
import shutil
import struct
import sys
from pathlib import Path

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'rongwan'))
from village_catalog import ART, GAME, STATS, MANIFESTS, digest, relative, save

SERIES='cloud_craft'
RAW=ART/'models/raw'/SERIES
SOURCE=ART/'references'/SERIES
MODELS=ART/'models/game_assets.json'
REPLACEMENTS={
    'R09':['post','arrow'],'P_signpost':['post','arrow'],'A13_chalkboard':['chalk'],
    'MS01_signpost':['post'],'MS02_arrow_board':['arrow'],'MS03_garden_board':['sign'],
    'MS04_wall_plaque':['plaque'],'MS05_table_sign':['post','plaque'],
    'MS14_event_board':['post','plaque'],
}

def read(p):
    return json.loads(p.read_text())

def provenance():
    images=MANIFESTS/'images_codex.json'
    index=read(images)
    index['images']=[s for s in index['images'] if s.get('series')!=SERIES]
    sheets={}
    for f in sorted(SOURCE.glob('*.png')):
        name=f.stem
        prompt=MANIFESTS/'prompts'/SERIES/(name+'.txt')
        row=dict(file=relative(f),exists=True,series=SERIES,tool='codex image_gen built-in',
                 date='2026-12-27',prompt=relative(prompt),prompt_key=name,references=[],
                 status='Hyper3D modelling reference',size=list(struct.unpack('>II',f.read_bytes()[16:24])),
                 sha256=digest(f))
        index['images'].append(row)
        sheets[name]=dict(image=relative(f),sha256=digest(f),prompt=relative(prompt),prompt_sha256=digest(prompt))
    jobs={}
    text_jobs=['grill','skewer','jade','zebra','crock']
    # The glazed crock fitted both the grill and the latex cradle. Keep the
    # earlier bowl study on its art sheet without claiming it was shipped.
    keys=sorted(p.stem for p in (SOURCE/'parts').glob('*.png') if p.stem!='cup')+text_jobs
    for key in keys:
        ref=SOURCE/'parts'/(key+'.png')
        job=read(RAW/key/'job.json')
        assert job['key']==key and job['status']=='completed'
        if key not in text_jobs:assert job['sheet'] in sheets
        assert job['display_url']=='https://hyper3d.ai/workspace/rodin/'+job['generation_id']
        raw=RAW/key/'model.glb'
        keep=('generation_id','display_url','producer','method','status','sheet')
        description={k:job[k] for k in keep if k in job}
        allow={'prompt','geometry_file_format','mesh_mode','tier','quality_override','export_type'}
        description.update(params={k:v for k,v in job['params'].items() if k in allow},
                            original=relative(raw),bytes=raw.stat().st_size,sha256=digest(raw))
        if ref.exists():description.update(reference=relative(ref),reference_sha256=digest(ref))
        else:description.update(input='text')
        jobs[key]=description
    assert len(sheets)==8 and len(jobs)==len({j['generation_id'] for j in jobs.values()})==36
    save(images,index)
    return sheets,jobs

def issue(levels,audit):
    models=audit['models']
    assert all(audit['checks'].values()) and not audit['errors']
    old=read(STATS/'_audit.json')
    previous=read(STATS/'_level.json')
    assert set(models)=={p.stem for p in GAME.glob('*.glb')}
    for k,entry in old['models'].items():
        if k not in levels:
            assert models[k]['sha256']==entry['sha256'], k
            models[k]=entry
    expected={p.stem for p in GAME.glob('CC_*.glb')}|set(REPLACEMENTS)|{'RV_sora'}
    assert set(levels)==expected and len(expected)==43
    for name in expected:
        assert levels[name]['source_sha256']==models[name]['sha256']==digest(GAME/(name+'.glb'))
    sheets,jobs=provenance()
    record=dict(date='2026-12-27',units='metres, Y-up, front +Z',tool='art/tools/cloud_craft/fit.py',
                sheets=sheets,sources=jobs,assets={})
    config=read(MODELS)
    for name in sorted(expected-{'RV_sora'}):
        keys=REPLACEMENTS.get(name,[name.removeprefix('CC_')])
        src=GAME/(name+'.glb')
        ref=RAW/'exports'/src.name
        ref.parent.mkdir(exist_ok=True)
        shutil.copyfile(src,ref)
        m=models[name]
        size=[round(x,4) for x in m['size_m']]
        item=dict(file=relative(src),sha256=m['sha256'],triangles=m['triangles'],dimensions_m=size,
                  sources=keys)
        if name in ('CC_floor','CC_stairs'):
            tile='town_detail/stone.png' if name=='CC_floor' else 'aged/stone.jpg'
            item.update(albedo=relative(GAME.parent/'textures'/tile))
        record['assets'][name]=item
        spec=dict(src=str(ref.relative_to(ART/'models')),tex=max([max(s) for s in m['albedo_image_sizes']]+[256]),
                  provider='Hyper3D Rodin',source_page=jobs[keys[-1]]['display_url'],
                  preserve_parts=True,preserve_origin=True,level=False,image_format='AUTO',
                  note='Metric Rodin modules. Keep material boundaries and origin. See models_cloud_craft.json.')
        config['assets'][name]=spec
        config['procedural_overrides'].pop(name,None)
        save(STATS/(name+'.json'),dict(id=name,src=spec['src'],provider=spec['provider'],tris=m['triangles'],
             sha256=m['sha256'],bytes=src.stat().st_size,preserve_parts=True,origin_preserved=True,
             tex=spec['tex'],godot_size_m_xyz=size))
    assert {k for item in record['assets'].values() for k in item['sources']}==set(jobs)
    save(MODELS,config)
    save(MANIFESTS/'models_cloud_craft.json',record)
    village=MANIFESTS/'models_village.json'
    current=read(village)
    sora=GAME/'RV_sora.glb'
    stats=STATS/'RV_sora.json'
    original=read(stats)
    sha=digest(sora)
    current['assets']['RV_sora']['sha256']=sha
    original.update(sha256=sha,bytes=sora.stat().st_size)
    shutil.copyfile(sora,ART/'models'/original['src'])
    save(stats,original)
    save(village,current)
    previous.update(levels)
    old.update(audit)
    (STATS/'_level.json').write_text(json.dumps(previous,indent=2,sort_keys=True)+'\n')
    (STATS/'_audit.json').write_text(json.dumps(old,indent=2))
    print(len(jobs),'completed Rodin tasks,',len(record['assets']),'modules and assembled exports, 1 motion revision')

if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('levels',type=Path)
    cli.add_argument('audit',type=Path)
    args=cli.parse_args()
    issue(read(args.levels),read(args.audit))
