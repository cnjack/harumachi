"""Verify the original Rodin identifiers in the actual shipped geometry.

The checks also work on a clean clone with LFS and no local download cache.
"""
import hashlib
import json
import math
from pathlib import Path
import struct

ROOT=Path(__file__).resolve().parents[1]
MODELS=ROOT/'game/assets/models'

def read(path):
    return json.loads(path.read_text())

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def gltf(path):
    with path.open('rb') as src:
        magic,version,size,length,kind=struct.unpack('<4sIII4s',src.read(20))
        assert (magic,version,size,kind)==(b'glTF',2,path.stat().st_size,b'JSON')
        return json.loads(src.read(length))

def check():
    catalog=read(ROOT/'art/manifests/models_cloud_craft.json')
    config=read(ROOT/'art/models/game_assets.json')
    sources=catalog['sources']
    jobs=set()
    for board in catalog['sheets'].values():
        assert sha(ROOT/board['image'])==board['sha256']
        assert sha(ROOT/board['prompt'])==board['prompt_sha256']
    for name,source in sources.items():
        key=source['generation_id']
        assert source['status']=='completed' and key not in jobs
        assert source['display_url']=='https://hyper3d.ai/workspace/rodin/'+key
        if name in ('grill','skewer','jade','zebra','crock'):
            assert source['input']=='text' and source['params']['prompt']
        else:
            assert source['sheet'] in catalog['sheets'] and sha(ROOT/source['reference'])==source['reference_sha256']
        raw=ROOT/source['original']
        if raw.exists():
            assert raw.stat().st_size==source['bytes'] and sha(raw)==source['sha256'],name
        jobs.add(key)
    assert len(jobs)==36 and len(catalog['sheets'])==8
    audit=read(MODELS/'_stats/_audit.json')
    levels=read(MODELS/'_stats/_level.json')
    assert all(audit['checks'].values()) and not audit['errors']
    used=set()
    for name,asset in catalog['assets'].items():
        path=ROOT/asset['file']
        stats=read(MODELS/'_stats'/f'{name}.json')
        assert path==MODELS/f'{name}.glb' and name not in config['procedural_overrides']
        assert sha(path)==asset['sha256']==stats['sha256']==levels[name]['source_sha256']==audit['models'][name]['sha256'],name
        assert config['assets'][name]['source_page'] in [sources[k]['display_url'] for k in asset['sources']]
        doc=gltf(path)
        modules=set()
        for node in doc['nodes']:
            if 'mesh' not in node:continue
            tags=node['extras']
            k=tags['rodin_module']
            assert tags['rodin_task']==sources[k]['generation_id'],(name,k)
            modules.add(k)
        assert modules==set(asset['sources']),name
        used.update(modules)
        if name in ['P_signpost','R09']:
            parts={n['name']:n for n in doc['nodes'] if 'mesh' in n}
            assert set(parts)=={'Post','Arrow_0','Arrow_1','Arrow_2'}
            for i,degrees in enumerate([180,0,180] if name=='R09' else [0,180,25]):
                piece=parts[f'Arrow_{i}']
                x,y,z,w=piece.get('rotation',[0,0,0,1])
                assert abs(1.-2.*(y*y+z*z)-math.cos(math.radians(degrees)))<1e-4
                assert abs(2.*(x*z-y*w)+math.sin(math.radians(degrees)))<1e-4
                assert piece['translation'][0]*math.cos(math.radians(degrees))>.2
        if name=='CC_sign':
            assert asset['triangles']>=35000 and any(max(e)>=2048 for e in audit['models'][name]['albedo_image_sizes'])
        if name in ('CC_buddha','CC_wall','CC_panel','CC_pier','CC_sign','CC_portal','CC_plaque'):
            assert all('baseColorTexture' in m.get('pbrMetallicRoughness',{}) and 'emissiveTexture' not in m for m in doc['materials'])
    assert used==set(sources) and len(catalog['assets'])==42
    # Keep original downloads and earlier exports available for inspection.
    # The desktop package should contain only the active version of each.
    mac=(ROOT/'game/export_presets.cfg').read_text().split('[preset.0.options]',1)[0]
    assert 'name="macOS"' in mac
    filters=next(s for s in mac.splitlines() if s.startswith('exclude_filter='))
    excludes=set(filters.split('"')[1].split(','))
    for name in ('grill','skewer','jade','zebra','temple','cup'):
        assert f'assets/models/MT_{name}*' in excludes, name
    print(len(jobs),'originals,',len(catalog['assets']),'shipped GLBs, verified SHA-256, mesh lineage, albedo and arrow orientation')

if __name__=='__main__':
    check()
