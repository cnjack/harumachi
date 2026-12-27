"""Build an offline parts catalogue using placements captured by arrangement.gd."""
import argparse
from base64 import b64encode
import hashlib
import json
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'rongwan'))
from inspect_tree import ROOT, THREE, embedded_imports

GROUPS = {
    '实景组合': 'hall=云岭山寺 corner=院墙转角 stall=山口烧烤车',
    '木牌与指引': ('R09=村口三向牌 CC_sign=山路木牌 P_signpost=农园与湖畔路标 '
              'A13_chalkboard=烘焙立牌 CC_plaque=花边木匾 MS14_event_board=节日木牌 '
              'MS03_garden_board=菜园木牌 MS04_wall_plaque=壁挂匾额 MS05_table_sign=桌面小牌 '
              'MS01_signpost=莲花木柱 MS02_arrow_board=木箭头'),
    '山寺构件': ('CC_roof=重檐屋顶 CC_portal=朱漆花门 CC_pillar=描金柱 CC_panel=镂花墙板 '
             'CC_stairs=五级石阶 CC_floor=石砌台基'),
    '内殿陈设': ('CC_buddha=佛像 CC_censer=香炉 CC_altar=供桌 CC_lamp=莲灯 CC_mat=拜垫 '
             'CC_offering=果盘 CC_flowers=供花 CC_vessel=花器'),
    '路边与林下': ('CC_wall=瓦檐墙段 CC_pier=墙柱 CC_fence=竹篱 CC_stake=竹栏立柱 CC_rail=竹竿 '
               'CC_herbs=野花 CC_grass=草丛 CC_fern=蕨丛 CC_stone=山石 CC_jade=玉树 CC_zebra=条纹十二卷'),
    '山脚摊位': ('CC_grill=炭炉 CC_skewer=蔬菜串 CC_crock=釉陶碗 CC_pail=收胶桶 '
             'CC_table=木桌 CC_bench=长凳'),
}


def build(directory):
    def read(p):
        return json.loads(p.read_text(encoding='utf-8'))

    placements = read(directory / 'arrangement.json')
    assert set(placements) == {'hall', 'corner', 'stall'}
    # Isolate the two connected legs. The capture radius also includes
    # the unrelated wall across the road and the continuation beyond the turn.
    placements['corner'] = [p for p in placements['corner'] if p[-3] <= 17.21 and p[-1] <= 24.21]
    for key, ids in [('hall', ['CC_buddha', 'CC_censer', 'CC_roof', 'CC_altar']),
                     ('corner', ['CC_pier', 'CC_wall']), ('stall', ['CC_grill', 'CC_crock'])]:
        assert set(ids) <= {p[0] for p in placements[key]}
        assert all(len(p) == 13 for p in placements[key])
    catalog = read(ROOT / 'art/manifests/models_cloud_craft.json')
    assets = catalog['assets']
    files = dict(assets)
    # Two existing Hyper3D assets accompany the new parts in the game.
    older = read(ROOT / 'art/manifests/models_mountain.json')['assets']
    for name in ('MT_barbecue', 'MT_orchid'):
        files[name] = older[name]
    cards = {}
    for group, items in GROUPS.items():
        for item in items.split():
            key, name = item.split('=')
            row = dict(name=name, group=group)
            if key in placements:
                row['layout'] = placements[key]
                row['triangles'] = sum(files[p[0]]['triangles'] for p in row['layout'])
            else:
                data = assets[key]
                row.update(triangles=data['triangles'], size=data['dimensions_m'],
                           sources=[catalog['sources'][s]['display_url'] for s in data['sources']])
            cards[key] = row
    assert set(cards) == set(assets) | set(placements)
    # File URLs can load classic scripts locally without a web server. Only load
    # parts the user actually selects, and never send a GLB to a remote viewer.
    library = directory / 'parts'
    library.mkdir(exist_ok=True)
    for key, row in files.items():
        data = (ROOT / row['file']).read_bytes()
        assert key.isidentifier() and hashlib.sha256(data).hexdigest() == row['sha256']
        (library / (key+'.js')).write_bytes(b'loadPart("'+key.encode()+b'","'+b64encode(data)+b'")\n')
    html = Path(__file__).with_name('parts.template.html').read_text(encoding='utf-8')
    html = html.replace('{{license}}', (THREE / 'LICENSE').read_text())
    html = html.replace('{{imports}}', embedded_imports())
    html = html.replace('{{catalog}}', json.dumps(cards, ensure_ascii=False, allow_nan=False))
    (directory / 'models.html').write_text(html, encoding='utf-8')
    print(len(assets), 'shipped meshes and', len(placements), 'scene assemblies')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory', type=Path)
    build(parser.parse_args().directory)
