"""Record actual outputs after the Blender level check and model audit."""
import hashlib
import json
from pathlib import Path
import shutil

ROOT=Path(__file__).resolve().parents[3]
MODELS=ROOT/'game/assets/models'
ART=ROOT/'art/models'
STATS=MODELS/'_stats'


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def run():
    cfg_path=ART/'game_assets.json'
    cfg=json.loads(cfg_path.read_text())
    audit=json.loads((STATS/'_audit.json').read_text())
    assert all(audit['checks'].values()) and not audit['errors']
    level=json.loads((STATS/'_level.json').read_text())
    report={'date':'2026-12-27','basis':'8e28788','units':'metres, Y-up, front +Z','assets':{}}
    for src in sorted([*MODELS.glob('CH_*.glb'),*MODELS.glob('Y0*.glb')]):
        name=src.stem
        if name.startswith('CH_') and name[3:] not in 'sora mio ren kazuko haru tanaka aoi'.split():continue
        stat_path=STATS/(name+'.json')
        value=audit['models'][name]
        assert digest(src)==value['sha256']==level[name]['source_sha256']
        local='raw/rongwan/exports/'+src.name
        (ART/local).parent.mkdir(parents=True,exist_ok=True)
        shutil.copyfile(src,ART/local)
        item={'file':str(src.relative_to(ROOT)),'sha256':digest(src),'triangles':value['triangles'],
              'dimensions_m':[round(v,4) for v in value['size_m']]}
        if name.startswith('CH_'):
            spec=cfg['assets'][name]
            spec.update(src=local,wardrobe='art/tools/rongwan/tailor.py')
            item.update(tool='tailor.py',source='8e28788:'+item['file'],origin=spec.get('source_page',''))
            row=json.loads(stat_path.read_text())
            assert row['sha256']==item['sha256']
            row.update(src=local)
        else:
            external=name.startswith(('Y01','Y02'))
            item['tool']='banyan.py' if external else 'houses.py'
            spec={'src':local,'preserve_parts':True,'preserve_origin':True,'level':False,
                  'tex':max(max(pair) for pair in value['albedo_image_sizes']),
                  'image_format':'AUTO','provider':'Rongwan Blender workshop / project materials',
                  'note':'Preserve object names and materials. See docs/game-design/YUNNAN.md.'}
            if external:
                raw=ART/'raw'/(name[:3]+'_hyper3d')
                data=json.loads((raw/'source.json').read_text())
                spec.update(provider='Hyper3D Rodin + Rongwan Blender workshop',source_page=data['display_url'])
                item.update(rodin=data,raw_sha256=digest(raw/'raw.glb'))
            if name.startswith('Y01'):
                item.update(assembly_on='T05_old_shade_tree',camera_tool='camera.py',
                            camera_sha256=digest(MODELS.parent/'collision/Y01_root_camera.tres'),
                            footprint_sha256=digest(MODELS.parent/'collision/Y01_root_walk.tres'))
            cfg['assets'][name]=spec
            row={'id':name,'src':local,'provider':spec['provider'],'preserve_parts':True,
                 'origin_preserved':True,'tris':value['triangles'],'bytes':src.stat().st_size,
                 'tex':spec['tex'],'godot_size_m_xyz':item['dimensions_m'],'sha256':item['sha256']}
        stat_path.write_text(json.dumps(row,indent=1))
        report['assets'][name]=item
    cfg_path.write_text(json.dumps(cfg,indent=2,ensure_ascii=False)+'\n')
    (ROOT/'art/manifests/models_rongwan.json').write_text(json.dumps(report,indent=2,ensure_ascii=False)+'\n')


if __name__=='__main__':
    run()
