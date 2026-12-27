"""Record original Rodin jobs, art references and measured game assets.
Publish only after scanning the actual exports with level_check and model_audit.
"""
import argparse
import json
import shutil
import sys
from pathlib import Path

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'rongwan'))
from village_catalog import ART, GAME, STATS, MANIFESTS, digest, relative, save

SERIES='roadside'
RAW=ART/'models/raw'/SERIES
MODELS=ART/'models/game_assets.json'
REPLACEMENTS={'RS_mailbox':['mailbox','envelope','letter']}


def read(p):
    return json.loads(p.read_text())


def provenance():
    jobs={}
    for path in sorted(RAW.glob('*/job.json')):
        key=path.parent.name
        job=read(path)
        assert job['key']==key and job['status']=='completed'
        assert job['display_url']=='https://hyper3d.ai/workspace/rodin/'+job['generation_id']
        raw=RAW/key/'model.glb'
        keep=('generation_id','display_url','producer','method','status','sheet')
        description={k:job[k] for k in keep if k in job}
        allow={'prompt','geometry_file_format','mesh_mode','tier','quality_override','export_type'}
        description.update(params={k:v for k,v in job['params'].items() if k in allow},
                            original=relative(raw),bytes=raw.stat().st_size,sha256=digest(raw))
        description.update(input='text')
        jobs[key]=description
    assert len(jobs)==len({j['generation_id'] for j in jobs.values()})==47
    return jobs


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
    expected={p.stem for p in GAME.glob('RS_*.glb')}
    assert set(levels)==expected and len(expected)==45
    for name in expected:
        assert levels[name]['source_sha256']==models[name]['sha256']==digest(GAME/(name+'.glb'))
    jobs=provenance()
    record=dict(date='2026-12-27',units='metres, Y-up, front +Z',tool='art/tools/roadside/fit.py',
                sources=jobs,assets={})
    config=read(MODELS)
    for name in sorted(expected):
        keys=REPLACEMENTS.get(name,[name.removeprefix('RS_')])
        src=GAME/(name+'.glb')
        ref=RAW/'exports'/src.name
        ref.parent.mkdir(exist_ok=True)
        shutil.copyfile(src,ref)
        m=models[name]
        size=[round(x,4) for x in m['size_m']]
        item=dict(file=relative(src),sha256=m['sha256'],triangles=m['triangles'],dimensions_m=size,
                  sources=keys)
        record['assets'][name]=item
        spec=dict(src=str(ref.relative_to(ART/'models')),tex=max([max(s) for s in m['albedo_image_sizes']]+[256]),
                  provider='Hyper3D Rodin',source_page=jobs[keys[0]]['display_url'],
                  preserve_parts=True,preserve_origin=True,level=False,image_format='AUTO',
                  note='Metric Rodin modules. Keep material boundaries and origin. See models_roadside.json.')
        config['assets'][name]=spec
        config['procedural_overrides'].pop(name,None)
        save(STATS/(name+'.json'),dict(id=name,src=spec['src'],provider=spec['provider'],tris=m['triangles'],
             sha256=m['sha256'],bytes=src.stat().st_size,preserve_parts=True,origin_preserved=True,
             tex=spec['tex'],godot_size_m_xyz=size))
    assert {k for item in record['assets'].values() for k in item['sources']}==set(jobs)
    save(MODELS,config)
    save(MANIFESTS/'models_roadside.json',record)
    previous.update(levels)
    old.update(audit)
    (STATS/'_level.json').write_text(json.dumps(previous,indent=2,sort_keys=True)+'\n')
    (STATS/'_audit.json').write_text(json.dumps(old,indent=2))
    print(len(jobs),'completed Rodin tasks,',len(record['assets']),'metric game exports')

if __name__=='__main__':
    cli=argparse.ArgumentParser(description=__doc__)
    cli.add_argument('levels',type=Path)
    cli.add_argument('audit',type=Path)
    args=cli.parse_args()
    issue(read(args.levels),read(args.audit))
