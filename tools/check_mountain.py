"""Offline source and playable mesh checks for the Cloud Trail. Requires an LFS checkout."""
import hashlib
import json
from pathlib import Path
import struct

ROOT=Path(__file__).resolve().parents[1]
ART=ROOT/'art'
GAME=ROOT/'game'
MODELS=GAME/'assets/models'
STATS=MODELS/'_stats'
GROVE='coconut palm ironwood parashorea baobab plumeria rubber tea bamboo'.split()
GARDEN='echeveria sedum jade zebra opuntia barrel orchid'.split()
ACTORS={'ayan':52,'elephant':33,'macaque':33,'muntjac':33}
PROPS='cup barbecue grill skewer temple'.split()


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def glb(path):
    with path.open('rb') as f:
        magic,version,size,length,chunk=struct.unpack('<4sIIII',f.read(20))
        assert magic==b'glTF' and version==2 and size==path.stat().st_size and chunk==0x4e4f534a
        return json.loads(f.read(length))


def load(path):
    return json.loads(path.read_text())


def main():
    m=load(ART/'manifests/models_mountain.json')
    sources=m['sources']
    boards=[i for i in load(ART/'manifests/images_codex.json')['images'] if i.get('series')=='rongwan_mountain']
    assert len(boards)==6
    for board in boards:
        assert sha(ROOT/board['file'])==board['sha256'] and (ROOT/board['prompt']).is_file()
    expected=GROVE+GARDEN+list(ACTORS)+PROPS
    assert set(m['assets'])=={'MT_'+k for k in expected}
    assert len(sources)==len({r['generation_id'] for r in sources.values()})==25
    for key,record in sources.items():
        assert record['status']=='completed'
        assert record['display_url']=='https://hyper3d.ai/workspace/rodin/'+record['generation_id']
        assert record['downloaded'] and all(v['size']>10000 and len(v['sha256'])==64 for v in record['downloaded'])
        if key.endswith('-rig'):
            assert record['params']['asset_id']==sources[key[:-4]]['generation_id']
        else:
            assert sha(ROOT/record['reference'])==record['reference_sha256']
            assert record['board'] in {i['file'] for i in boards}
    assert sources['ayan']['method']=='generate_agentic'
    assert sources['barbecue']['producer']==sources['temple']['producer']=='n-gons'
    config=load(ART/'models/game_assets.json')['assets']
    level=load(STATS/'_level.json')
    audit=load(STATS/'_audit.json')
    assert all(audit['checks'].values()) and not audit['errors']
    mesh_hashes=set()
    for key in expected:
        name='MT_'+key
        item=m['assets'][name]
        file=ROOT/item['file']
        assert file==MODELS/(name+'.glb')
        assert file.with_suffix('.glb.import').exists()
        assert (ART/'tools/mountain'/item['tool']).is_file()
        stats=load(STATS/(name+'.json'))
        assert config[name]['src']==stats['src']
        h=sha(file)
        assert h==item['sha256']==stats['sha256']==level[name]['source_sha256']==audit['models'][name]['sha256'],name
        assert h not in mesh_hashes
        mesh_hashes.add(h)
        asset=glb(file)
        assert item['triangles']>200
        assert all(s in sources for s in item['sources'])
        if key not in ('jade','zebra','grill','skewer'):assert key in item['sources']
        if key in GROVE+GARDEN:
            assert item['triangles']<=17000 and abs(audit['models'][name]['bounds_godot']['min'][1])<.026,name
        if key in ACTORS:
            assert len(asset['skins'][0]['joints'])==ACTORS[key]
            assert item['sources']==[key,key+'-rig']
            names={a['name'] for a in asset['animations']}
            assert names==set(item['animations']) and {'walk','idle'}<=names
            assert all(len(a['channels'])>=ACTORS[key] for a in asset['animations'])
            assert set(item['presets'].values())==set(sources[key+'-rig']['params']['animation_preset'])
            prim=asset['meshes'][0]['primitives'][0]
            assert {'WEIGHTS_0','JOINTS_0'}<=set(prim['attributes'])
    assert m['assets']['MT_cup']['dimensions_m']==[.296,.166,.296]
    assert 'circle' in m['assets']['MT_ayan']['animations']
    latex=load(GAME/'data/items.json')['raw_latex']
    assert not latex.get('ingredient') and not latex.get('dish') and (GAME/'assets/ui/icons'/ (latex['icon']+'.png')).exists()
    print('6 source boards, 21 Hyper3D models, 4 rigging jobs, 4 local meshes, 25 checked exports')


if __name__=='__main__':
    main()
