# 榕下等你

> 本页保留首次回乡改造的取材、制作过程和当时的交付结果。后续七位角色、主街、住宅和节日相册的变化见[竹街与节日](RONGWAN_VILLAGE.md)。

## 01　选址与边界　2026-12-27

从游戏里已有的古树、公共院场、河和菜地出发，选云南德宏瑞丽江谷，虚构一个以傣族居民为主、几代邻居一起生活的榕湾寨。保留七月开始、延伸到九月的时间表、奶奶的信、儿时失约、一起摆摊和十五年后的重逢。村名、人物和邻里相约的「榕下夜市」都属创作，不能当成当地非遗活动。沿用内部人物代号、任务键、存档路径与照片键。

| 参照 | 落到游戏里的做法 |
| --- | --- |
| [云南省非遗保护中心 · 大等喊村](https://www.ynich.cn/item/77.html)记录竹篾墙、干栏、对襟衣、筒裙、织锦、古榕与水塘 | 取材老屋的架空檐廊、竹篾、织带及树下聚会。设计原创日用纹样。不复刻真实神树、寺庙、祭仪或经文。夏天的夜市由邻居自己张罗。 |
| [云南省民宗委 · 银井村](https://mzzj.yn.gov.cn/html/2026/shenghuohao_0416/4063360.html)与[德宏共居生活](https://mzzj.yn.gov.cn/html/2025/difangdongtai_0403/4058749.html) | 保留村道、客车、商店和现代工作服。返乡者、村里的老人、孩子和店员按经历与职业打扮。 |
| [德宏网 · 瑞丽生态与城镇树种](https://www.ynxc.gov.cn/html/2025/dianyoumudedi_0327/3021936.html)和[中科院版纳植物园 · 榕树园](https://xtbg.cas.cn/2022/wzbc/zly/202210/t20221025_6539223.html)、[气生根](https://xtbg.cas.cn/2018/xwzx/ylxx/202210/t20221014_6527712.html) | 以榕树和热区庭园植物组织前中景。树冠横向伸展，枝下从悬垂根过渡到落地支柱，主干有纵向沟槽，避免根须挡住路和镜头。 |

## 02　现状与执行顺序

在本机游戏库 8e28788 上核对 Godot 4.8-dev7 与 12 月的湖区版本。工作目录已从 3D model 迁到 game。原有草稿和玩家存档分开留检。工作证据目录为 `evidence/yunnan_20261227/`。

1. 基线截图见 before。旧树冠挤在上层，近看枝干粗而光，根颈像一团脚趾，文案沿用榉树。车头、候车棚、商铺、门窗和一部分固定文字还需逐处找。旧序章四幅，三幅回忆在游玩时才揭开。
2. 编写新序章、手账和对白，核对店名、人物关系、物价、路牌与夜市各阶段。重录变更台词。
3. 制作标题、四幅到村和三幅回忆插图，按人物职业分别修改游戏里的三维服装和对话肖像。
4. Hyper3D 雕塑根干、芭蕉，手工搭接分枝、垂根、树冠和支撑。改候车点、老屋与公共院场，用同机位检查光线、比例、镜头和走路空间。
5. 小组测试、独占全量、解压包完整夏天和实机复拍。每步补记录，失败回到对应制作步骤。按实际进度记时间，不将自动演示折算为真实玩家时长。

## 03　故事、美术与语音

- 林川从昆明回到奶奶长大的傣寨。标题和四张到村画面依次引到老屋。新游戏看完或跳过后仍在家门口取得玉香留下的钥匙。奶奶没寄出的信放在壁橱，二者各有来历。走到树下、拿出童年合影、与玉香相认才会揭开另外三张记忆。手账不提前泄露。
- 把奶奶问的「根挨着地了吗」做成可回访的细节。读信再看树才出现一次，记为 `banyan_reply`，只影响林川选择“如果我那时回来了，就在树下见。”后的回应。缺这个字段的旧存档可正常触发。保留陪看、推迟和不合影的选择。
- 原代号 sora、mio、ren、haru、kazuko、tanaka、aoi 对应林川、玉香、阿松、春婆婆、兰姨、岩伯、豆豆。沿用声线和原来无配音的角色。重做五人中有改词的句子，按全文散列寻址，另用 ASR 回听检查。旧声线不承担傣语示范。
- 画面由内置 image_gen 生成，提示词在 `art/manifests/prompts/yunnan/`。三幅活动横幅、四件旧物、两种表情和开场回忆分别复查。生活插画和服装取材今天的乡村，图案为原创。童年合影有纸网破洞，成年合影用相同机位。
- 首次扫描在旧版跑出 579 处待查。又从旧物、立体招牌和配音清单查到残留的土曜、昭和、河童等词，补到 `tools/check_rongwan.py`。保留原始模型库的历史名字和内部键。静态扫词不能覆盖模型贴图，必须看游戏画面。

## 04　人物与庭院

1. 由 `art/tools/rongwan/tailor.py` 在 8e28788 七份原始 GLB 上加顶点染色和第二套布面坐标。保留原始二进制流、骨骼、动画、形变和衣物检测所用底图。玉香的五瓣发花单独建模，绑定头骨。新织边使用静止裁片坐标，角色抬手时仍跟着布走。
2. 原生检查第一轮生成 84 张四向姿态。兰姨围裙等 17 项检测失效，原因是探针在织物材质生效之后只认识标准材质。让检测探针与游戏从两种材质读同一份原底图，保留覆盖率、全表面 5 毫米检查和历史阿松证书原件。
3. [Hyper3D 榕树根干](https://hyper3d.ai/workspace/rodin/afdd0624-0a83-4575-8097-89f64bec2da8)做三组不同弯度、不同高度的支柱。[Hyper3D 芭蕉](https://hyper3d.ai/workspace/rodin/1d69043a-d90f-43ef-93df-b654e306ed0c)以根部为原点，保留主株和分蘖。首轮实机出现黑叶、亮白树干，查到预览贴图连着自发光，改为场景打光下的基础色。
4. 原有树心、苔藓与下层叶保留。Blender 手工构造九组横枝、支根、悬垂细根和叶簇。硬枝与三根支柱额外使用 3796 个镜头碰撞三角面，共 19796 个。24 条实测射线零漏检，最大误差 0.0988 米。只让支干收短镜头，枝叶和细根不挡路。
5. 从四坡屋顶、穿斗木架、竹篾隔墙、外梯、檐廊到垂下的织物逐件组装。绿色信箱里的信封单独建模。避雨亭以挂在梁下的太阳木牌呼应豆豆的布偶。看实机发现导出的混色因子丢失，信箱变白。已在 GLB 显式写入原设计颜色。夜市改装木舞台、竹篾灯和太阳花挂饰，沿用活动搭建、收纳和散场时序。

## 05　实测后返工

- 玉香在舞蹈进度 12.5% 时，左腿顶到前裙摆 6.27 毫米。回到原始裁片，在 41 × 52 × 39 毫米半径的椭球内逐渐放出至多 4.3 毫米。法线和跨 UV 缝的重复顶点同步。重测为 4.04 毫米，前后各取两个样本也都在原有的 5 毫米内。另加一项关掉角色姿势修正器的同帧测量。
- 第一轮全量在旧树中心测到根底 −0.101 米、地面 0.065 米。查到斜切根环的底边比中心低得多，只收浅埋入地面的一段。土面顺着三根支柱起伏，在石板边缘收薄，补上落叶和耐阴草。
- 试吃摊和苗台不允许在已有物体里面摆东西。原先将低处板根和高处横枝合批，导致树冠下方一整片空间被算成实木。将贴地部分独立为 Fig_Basal，上层保留 Fig_Limbs，分别计算占用范围。复测摊上纸托、茶盘的两种摆法、撤销和读档。
- 避雨亭第一轮实拍仍有旧石灯，河岸也太空。补做了芭蕉、竹丛和竹篾罩庭院灯。灯座、弧形竹条、磨砂灯芯和小太阳能板分层，日落后由原场景的时钟控制亮度。
- 将豆豆的两句暑假对白从大阪改到昆明，重录并核对文件。原先腌菜分工界面还把主角写作「空」，也改为林川。把这些词纳入检查后先在改前文本中检出五处，再检查改后结果。卧室滑块拼图原画中的粉色树和木楼也需和村子对照，完成的地图还会挂到墙上。

## 06　从街上到树下

班车和站牌指向榕湾寨，沿老街找绿信箱。标题页选「新的一天」，先选空位。游戏会自动收好钥匙和便笺，第二天起床就能自由活动。要看完整的回乡线索，可以走下面这条路。

| 到哪里 | 看什么 |
| --- | --- |
| 奶奶的卧室、客厅和厨房 | 书桌上的手绘拼图，墙边的编筐，木地板上单铺的竹席，门口的织花门帘。厨房可以做第一顿饭。 |
| 老街、活动室和庭院 | 找玉香看公告栏，到阿松店前看三明治试吃纸签。路过榕树先看一眼。周末小集市有自己的摆摊、收摊和回顾。 |
| 卧室的壁橱 | 翻出合影和没寄出去的信。再去榕树下触发回话，去公告栏找玉香相认。顺序可变。手账只收藏已经看到的回忆。 |
| 榕树院和河岸 | 到活动室和邻居们准备灯。入夜看竹篾灯、木舞台和太阳花。错过相聚还能再约，错过烟花能去找岩伯听他讲。 |

游戏日历从 7 月 4 日开始。第 4 天许愿夜，第 11 天蔬菜品评会。第 17 天是 7 月 20 日的榕下夜市，第 24 天是 7 月 27 日的榕湾河烟花夜。主线结束后仍可继续生活，第 43 天有桥头河灯夜，第 76 天有月下茶会。这些日期用于游戏叙事。开场旁白跟随“角色语音”设置，新配置默认关闭，想听可在标题页先调高。

### 旋转查看组合树

[打开离线模型](../../evidence/yunnan_20261227/tree.html)可切换整树、旧树、隐藏树冠和支柱近景。八组开关分别控制原干、落地支柱、板根和横枝、气生根、两组叶片、根床、长椅。使用工程里的 T05、Y01 和 A12 实际网格，按场景旋转和椅距装配。浏览器独立打光，不模拟游戏里的苔藓绒层、风和树皮着色器。请用旁边的实拍判断游戏效果。

在已拉取 LFS 的仓库内执行 `python3 art/tools/rongwan/inspect_tree.py evidence/yunnan_20261227/tree.html` 可以重新生成这个单文件页面。依赖的 Three.js 和许可都来自仓库内的素材库，打开时无需联网。

### 最后一轮树下测量

- 保留 T05 树心，在其局部原点叠加 Y01。新增模型包围盒约宽 18.34 米、高 9.35 米、深 16.65 米。西侧板根往里收 15.5 厘米，给椅侧通道留出空间。树下种植面约 4.39 × 4.56 米，接石板处降低，不占座椅。
- 相机沿实木外缘阻挡。原件 16000 面，加上按新的板根和高枝重算的 3998 面，合计 19998 面。与同一组真实树皮比较，24 条射线均命中，最大偏差 0.0501 米。叶片和须根不会拨动镜头。
- 人物另算。取两个模型离地 0 至 0.74 米的实木截面，生成 19 边、0.70 米高的根部碰撞体，给三根支柱补单独的圆柱。抽查支柱躯干高度的 19555 个顶点。用玩家实际胶囊体在回话点、左右长椅的三条接近路线上共测 33 处，全部畅通。
- 早晨移茶盘这一路也曾失败。压到苗台的是第 14 号芭蕉。将中心从 (13.5, 17.9) 移到 (16.15, 19.25)，缩放从 1.31 降到 0.98，保留托盘原来的净空要求。
- 连续运行全部测试时发现上一档摆放的家具和室内光照会影响下一档。榕湾专项开始前重建摆放，切到户外日光。结束时恢复原存档、房间、地区和光照。回信、长椅和庭院灯在独立测试与连续测试中分别复查。

### 素材和证据

- [插画提示词](../../art/manifests/prompts/yunnan/)和[图片清单](../../art/manifests/images_codex.json)中 `series=rongwan` 共 34 个文件，来自 21 次图像生成。标题、七幅故事画、七人各两种表情、四件旧物、三幅活动画、拼图和两种图标输出均已接入工程。
- [模型登记](../../art/manifests/models_rongwan.json)含生成记录、尺寸、来源、脚本和文件摘要。九件新增模型为 Y01 榕树、Y02 芭蕉、Y03 木楼、Y04 信箱、Y05 避雨亭、Y06 舞台、Y07 篾灯、Y08 太阳花、Y09 庭院灯。全库共 303 件 GLB。原街区的道路、店铺主体、部分房屋和人物骨架继续使用。三处旧招牌在实例中隐藏，保留原模型以免破坏旧工程引用。
- 按新对白从五人声线生成 121 段，撤下 119 段失效语音，现有 438 段。用 MLX Audio 生成普通话对白，按角色和原句定位文件。全量解码、长度、文件名和转写记录都已核对。机器回听不能替代母语者对口音和自然度的判断。沿用已有配乐。
- [本机图集](../../evidence/yunnan_20261227/index.html)收录同机位对照、独白试听、换装和夜市。原始照片、报告和临时检验记录位于本地忽略目录，仓库里保留工程、脚本和制作记录。看剧情与条件时请对照[故事手册](LORE.md)，其中十三件旧物按游戏数据登记。

## 07　复现

只试玩时，按仓库说明拉取 Git LFS，导入游戏即可。下列命令在仓库根目录执行。资源核对需要 Python 的 numpy、scipy、pillow 和 soundfile。第一条仅使用标准库。

```bash
python3 tools/check_rongwan.py
python3 tools/check_rongwan.py --assets
python3 tools/check_project.py
export HARUMACHI_SAVE_DIR="$(mktemp -d)"
./tools/godot --headless --audio-driver Dummy --path game --import
./tools/godot --headless --audio-driver Dummy --path game res://scenes/tests.tscn -- --only=rongwan --out="$HARUMACHI_SAVE_DIR/rongwan.json"
./tools/godot --headless --audio-driver Dummy --path game res://scenes/tests.tscn -- --only=tree-locomotion --out="$HARUMACHI_SAVE_DIR/tree.json"
```

仅在更改源模型时重建。下列命令会写入 GLB 和模型登记，在干净的开发副本运行。需要 Blender 5.2、trimesh 和 fast-simplification。将上方两个 Hyper3D 任务导出的原始 GLB 和来源记录放到本地 `art/models/raw/Y01_hyper3d/` 与 `art/models/raw/Y02_hyper3d/`，文件名分别为 `raw.glb` 与 `source.json`。按模型清单的 `raw_sha256` 核对，来源记录是相应的 `rodin` 对象。导出前保留 T05。角色裁片从变更前原件生成，不能重复套到已染色的模型上。

```bash
set -e
base="$(mktemp -d)"
for role in sora mio ren haru kazuko tanaka aoi; do
  f="game/assets/models/CH_$role.glb"
  git cat-file --filters "8e28788:$f" > "$base/CH_$role.glb"
done
python3 art/tools/rongwan/tailor.py "$base"
blender -b --factory-startup --python-exit-code 1 -P art/tools/rongwan/banyan.py
blender -b --factory-startup --python-exit-code 1 -P art/tools/rongwan/houses.py
python3 art/tools/rongwan/camera.py
blender -b --factory-startup --python-exit-code 1 -P art/tools/level_check.py
python3 -c 'from pathlib import Path; import json; p=Path("game/assets/models/_stats/_level.json"); p.write_text(json.dumps(json.loads(p.read_text()), sort_keys=True, indent=2)+"\n")'
python3 art/tools/model_audit.py game/assets/models game/assets/models/_stats/_audit.json --contracts art/models/model_quality_contracts.json
python3 art/tools/rongwan/catalog.py
```

重建后重新导入。完整测试请退出其它游戏进程，换一个独立存档目录。保留控制台日志，检查返回值、报告以及脚本和着色器报错。独立的榕湾专项包括六项额外的裙摆测量，与全量有重叠。

```bash
export HARUMACHI_SAVE_DIR="$(mktemp -d)"
timeout 3600 ./tools/godot --headless --audio-driver Dummy --path game res://scenes/tests.tscn -- --out="$HARUMACHI_SAVE_DIR/all.json"
```

### 用正常标题页走到第二天

[开局检查](../../tools/check_rongwan_arrival.gd)在源工程里触发「新的一天」和第一个空位的按钮。六个位置中只要有一个被占用就停止。等候序章逐幅播放，安顿回家时自动阅读四句对白。核对第二天钥匙和便笺各一份、时钟前进、控制归还。菜单、空位、第一晚、次日和自由活动各留一张图。需要可渲染的显示环境。

```bash
mkdir -p evidence
folder="$(mktemp -d "$PWD/evidence/ordinary-XXXXXX")"
HARUMACHI_SAVE_DIR="$folder" timeout 270 ./tools/godot --path game --audio-driver Dummy --resolution 1280x720 --script "$PWD/tools/check_rongwan_arrival.gd" -- --ordinary-report="$folder/input.jsonl" > "$folder/play.log" 2>&1
grep -E 'CAPTURE |PANELS |NORMAL MORNING ' "$folder/play.log"
```

### 从解压的应用复拍

在本机已有显示器上运行，三个过程分别留存档、日志和截图。命令中的参数在双横线之后传给游戏。第一组只播放序章，第二组只拍场景。第三组从正常标题页进入，需要自己选择空位和推进对话，观察器只读游戏状态与游戏窗口内的按键。关闭游戏后保存记录。三组都关闭测试进程的音频输出。

```bash
set -e
run="$(mktemp -d)"
ditto -x -k builds/HareMachi.zip "$run/unpacked"
bundle="$run/unpacked/榕下等你.app"
app="$bundle/Contents/MacOS/$(plutil -extract CFBundleExecutable raw "$bundle/Contents/Info.plist")"
shots="identity_home_day,rongwan_old_home,rongwan_mail,house_bedroom,house_living,house_kitchen,house_wide,house_night,rongwan_store,rongwan_hall,rongwan_post,identity_street_day,rongwan_shelter,rongwan_path_lamp,roster_wave,roster_dance,rongwan_green,rongwan_banyan,plaza_tree_front,plaza_tree_root,hero_under_tree,detail_bus_stop,detail_bus_front,plaza_overview,plaza_tree_dusk,rongwan_sunflowers,rongwan_market"
HARUMACHI_SAVE_DIR="$run/intro" "$app" --audio-driver Dummy --resolution 1280x720 -- --prologue-only --arrival-review > "$run/intro.log" 2>&1
HARUMACHI_SAVE_DIR="$run/views" "$app" --audio-driver Dummy --resolution 1280x720 -- --shots="$run/shots" --views="$shots" --clean=1 > "$run/views.log" 2>&1
HARUMACHI_SAVE_DIR="$run/player" "$app" --audio-driver Dummy --resolution 1280x720 -- --ordinary-report="$run/normal.jsonl" > "$run/normal.log" 2>&1
printf '%s\n' "$run"
```

默认新档的“角色语音”为零，序章用默读时间。单独检查带配音的版本时，先给另一个全新的隔离目录写入音量。游戏首次启动会导入这份设置。静音驱动仍可验证音频资源和画面的计时。

```bash
mkdir "$run/voiced"
printf '%s\n' '{"vol_voice":0.8}' > "$run/voiced/settings.json"
HARUMACHI_SAVE_DIR="$run/voiced" "$app" --audio-driver Dummy --resolution 1280x720 -- --prologue-only --arrival-review > "$run/voiced.log" 2>&1
grep ARRIVAL_VOICE "$run/intro.log" "$run/voiced.log"
```

再做整包演示时，使用同一解压目录里的程序和另一个空存档。演示有自动阅读、预先选择、游戏时钟暂停和剧情切镜。开场走了从车站回家的兼容路径。查完画面和报告，保存证据，单独移除上一步临时解压出的应用。

```bash
HARUMACHI_SAVE_DIR="$run/auto" timeout 3300 "$app" --audio-driver Dummy --resolution 1280x720 -- --graphics-benchmark --autoplay --autoplay-report="$run/summer.json" --shots-dir="$run/summer-shots" > "$run/summer.log" 2>&1
```

## 08　首个解压包里被枝叶挡住的两块地

第一版通过 2918 项全量，解压后自动演示也能把桌椅摆进去。但在第 3 张演示截图中，俯视镜头拍到的几乎全是树叶。新叶片把两件东西的落点都盖住了。背包已空时界面还写着“可以放在这里”。这份候选包没有交付。

1. 在原实现上先复现三处问题。给整棵大树的高处网格使用单独的渲染层，只有布置镜头排除这一层。用同一批真实网格做一棵俯视小树，只在摆放期间显示。它没有碰撞或额外的投影，最大投影半径 2.21 米，在 2.40 米的根部禁摆圈内。原土面留在原地。石板高出 6.5 厘米，网格抬到 8.5 厘米。放下最后一件家具时改为显示结束布置的按键。
2. 在夜市南侧换一片地复拍。第 16、17、18 号芭蕉的五个模型伸进画面下沿。移到南墙外，按俯视镜头逐点投影复测，覆盖格子的芭蕉为零。退出布置时直接切回原镜头，树冠和根部碰撞保持原位。改前、改后、空背包及恢复视角见本机图集。
3. 新增五项布置回归，独立榕湾专项共 38 项。另测树下回话存读档和夜市选择。用事先准备的剧情进度，分别检查回过树下与直接赴约两种情况，每种各选三次。只有回过树下、又选“如果我那时回来了，就在树下见。”时，林川才接上奶奶信里那绺根的话。这组定点演示与从新存档开始的整包路线分开记录。

## 09　解压后又过了一遍夏天

在 Apple M5 Max 上用 Godot 4.8-dev7 (official) 检查。普通开局、自动演示和定点剧情各有自己的存档。电脑锁屏后无法继续操作窗口，普通开局改用源工程测试，触发菜单和空位按钮的 pressed 信号，完整播放四幅画，自动阅读安顿时的对白。此项没有在解压应用内手动点击。复查时在本机的 `evidence/yunnan_20261227/` 找下面这些文件。

| 检查 | 结果 | 记录 |
| --- | --- | --- |
| 源工程全量 | 2923 项通过，0 项失败。含 32 项榕湾和 16 项开场安顿 | [全量报告](../../evidence/yunnan_20261227/full4.json) |
| 独立复测 | 榕湾 38 项含额外六项裙摆检查。树下通行与镜头 18 项。与全量有重叠 | [榕湾](../../evidence/yunnan_20261227/retake-rongwan.json)、[树下通行](../../evidence/yunnan_20261227/final-tree-locomotion.json) |
| 返乡 | 默认关闭角色语音和单独开启时各取标题与四段序章。关闭时四句计时为 0，开启后四句时长与音频相符。另用源工程的正常标题和存档按钮，从「新的一天」进入空位，走到第二天。Q00 完成，钥匙和便笺各一份，控制解锁，时钟继续走 | [开场实测](../../evidence/yunnan_20261227/normal-entry.json) |
| 整个夏天 | 解压应用从空存档开始，211 项通过，退出码 0。测试程序没有传送玩家。第 24 天完成烟花和回家留便笺，Q05 与 Q15 都结束 | [演示报告](../../evidence/yunnan_20261227/summer.json) |
| 实拍 | 桌面包 27 张画面逐张解码，内容和拍摄时间各不相同。22 张有递增的帧号，5 张室内画面在等 40 帧后单独拍摄，不记录帧号。另有 9 张自动演示画面。旧照和承诺的分支则在源工程定点走完 | [机位与帧号](../../evidence/yunnan_20261227/packaged/manifest.json)、[截图摘要](../../evidence/yunnan_20261227/shot-qa.json)、[回话分支](../../evidence/yunnan_20261227/save-letters/results.json) |
| 资源 | PCK 目录有 5059 项。找到本次 16 件模型、34 个图像文件、现用的 438 段配音和两份树根碰撞资源。撤下的 119 段旧配音没有被打进新包 | [包内清点](../../evidence/yunnan_20261227/pack-files.json) |
| 存档 | 两次校验原存档目录下 92 个数据库、保存文件及照片，文件清单和内容摘要均相同 | [交付摘要](../../evidence/yunnan_20261227/delivery.json) |

[本机图集](../../evidence/yunnan_20261227/index.html)可以切换九组同机位新旧画面、四个站姿方向和两套表情，每张头像都能和旧版相邻比较。四段返乡独白可单独播放。电脑和窄屏两种宽度都测了本机链接、图片放大、拖杆、表情、站姿和音频开始播放。模型页可单独开，使用项目网格，页面离线可用。

### 桌面文件与范围

- `builds/HareMachi.zip`，2693496171 字节。解压后为 `榕下等你.app`，原生和备用图标共十项通过，已在 Finder 看到绿色信箱。ZIP 完整性和本机临时签名校验通过。未做 Apple 公证。SHA-256 为 `97eb3f5bff663999c3f274a4b1e939f8a1c247d75b23e22976362b245865aa82`。
- 可执行文件含 arm64 和 x86_64，此次实机为 arm64。衣物加速扩展仅含 arm64，另有脚本回退路径。Intel 未实机测试。官网、网页试玩和独立桌面伴侣仍保留此前版本。两份 Hyper3D 任务能核对到原件和任务页面，没有取得结算明细。
- 单独跑的夏季演示用自动对白、暂停时钟和预先选择，保留剧情切镜，也检查真实移动、碰撞、互动和存读档。记录的 780.1 秒只用于重复测试。普通玩家的时长、两条完整路线的体验和当地读者的文化审阅仍待实测。
- 全量与实机未发现脚本或着色器编译错误。无画面模式下有空材质诊断，故意损坏数据库和阻止保存照片的用例也会写报错。导出时编辑器找不到 Adaptive 主题。夏季演示结束时引擎仍报告未释放的资源。此前 12 月 13 日的演示也有同类退出日志，本次没有消除。
