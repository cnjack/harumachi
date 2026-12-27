# 从榕湾寨走到山寺，路边能看到什么

[沿途实机与前后对照](../../evidence/roadside_20261227/index.html) · [连续步行](../../evidence/roadside_20261227/roadside.mp4) · [全程小文件](../../evidence/roadside_20261227/roadside-720p.mp4) · [近景选段](../../evidence/roadside_20261227/nearby.mp4) · [三维图鉴](../../evidence/roadside_20261227/models.html) · [Hyper3D 任务清单](../../art/manifests/models_roadside.json)

## 从玩家看见的地方查起

从主街转进石板巷，原来的「云岭山路」牌高约 2.02 米，宽 1.58 米，有青底、金边和一层小屋檐。牌面挡住了半条巷子的视线，柱脚也占了一块路面。原件已有四万多个三角面，问题出在位置、轮廓和尺寸。

先在旧场景里复现，沿石板巷横向取 17 个位置，从路口朝里检查通行。再换成 Hyper3D 生成的杉木牌，把柱脚从（18.65，−3.26）移到墙角外（16.48，−6.04）。成品宽约 1.04 米，高约 1.13 米，朝来路偏转。现在站在巷口可以看见整条路，回头能看见牌背和固定件。[同机位对照](../../evidence/roadside_20261227/side-by-side.jpg)

继续向南，沿路查了 13 块指示牌。九块用木牌，烧烤摊和引种园各用一块折叠小黑板，山道入口和寺前各放一块石刻。文字随各自的牌面倾斜，坡上的脚按下坡一侧落地。主街的三向牌沿用上一版 Hyper3D 原件。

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

2026 年 12 月 27 日，直接用 Hyper3D Rodin Gen-2.5-Medium 完成 47 个文字生成任务。信箱的三个原件组合成一件，合计 45 个 `RS_*.glb`。本轮新增模型的网格全部来自这些任务。三维图鉴按模型提供线框、下载和生成页链接。图鉴有独立灯光，牌面文字、互动状态和物件在地图上的相对位置以游戏为准。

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

- [旧版复现](../../evidence/roadside_20261227/old.json)记录了巷口检查失败。[沿途专项](../../evidence/roadside_20261227/roadside.json)通过 352 项，检查挡路、13 块路牌与 30 段墙的间距、字面贴合、台面支撑和近景模型等。[上下山实走](../../evidence/roadside_20261227/climb.json)通过 85 项。
- [逐帧记录](../../evidence/roadside_20261227/master/quality.json)对应 Godot 原生窗口的连续录制。固定早晨光线，隐藏界面，脚本按前进键并转向，进场后没有传送。人物在 42 处停下，镜头分别从正面和侧面靠近。完整视频为 1920 × 1080、30 帧每秒，另有一份 720p 全程录像，均保留 48 个章节。近景短片剪自同一次实机，三份视频都静音。
- 本机的[交付记录](../../evidence/roadside_20261227/delivery.json)汇总独立全量回归、打包资源、解压应用复查和存档比对。录像、图鉴、原件和本机包保留在工作区，仓库保存游戏成品、导入工具和来源清单。
