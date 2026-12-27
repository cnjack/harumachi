"""Make one offline, rotatable illustrated catalogue from the shipped GLBs."""
import argparse
from base64 import b64encode
from hashlib import sha256
import json
from pathlib import Path
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'rongwan'))
from inspect_tree import ROOT, THREE, embedded_imports

GROUPS={
    '林间动物':[
        ('elephant','亚洲象','隔栏远看，耳后透着暖褐色，长鼻垂在草尖上。'),
        ('macaque','猕猴','林缘的猕猴蹲在树下，手指和弯曲的尾巴都能从侧面看清。'),
        ('muntjac','赤麂','木栏尽头的小鹿披着红棕色的短毛，耳朵迎着山风。')],
    '人和屋舍':[
        ('ayan','阿妍','从勐海来做客的哈尼族领舞。靛色上衣配绣边围腰，在茶坪教村民跳竹竿舞。'),
        ('temple','云岭山寺','沿竹林再上一段坡，五级石阶引向朱漆廊柱和绿色门扉。'),
        ('barbecue','烧烤车','山口的竹木小车有两个轮子。装上炭炉、烤串和小碗，就可以出摊。')],
    '山林树木':[
        ('rubber','橡胶树','切到装配近景，看树身浅槽、导流片和陶碗怎样连在一起。'),
        ('parashorea','望天树','林中最高的一层，笔直的树干下留出了穿行的空间。'),
        ('ironwood','铁力木','层层绿叶间露出一小片铜红的新叶，树根沿地面散开。'),
        ('palm','棕榈','粗短的树干上，叶片从中心向外展开成扇形。'),
        ('coconut','椰树','弯曲的树干把一簇长长的羽状叶送过路口。'),
        ('plumeria','鸡蛋花','低枝上挤着一团团白花，花心透出暖黄。'),
        ('baobab','猴面包树','引种园的外来客。瓶状树干占去大半身形，枝杈在树梢分开。'),
        ('bamboo','竹子','数根竹子合成一蓬，竹节一直延伸到高处的细长叶片。'),
        ('tea','茶树','茶树修剪成低矮的灌木，沿茶坪两侧成行种下。')],
    '引种园':[
        ('orchid','兰花','树荫下抽出橙黄色花序。山寺台阶两侧各放了一盆。'),
        ('echeveria','石莲花','粉边的厚叶挨在一起，一圈圈抱成莲座。'),
        ('sedum','虹之玉','圆滚滚的小叶子从叶尖开始染红。'),
        ('zebra','条纹十二卷','从中心往外排出三十二片尖叶，沿叶面添上浅色横纹。'),
        ('jade','玉树','从木质枝杈长出一对对厚叶，叶尖略带红边。'),
        ('barrel','仙人球','沿球体的棱线排布金色短刺，顶上点缀两朵红花。'),
        ('opuntia','仙人掌','几片大小不同的绿色掌片，上面长着明黄色的花。')],
    '日用器物':[
        ('cup','接胶陶碗','口沿宽约三十厘米，外壁有一道青绿色刻花。林中接胶和背包图标用的是同一只碗。'),
        ('grill','炭炉','铁槽里摆了四排炭块，金属烤网架在槽沿上。'),
        ('skewer','蔬菜串','小块玉米、菌菇、青红椒穿在长竹签上，八支排成一炉。')],
}


def build(output):
    catalog=json.loads((ROOT/'art/manifests/models_mountain.json').read_text())
    data={}
    for group,entries in GROUPS.items():
        for key,name,detail in entries:
            row=catalog['assets']['MT_'+key]
            src=catalog['sources'].get(key,{})
            data[key]=dict(group=group,name=name,detail=detail,size=row['dimensions_m'],
                           triangles=row['triangles'],bones=row.get('bones',0),motion=row.get('animations',[]),
                           source=src.get('display_url',''),author='Hyper3D · Rodin' if src else 'Blender · 手工建模')
    html=Path(__file__).with_name('trail.template.html').read_text()
    html=html.replace('{{license}}',(THREE/'LICENSE').read_text()).replace('{{imports}}',embedded_imports())
    html=html.replace('{{catalog}}',json.dumps(data,ensure_ascii=False))
    start,end=html.split('{{objects}}')
    output.parent.mkdir(parents=True,exist_ok=True)
    with output.open('w') as stream:
        stream.write(start)
        for key in data:
            row=catalog['assets']['MT_'+key]
            glb=(ROOT/row['file']).read_bytes()
            assert sha256(glb).hexdigest()==row['sha256'] and glb[:4]==b'glTF'
            stream.write(f'<script id="mesh-{key}" type="application/octet-stream">'+b64encode(glb).decode()+'</script>\n')
        stream.write(end)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output',type=Path)
    build(parser.parse_args().output)
