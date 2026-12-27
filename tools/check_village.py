"""Fast offline guards for the actual village layout, source takes and art provenance."""
from pathlib import Path
import hashlib
import json
import re
import struct
import sys

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT/'game'
MODELS = GAME/'assets/models'
CAST = 'sora mio ren haru kazuko tanaka aoi'.split()
HOUSES = {'store','bakery','flowers','weaving','post','hall','rental','granary','stilt',
          'library','garden','photo','gate'}
ACTIONS = set('idle walk run wave look cheer stretch bow talk tend dance sit happy point throw '
              'scoop splash sprinkle circle beat'.split())


def glb(path):
    with path.open('rb') as f:
        magic, version, length, size, kind = struct.unpack('<4sIIII',f.read(20))
        assert (magic, version, length, kind)==(b'glTF', 2, path.stat().st_size, 0x4e4f534a)
        return json.loads(f.read(size))


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    layout = (GAME/'scripts/world/layout.gd').read_text()
    script = layout+(GAME/'scripts/world/town_bus.gd').read_text()+(GAME/'scripts/player/player.gd').read_text()
    sites = re.findall(r'\["([^"]+)",',layout.split('const BUILDINGS := [')[1].split('const PROPS')[0])
    assert len(sites)==20 and sites.count('Y03_stilt_home')==3
    old = [s for s in sites if s!='Y03_stilt_home' and not s.startswith('RV_')]
    assert not old, f'{len(old)} sites still instantiate earlier buildings: {old}'
    assert {s[3:] for s in sites if s.startswith('RV_')}==HOUSES
    assert '"CH_' not in script, 'Earlier cast still loaded'
    ids = {}
    baked = {}
    for who in CAST:
        key = 'RV_'+who
        assert '"'+key+'"' in script
        data = glb(MODELS/(key+'.glb'))
        rig = next(node for node in data['nodes'] if node['name']=='Rig')
        ex = rig['extras']
        ids[who] = ex['rig_task']
        baked[who] = ex['rodin_presets']
        assert all(1<=len(ex['sole_landmarks'][side])<=18 for side in ['L','R'])
        assert ex['character_id']==who and len(ex['rodin_presets'])==10
        assert len(data['skins'])==1 and len(data['skins'][0]['joints'])==52
        assert len(data['meshes'])==1 and len(data['meshes'][0]['primitives'])==1
        attrs = data['meshes'][0]['primitives'][0]['attributes']
        assert {'POSITION','NORMAL','TEXCOORD_0','JOINTS_0','WEIGHTS_0'}<=attrs.keys()
        clips = {v['name']:v for v in data['animations']}
        assert len(clips)==len(data['animations'])==22
        assert not ACTIONS-clips.keys(), (who,ACTIONS-clips.keys())
        assert all(len(clip['channels'])==53 for clip in clips.values())
        for name,preset in ex['rodin_presets'].items():
            assert clips[name]['extras']['rodin']==preset and len(clips[name]['channels'])==53
    assert len(set(ids.values()))==7
    if '--geometry' in sys.argv:
        return
    manifest = json.loads((ROOT/'art/manifests/models_village.json').read_text())
    assert set(manifest['assets'])=={p.stem for p in MODELS.glob('RV_*.glb')}
    assert len(manifest['sources'])==21
    for job in manifest['sources'].values():
        assert job['status']=='completed' and job['downloaded']
        assert job['display_url']=='https://hyper3d.ai/workspace/rodin/'+job['generation_id']
        if 'reference' in job:
            assert digest(ROOT/job['reference'])==job['reference_sha256']
    images = json.loads((ROOT/'art/manifests/images_codex.json').read_text())['images']
    windows = [r for r in images if r.get('series')=='rongwan_windows']
    assert len(windows)==2 and {Path(r['file']).stem for r in windows}=={'rongwan_view','rongwan_upper'}
    for item in windows:
        file = ROOT/item['file']
        assert (ROOT/item['prompt']).is_file() and item['sha256']==digest(file)
        with file.open('rb') as png:
            header = png.read(24)
        assert header[:4]==b'\x89PNG' and list(struct.unpack('>II',header[16:24]))==item['size']
    panes = json.loads((MODELS/'_stats/_village_aperture.json').read_text())
    assert panes['passed'] and len(panes['windows'])==8
    assert all(row['clear_fraction']==1. and row['rays']==117 for row in panes['windows'].values())
    for address,store in {'S01':'store','S02':'bakery','S03':'flowers','S05':'post','S08':'weaving'}.items():
        assert panes['models'][address]['sha256']==manifest['assets']['RV_'+store]['sha256']
    for name,row in manifest['assets'].items():
        path = MODELS/(name+'.glb')
        assert row['sha256']==digest(path),name
        assert row['sha256']==json.loads((MODELS/'_stats'/(name+'.json')).read_text())['sha256']
    for who in CAST:
        source = manifest['sources'][who]
        rig = manifest['sources'][who+'-rig']
        assert source['op']=='generate_agentic' and rig['op']=='generate_rigging'
        assert rig['args']['asset_id']==source['generation_id'] and rig['generation_id']==ids[who]
        assert len(set(rig['args']['animation_preset']))==10
        assert sorted(rig['args']['animation_preset'])==sorted(baked[who].values())
        assert baked[who]==manifest['assets']['RV_'+who]['presets']
    print('20 sites, 7 independently rigged Agentic characters, 70 stock takes,',
          len(manifest['assets']),'village models verified')


if __name__=='__main__':
    main()
