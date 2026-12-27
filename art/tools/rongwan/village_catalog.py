"""Publish a reproducible, private-upload-free village asset register.

Run after the Blender level survey, window_aperture_check.py --village and
model_audit.py. Raw downloaded masters stay under art/models/raw.
"""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import struct

ROOT = Path(__file__).resolve().parents[3]
ART = ROOT/'art'
RAW = ART/'models/raw/rongwan_village'
GAME = ROOT/'game/assets/models'
STATS = GAME/'_stats'
MANIFESTS = ART/'manifests'
SERIES = 'rongwan_village'
CAST = 'sora mio ren haru kazuko tanaka aoi'.split()
MODULES = 'store bakery flowers weaving post hall rental library photo garden'.split()
LANE = 'cycle shed recycle books tea lamppost pennant canopy'.split()
CRAFT = dict(gate='entry',stilt='teahouse',granary='granary-sculpt',
             bowl='bowl',drum='drum',finial='finial',shade='shade')


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def relative(path):
    return path.relative_to(ROOT).as_posix()


def save(path, data):
    path.write_text(json.dumps(data,indent=2,ensure_ascii=False)+'\n')


def references():
    refs = ART/'references'/SERIES
    refs.mkdir(exist_ok=True,parents=True)
    path = MANIFESTS/'images_codex.json'
    register = json.loads(path.read_text())
    rows = [r for r in register['images'] if r.get('series')!=SERIES]
    result = {}
    for name in CAST+['entry','teahouse','granary']:
        ref = refs/(name+'.png')
        shutil.copyfile(RAW/'references'/ref.name,ref)
        with ref.open('rb') as png:
            header = png.read(24)
        assert header[:4]==b'\x89PNG'
        prompt = MANIFESTS/'prompts'/SERIES/(name+'.txt')
        assert prompt.is_file()
        source = ['game/assets/ui/portraits/'+name+'_neutral.png'] if name in CAST else []
        entry = dict(file=relative(ref),exists=True,series=SERIES,tool='codex image_gen built-in',
                     date='2026-12-27',prompt=relative(prompt),prompt_key=name,references=source,
                     status='Hyper3D modelling reference',size=list(struct.unpack('>II',header[16:24])),
                     sha256=digest(ref))
        rows.append(entry)
        result['granary-sculpt' if name=='granary' else name]=entry['file']
    register['images']=rows
    save(path,register)
    return result


def vendor_jobs(refs):
    tasks = {}
    keys = [key for who in CAST for key in (who,who+'-rig')]+list(CRAFT.values())
    for key in keys:
        data = json.loads((RAW/key/'job.json').read_text())
        assert data['status']=='completed'
        row = {k:data[k] for k in ('op','status','generation_id','display_url','producer') if k in data}
        assert row['display_url']=='https://hyper3d.ai/workspace/rodin/'+row['generation_id']
        allow = {'tier','export_type','prompt','geometry_file_format','mesh_mode','quality_override',
                 'asset_id','bone_template','skinning_method','in_place','animation_preset'}
        row['args']={k:v for k,v in data['args'].items() if k in allow}
        if key in refs:
            row['reference']=refs[key]
            row['reference_sha256']=digest(ROOT/refs[key])
        row['downloaded']=[]
        for asset in data['downloaded']:
            path = RAW/key/asset['name']
            assert asset['sha256']==digest(path) and asset['size']==path.stat().st_size, path
            row['downloaded'].append({k:asset[k] for k in ('name','role','size','sha256')})
        tasks[key]=row
    return tasks


def catalog():
    audit = json.loads((STATS/'_audit.json').read_text())
    levels = json.loads((STATS/'_level.json').read_text())
    assert all(audit['checks'].values()) and not audit['errors']
    path = ART/'models/game_assets.json'
    config = json.loads(path.read_text())
    jobs = vendor_jobs(references())
    report = {'date':'2026-12-27','basis':'29eb2967','units':'metres, Y-up, front +Z',
              'sources':jobs,'assets':{}}
    for name in CAST+MODULES+list(CRAFT)+LANE:
        key = 'RV_'+name
        src = GAME/(key+'.glb')
        model = audit['models'][key]
        sha = digest(src)
        assert sha==model['sha256']==levels[key]['source_sha256'], key
        backup = RAW/'exports'/src.name
        backup.parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(src,backup)
        local = str(backup.relative_to(ART/'models'))
        item = dict(file=relative(src),sha256=sha,triangles=model['triangles'],
                    dimensions_m=[round(v,4) for v in model['size_m']])
        tex = max(max(pair) for pair in model['albedo_image_sizes'])
        if name in CAST:
            rig = name+'-rig'
            item.update(tool='cast.py',sources=[name,rig],reduction='reduce_cast.py',
                        animation_tools=['gait.py','gestures.py'])
            spec = dict(src=local,fit='h',size=item['dimensions_m'][1],tex=tex,
                        preserve_rigged_character=True, character_pipeline=SERIES,
                        provider='Hyper3D Agentic / Rodin Humanoid + village animation',
                        source_page=jobs[name]['display_url'], rig_page=jobs[rig]['display_url'],
                        rig_review_manifest='art/manifests/models_village.json',
                        note='Use the downloaded skin, its stock takes and art/tools/rongwan/cast.py.')
            with src.open('rb') as glb:
                length=struct.unpack('<I',glb.read(20)[12:16])[0]
                data=json.loads(glb.read(length))
            item['bones']=len(data['skins'][0]['joints'])
            item['animations']=[a['name'] for a in data['animations']]
            item['presets']=next(n['extras']['rodin_presets'] for n in data['nodes'] if n['name']=='Rig')
            row=dict(preserve_rigged_character=True,bones=item['bones'],animations=item['animations'],
                     character_pipeline=SERIES)
        else:
            tool = 'street.py' if name in MODULES else 'lane.py' if name in LANE else 'rodin_parts.py'
            sources = ['teahouse'] if name in MODULES else [CRAFT[name]] if name in CRAFT else []
            item.update(tool=tool,sources=sources)
            if name=='store':
                item['reused']='S01 outdoor goods tables only'
            if name=='lamppost':
                item['children']=['RV_shade','RV_shade']
            spec = dict(src=local,preserve_parts=True,preserve_origin=True,level=False,tex=tex,
                        image_format='AUTO',provider='Rongwan Blender workshop',
                        note='See docs/game-design/RONGWAN_VILLAGE.md. Keep the local origin and part names.')
            if sources:
                spec.update(provider='Hyper3D Rodin + Rongwan Blender workshop',
                            source_page=jobs[sources[0]]['display_url'])
            row=dict(preserve_parts=True,origin_preserved=True,tex=tex,godot_size_m_xyz=item['dimensions_m'])
        config['assets'][key]=spec
        metadata=dict(id=key,src=local,provider=spec['provider'],tris=model['triangles'],
                      bytes=src.stat().st_size,sha256=sha,**row)
        save(STATS/(key+'.json'),metadata)
        report['assets'][key]=item
    save(path,config)
    save(MANIFESTS/'models_village.json',report)
    print(len(jobs),'source jobs,',len(report['assets']),'models')


def refresh_survey(level_path, audit_path):
    """Merge a village-only Blender survey and a complete model audit."""
    old_level = json.loads((STATS / '_level.json').read_text())
    old_audit = json.loads((STATS / '_audit.json').read_text())
    levels = json.loads(level_path.read_text())
    audit = json.loads(audit_path.read_text())
    keys = {'RV_' + key for key in CAST + MODULES + list(CRAFT) + LANE}
    assert set(levels) == keys
    assert all(audit['checks'].values()) and not audit['errors']
    assert set(audit['models']) == {file.stem for file in GAME.glob('*.glb')}
    for key in keys:
        sha = digest(GAME / (key + '.glb'))
        assert levels[key]['source_sha256'] == sha == audit['models'][key]['sha256'], key
    # LFS checkout modifies file times. Keep the records of untouched models.
    for key, previous in old_audit['models'].items():
        if key not in keys:
            assert audit['models'][key]['sha256'] == previous['sha256'], key
            audit['models'][key] = previous
    old_level.update(levels)
    old_audit.update(audit)
    (STATS / '_level.json').write_text(json.dumps(old_level, indent=2, sort_keys=True) + '\n')
    (STATS / '_audit.json').write_text(json.dumps(old_audit, indent=2))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--survey', nargs=2, metavar=('LEVEL', 'AUDIT'), type=Path)
    args = parser.parse_args()
    if args.survey:
        refresh_survey(*args.survey)
    catalog()
