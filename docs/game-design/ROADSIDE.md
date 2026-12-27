# 从榕湾寨走到山寺，路边能看到什么

[沿途实机与前后对照](../../evidence/fourways_20261227/index.html) · [连续步行](../../evidence/fourways_20261227/roadside.mp4) · [近景选段](../../evidence/fourways_20261227/nearby.mp4) · [三维图鉴](../../evidence/roadside_20261227/models.html) · [路边物件来源](../../art/manifests/models_roadside.json)

## 从路口看出去

前两次分别试过带瓦檐的大牌和靠墙的小杉木牌。两块都曾和左侧的多向柱同时指路。现在巷口只留左柱，「云岭山路」接在原来三枚箭头下面，沿用「住宅支巷」的 Hyper3D 木箭头网格。两条路共用第一段，刻字和图标各自独立，正反面都能读。右侧的牌和碰撞体一起撤掉。[同机位对照](../../evidence/fourways_20261227/junction.jpg) · [正面](../../evidence/fourways_20261227/way2/02-sign.png) · [背面](../../evidence/fourways_20261227/way2/03-rear.png)

清点了独立的指路牌。山道从 13 块减到 8 块，寨北由 15 块减到 13 块。四根多向柱现有 13 枚箭头，另计。六畦前的小牌显示作物长势，不计为路牌。

| 路口 | 现在看哪里 |
| --- | --- |
| 村口、农园 | 顺着村口的第四枚箭头进巷。农园入口保留门匾和路柱，去掉门楼上方的两行悬字 |
| 两条北路 | 两边都在去程指荷塘，原路折返时看另一面找老街和家 |
| 山口 | 同一块石刻迎面写「云岭山道」，背面写「回榕湾」。为让墙头让出视线，向路口挪了石刻 |
| 茶坪和胶林 | 保留活动地点的竹竿舞牌。胶林入口和交售点合用「胶林 · 收胶点」 |
| 沿途其余地点 | 炭火烤串和引种园各有一块小黑板，观兽台保留勿投食，最后一处上坡指向山寺，进殿前提示轻声 |

## 近景逐段复查

| 地点 | 拉近时看的细节 | 游戏内的处理 |
| --- | --- | --- |
| 主街、巷口 | 瓦檐下的饮料柜、织锦旗、车篮、路灯和圆仓 | 调整单车朝向，沿路摆放，给转弯和门口留出空间 |
| 奶奶家和院墙边 | 信箱投口、信封压边、红蜡、接雨桶龙头、绣球、花盆和木凳 | 信箱、信封和封蜡来自三个任务，取信后信封和封蜡一起消失 |
| 菜地和路肩 | 育苗盆、菜床、番茄藤、蕨叶、芒草、草丛和碎石 | 浇水后盆内泥土变色，作物按原有生长进度显示。近景植物单独摆放，远处草甸沿用批量绘制 |
| 烧烤摊 | 小黑板、瓦顶车、炭炉、竹串、调料和三只碗 | 按台面实测高度放置，签柄朝客人。翻面动作仍由游戏驱动 |
| 引种园、胶林 | 仙人掌、金琥、多肉、树皮、导流槽和托圈 | 三棵可采集的橡胶树用近景模型，原有胶碗与托圈对齐。林间远树沿用原来的一批 |
| 茶坪到山寺 | 竹竿握把、坡边扶手、石刻和寺前台阶 | 沿路检查接缝和坡脚，再穿过山门走到供桌前，复查香炉、供花和佛像 |

## 模型从哪里来

2026 年 12 月 27 日，直接用 Hyper3D Rodin Gen-2.5-Medium 完成 47 个文字生成任务。信箱的三个原件组合成一件，合计 45 个 `RS_*.glb`。这批路边模型的网格全部来自这些任务。鸡舍、网箱和稻田另有 [15 个原件](../../art/manifests/models_field_animals.json)。三维图鉴按模型提供线框、下载和生成页链接。图鉴有独立灯光，牌面文字、互动状态和物件在地图上的相对位置以游戏为准。

| 成品 | 杉木牌 | 折叠黑板 | 石刻 | 竹篮单车 | 信箱组合 | 摊车 | 导流槽 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 三角面 | 43,500 | 32,800 | 55,000 | 64,000 | 70,998 | 118,000 | 13,100 |

原件及回执保留在本机 `art/models/raw/roadside/<名称>/`。模型清单记录各任务的提示词、生成参数、任务编号、原始摘要、成品尺寸和面数。原件齐备时，`art/tools/roadside/fit.py` 在 Blender 里做尺寸、朝向、材质、贴图、减面和组装，`catalog.py` 在朝向检查和审计后更新清单。游戏按 `game/scripts/world/roadside.gd` 对应近景模型，交互和存档仍用原来的标识。原有角色、院墙和山寺等制作记录见[云岭山路](CLOUD_TRAIL.md)。

## 怎么复核

```sh
python3 tools/check_roadside.py
python3 art/tools/cloud_craft/inspect_parts.py --roadside evidence/roadside_20261227
export HARUMACHI_SAVE_DIR="$(mktemp -d)"
./tools/godot --headless --audio-driver Dummy --path game --import
timeout 1200 ./tools/godot --headless --audio-driver Dummy --path game res://scenes/tests.tscn -- --only=roadside --out="$HARUMACHI_SAVE_DIR/roadside.json"
timeout 1200 ./tools/godot --audio-driver Dummy --path game res://scenes/tests.tscn -- --only=mountain --climb --out="$HARUMACHI_SAVE_DIR/climb.json"
```

- [旧版复现](../../evidence/fourways_20261227/old.json)记录四项失败。[第一次移牌](../../evidence/fourways_20261227/sightfault.json)还发现墙角挡住石刻。修正后沿巷宽取 17 处复查，并从两侧检查石刻。[沿途专项](../../evidence/fourways_20261227/roads.json)通过 360 项，[上下山实走](../../evidence/fourways_20261227/route.json)通过 90 项，[两条北路](../../evidence/fourways_20261227/north.json)通过 64 项。
- [逐帧记录](../../evidence/fourways_20261227/master2/quality.json)对应 1920 × 1080 的连续步行。隐藏界面，固定早晨光线，脚本按前进键并转向，进场后没有传送。251.66 米内停下 37 次，主片长 437.8 秒，另剪 67.7 秒的近景选段。
- 本机的[交付记录](../../evidence/fourways_20261227/delivery.json)汇总独立全量回归、打包资源、解压应用复查和存档比对。早期的[屋檐牌和杉木牌对照](../../evidence/roadside_20261227/side-by-side.jpg)保留供查阅。
