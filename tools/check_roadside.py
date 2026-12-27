"""Verify Rodin tasks, delivery digests and embedded provenance on a clone with LFS."""
from check_cloud_craft import ROOT, MODELS, gltf, read, sha


def check():
    manifest = read(ROOT / 'art/manifests/models_roadside.json')
    config = read(ROOT / 'art/models/game_assets.json')
    audit = read(MODELS / '_stats/_audit.json')
    levels = read(MODELS / '_stats/_level.json')
    sources = manifest['sources']
    assert all(audit['checks'].values()) and not audit['errors']
    assert set(manifest['assets']) == {p.stem for p in MODELS.glob('RS_*.glb')}
    jobs = set()
    for name, source in sources.items():
        task = source['generation_id']
        assert source['method'] == 'generate' and source['status'] == 'completed'
        assert source['display_url'] == 'https://hyper3d.ai/workspace/rodin/' + task
        assert source['input'] == 'text' and source['params']['tier'] == 'Gen-2.5-Medium'
        raw = ROOT / source['original']
        if raw.exists():
            assert raw.stat().st_size == source['bytes'] and sha(raw) == source['sha256'], name
        jobs.add(task)
    assert len(jobs) == len(sources) == 47
    used = set()
    for name, asset in manifest['assets'].items():
        path = ROOT / asset['file']
        stats = read(MODELS / '_stats' / f'{name}.json')
        assert path == MODELS / f'{name}.glb' and name not in config['procedural_overrides']
        assert sha(path) == asset['sha256'] == stats['sha256'] == levels[name]['source_sha256'] == audit['models'][name]['sha256'], name
        assert config['assets'][name]['source_page'] == sources[asset['sources'][0]]['display_url']
        doc = gltf(path)
        modules = set()
        for node in doc['nodes']:
            if 'mesh' not in node:
                continue
            tags = node['extras']
            key = tags['rodin_module']
            assert tags['rodin_task'] == sources[key]['generation_id'], (name, key)
            modules.add(key)
            if key == 'envelope':
                assert tags['seal_task'] == sources['letter']['generation_id']
                assert len(doc['meshes'][node['mesh']]['primitives']) == 2
                modules.add('letter')
        assert modules == set(asset['sources']), name
        used.update(modules)
        count = sum(doc['accessors'][p['indices']]['count'] // 3 for m in doc['meshes'] for p in m['primitives'])
        assert count == asset['triangles'] == stats['tris'] == audit['models'][name]['triangles'], name
        assert count > 5000 and len(doc['images']) > 0
        assert (MODELS / (name + '.glb.import')).is_file()
    assert used == set(sources)
    print(f"{len(jobs)} Hyper3D tasks, {len(manifest['assets'])} metric foreground models verified")


if __name__ == '__main__':
    check()
