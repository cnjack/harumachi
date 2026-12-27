# 云岭山路 · 榕湾寨的夏天

林川从奶奶家出门，沿寨南民居之间的石板路一直往南走。穿过矮墙的开口，先看见烧烤车，再往上是胶林。茶坪上，阿妍正在等人凑齐。山寺的石阶朝向来路，在那里能回望寨子。

按 **M → 云岭山路**，点地名或右边的列表可以标记目的地。地图朝北，山顶在图的下方。从农园出发要先回寨。山口没有传送点，步行、跑步、存档、读档和拍照都沿用村里的操作。山上按 E 参加活动，按 Esc 或点右上角回到原地。

[本机实景与试玩记录](../../evidence/rongwan_mountain_20261227/index.html) · [实机短片](../../evidence/rongwan_mountain_20261227/trail.mp4) · [离线三维图鉴](../../evidence/rongwan_mountain_20261227/models.html) · [素材与任务清单](../../art/manifests/models_mountain.json)

## 可以做什么

| 地点 | 操作 | 结果 |
| --- | --- | --- |
| 炭火烧烤 | E 接过烤串，白点进入金色区时按空格翻面 | 四次中成功三次可得 32 生活币。每天只结一次帮工钱，可以重试刷新纪录 |
| 引种园 | A、D 或左右键切换十个实景机位 | 记录看过的花木，能从山脚预览胶林和茶坪 |
| 橡胶林 | 三棵带碗的树分别接胶。开始后等 12 秒，可以先离开 | 陶碗里的液面逐渐上升。收取后当天不能再收同一棵。没取走的满碗留到次日 |
| 林边收胶点 | 回到林子下方的木牌，E 交售 | 每碗 36 生活币，一次结清背包里的天然乳胶。背包满时，腾出一格后可回树下收取原来那一碗 |
| 林缘观兽台 | 在木栏外按 E，左右切换亚洲象、猕猴和赤麂 | 观察三种动物各自的动作并记下观察记录。没有投喂操作 |
| 茶坪 | E 跟跳，R 选慢拍练习。依照提示按 A 或 D，合竿自动收步 | 一轮八拍。提前离开不计成绩，完成后保留最高分 |
| 云岭山寺 | 登上五级台阶，E 进入小憩视角，左右看屋檐、门前和来路 | 殿门保持关闭。F8 自由拍照时镜头高度跟随坡地 |

## 取材与改编

- 故事仍在云南德宏的虚构傣族村寨。阿妍是从西双版纳勐海来做客的哈尼族青年。竹竿舞的参考来自格朗和哈尼族乡的活动报道，其中有哈尼族群众跳竹竿舞的现场照片。[云南网《哈尼族群众欢度“嘎汤帕”节》](https://society.yunnan.cn/system/2026/01/02/033810617.shtml)
- 阿妍的深色头帕、围腰和绣边借鉴勐海服饰制作资料。角色、配色和夏季茶坪交流为游戏创作，八拍键位按游玩需要编排，不对应特定仪式或节日日程。[云南省民族宗教事务委员会《勐海县哈尼服饰制作技艺》](https://mzzj.yn.gov.cn/html/2025/mzwh_0506/4059134.html)
- 乳白树液沿树干的割痕流向胶碗，这个动作取材于勐腊胶林。游戏只呈现已经备好的割线、导流片、陶碗与收取动作，时间、价格和每日次数都是游戏规则。[云南网《云南勐腊橡胶产业夯实群众致富路》](https://yn.yunnan.cn/system/2025/06/04/033502590.shtml)
- 望天树与铁力木参考版纳植物园的树种资料。猴面包树、多肉和仙人掌放在标明引种的花园里。山林、观兽区和茶园按游玩距离压缩，不能据此推断真实村寨的物种分布。[中国科学院西双版纳热带植物园《部分珍贵树种已蔚然成林》](https://xtbg.cas.cn/2018/xwzx/ylxx/202210/t20221014_6527695.html) [望天树科普活动](https://xtbg.cas.cn/2022/kpjy01/kpbd_1/201801/t20180102_4925282.html)

## 制作记录 · 2026-12-27

1. 从 `46eac464` 的居民巷和矮墙开始量路。保留旧存档的 `town` 坐标。打开宽 5.6 米的山口，四处缓台相对村路依次高 2.35、9.35、16.10 和 26.55 米。实心地面、草、护栏与引导点共用一套高度函数。
2. 画了六张[原始参考图](../../art/references/rongwan_mountain/)，其中五张各有四个单体，另有一张阿妍的全身参考。单体分图在 `parts/`，文字提示在[原始提示目录](../../art/manifests/prompts/rongwan_mountain/)。通过 Hyper3D 提交 21 个建模任务和 4 个绑定任务。[阿妍](https://hyper3d.ai/workspace/rodin/ddb70ad1-516e-481f-be8c-a5cc03d91c05)、[烧烤车](https://hyper3d.ai/workspace/rodin/a45f1b84-5ec7-42e2-b822-7063f7d9fdf6)、[山寺](https://hyper3d.ai/workspace/rodin/925ce0d1-cd9f-466c-86da-11dd5349be82)用 Agentic，其余模型走 Rodin。保留原图、任务编号、参数、下载文件摘要和交付模型摘要，上传签名不入库。
3. 十六种植物分区摆放。山口有椰树、棕榈和鸡蛋花。引种园有猴面包树、兰花、石莲花、虹之玉、条纹十二卷、玉树、仙人球和仙人掌。山上有望天树、铁力木、橡胶树、竹子和茶树。重复树木按空间分批绘制。四种多肉中，条纹十二卷和玉树为自建，另两种来自 Hyper3D。
4. 保留阿妍的 52 个关节、十段原预置及十二段由同一骨架生成的动作。每种动物各自绑定 33 个关节。象、猕猴和赤麂分别用五、五、六段预置。猕猴使用服务提供的通用四足动作，经过比例和接地调整。观察模式没有攀树动作。
5. 在烧烤车 0.972 米高的实测台面放自制炭炉与八支独立烤串。量过橡胶树干的截面后，装直径 29.6 厘米的陶碗、金属托圈与导流片。背包图标由同一个模型渲染。茶坪用四根竹竿和四位村民，按开合位置解算手臂，林川与阿妍分别落脚。
6. 首轮检查中修了重叠的山寺踏步、穿碗的托丝、被遮挡的花床、低对比度按键、地图重叠标签和手臂停帧。铁力木底部的孤立顶点不参与导出，改用面索引找根部。角色实走发现顶阶阻挡，改为共享边的坡面和平台，再走一遍上下山。
7. 交互进度在 `flags.cloud_trail`，乳胶使用普通背包栏位。旧档第一次参加活动时才创建记录。收胶计时使用存档中的游玩秒数，退出游戏时不走表。节日相册和村民日程沿用原有系统。

8. 在离线三维图鉴里逐一加载 25 个游戏模型，切换 38 段骨骼动画。选烧烤车或橡胶树可以查看装配。点「保存单体 GLB」可以取出游戏使用的模型，25 件导出文件都已逐一核对摘要。装配近景里的其他部件可按名称单独保存。图鉴的灯光和环境用于检查模型，游戏画面见实景页。

9. 用 880 像素宽的地图复现两条山脊越界。原来两侧各有一层无法填色，按宽度缩放后八层轮廓都能画全。保留村内拍照原有的 24 米上限。站上山路后再按地面高度调整镜头，镜头靠近山口时也能避开坡面。

10. 分别验证背包满、第二天来取、交售和读档。原生窗口检查 60 项，用移动键走完整条路时再加四项。正常速度和两次加速往返都能踏上平台，再下山到民居。加速测试中原先有树叶风声等资源晚于测试程序退出，现先释放场景并等音频线程处理完。此项只改了测试程序。
11. 实景页里的 17 张外景图出自解压后的桌面应用。大象第一次背对镜头，补拍时保留同一机位。27 张操作图和短片取自相同运行代码的工程。短片按活动分段定位，按键输入由程序发出，接胶中间省去约七秒空等。连续上下山的检查独立进行。

## 桌面版验收

- [完整回归](../../evidence/rongwan_mountain_20261227/full.json)共 3,039 项通过，包含山路的 60 项。另跑[连续步行](../../evidence/rongwan_mountain_20261227/steps-final.json)，64 项通过。沿坡道的最高地面误差约 3.82 厘米，登阶后脚下高度 27.86 米。活动检查按站点分别起步，上下山另用方向键实走。
- [解压应用的夏季流程](../../evidence/rongwan_mountain_20261227/summer.json)从空档开始，211 项通过，完成 Q05、Q15，全程没有用传送移动角色。玩家原有的 92 个存档相关文件及照片摘要一致。自动试玩不代表普通玩家用时。
- [交付记录](../../evidence/rongwan_mountain_20261227/delivery.json)列出包内资源、游戏版本、校验值和已知诊断。应用具备 arm64 和 x86_64，实际在 Apple Silicon 上运行，通过本地签名校验，未经 Apple 公证。退出时仍有与上一版相同的着色器释放提示。官网和网页版没有更新。

## 重新生成与检查

从仓库根目录执行。原始下载件只保留在本机 `art/models/raw/rongwan_mountain/`。本机重建用 Blender 和具备 NumPy、SciPy 的 Python，下面的命令不会重新提交计费任务。已拉取 Git LFS 的工作区可以直接检查现有模型。

```sh
python3 tools/check_mountain.py
python3 art/tools/mountain/inspect_trail.py evidence/rongwan_mountain_20261227/models.html
export HARUMACHI_SAVE_DIR="$PWD/evidence/cloud-trail-local/save"
mkdir -p "$HARUMACHI_SAVE_DIR"
./tools/godot --headless --audio-driver Dummy --path game --import
timeout 1200 ./tools/godot --headless --audio-driver Dummy --path game res://scenes/tests.tscn -- --only=mountain --climb --out="$HARUMACHI_SAVE_DIR/route.json"
```

需要重新做模型时，先将 `BLENDER` 和 `PY` 指向本机可执行文件，再执行以下步骤。完成后重新导入并验证。

```sh
OUT="$PWD/evidence/mountain-survey"
mkdir -p "$OUT"
"$BLENDER" -b --factory-startup --python-exit-code 4 -P art/tools/mountain/reduce.py -- ayan elephant macaque muntjac
"$PY" art/tools/mountain/actors.py ayan elephant macaque muntjac
"$BLENDER" -b --factory-startup --python-exit-code 4 -P art/tools/mountain/flora.py --
"$BLENDER" -b --factory-startup --python-exit-code 4 -P art/tools/mountain/workshop_trail.py
"$BLENDER" -b --factory-startup --python-exit-code 4 -P art/tools/mountain/latex_icon.py
"$BLENDER" -b --factory-startup --python-exit-code 4 -P art/tools/level_check.py -- --rest-pose "$OUT/level.json" game/assets/models/MT_*.glb
"$PY" art/tools/model_audit.py game/assets/models "$OUT/audit.json" --contracts art/models/model_quality_contracts.json
"$PY" art/tools/mountain/catalog.py "$OUT/level.json" "$OUT/audit.json"
python3 tools/check_mountain.py
```

[山路定义](../../game/scripts/world/cloud_trail.gd) · [场景组装](../../game/scripts/world/mountain.gd) · [林地](../../game/scripts/world/mountain_forest.gd) · [活动](../../game/scripts/ui/trail_visit.gd) · [进度与奖励](../../game/scripts/systems/trail_ledger.gd) · [测试](../../game/scripts/tests/mountain_checks.gd)
