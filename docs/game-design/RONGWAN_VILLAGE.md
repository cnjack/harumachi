# 榕湾的竹街与节日

## 调研笔记 · 2026 年 12 月 27 日

榕湾是云南德宏的虚构村寨。参考[瑞丽大等喊村](https://www.ynich.cn/item/77.html)的干栏民居。把楼板架在柱上，下层留出阴凉的工作空间，上层用竹篾围合，檐下可以晒衣、坐人。主街的小铺有玻璃橱窗、电灯和卷帘，保留今天的生活。模型中的织带、配色和屋脊构件是游戏原创。

[中国非物质文化遗产网记录的德宏泼水节](https://www.ihchina.cn/art/detail/id/14944.html)在清明之后。可对照[瑞丽 2026 年四月活动报道](https://www.edehong.com/shiqu/ruili/2026/0415/251040.html)。游戏从七月开始，所以让玩家通过村活动室的相册回到四月体验泼水祝福。篝火节是榕湾邻里为夏夜编排的活动。角色动作经过游戏化设计，不宣称还原特定仪轨或传统舞谱。

## 分步记录

1. 在原版主街白天、邮局、小卖部、活动室和全员招手镜头核对现状。20 处地块里已有三处 Y03 干栏住宅，另外 17 处仍有旧商铺、住宅或院门。优先改剪影和承重结构。保留路网、店内货架、门和约访坐标。
2. 用原有七张人物立绘各做一张全身正面 A 姿势参考图。玉香留短发和鸡蛋花，短上衣、筒裙、白布鞋，两肩与腰侧留空。林川穿靛蓝开衫，阿松戴包头巾，春婆婆穿青背心，兰姨系砖红围裙，岩伯搭白毛巾，豆豆穿绿背带裤。
3. 先用 Hyper3D Agentic 标准档生成玉香，再用原任务绑定人形骨架。下载 GLB 实测 52 个关节，10 条预置动画写在同一个文件里。Agentic 为这类人物自动选择 high-poly。其他六人逐个独立生成、绑定和取回动作。
4. 将参考图、生成提示、模型原始摘要和成品分别留存。原始任务数据只在本机。验收用同角度回拍、新模型的源动作检查、引擎中的交互与离线包。
5. 逐个检查 Rodin 返回的足底、臂展、骨骼朝向和手指。保留每个人的肤色、服装贴图和手部关节，用 Blender 从原绑定网格减到每人 87,000 个三角面。重排四个主要骨骼权重，重新烘焙动作，对齐走跑的第一个落脚点和循环接缝。
6. 先造主街和巷子里的房子。把 Agentic 生成的木楼拆出瓦面、脊瓦和檐口，在 Blender 中分栋调整跨度、坡高和颜色。按原来的门槛、货架和橱窗开间做柱网、门、推窗、编织墙和晒台。双层的活动室屋顶下给相册留出门廊。谷仓的首个 Agentic 任务失败后，沿用同一张草图在 Rodin Gen-2.5 Medium 做成了茅顶高脚仓。
7. 山墙旁的芭蕉给窄巷留出通道。补上茶饮柜、街角书架、单车棚、工具棚、分类回收箱、农具房顶棚、织幡和双灯柱。把双灯柱上的灯罩拆出来单独实例化。给门口配木雕，调低夜里发光的灯芯，白天看得到竹篾的颜色。移走石板街中间的 15 段白线，沿路缘增加泥土色，接在现有幡杆和灯柱上的三串彩饰都高于 3.15 米。
8. 用同一套村民模型和实物道具搭出两场可操作的节日活动。水盆高度按照双手掬水时的位置调整。水滴取实际手掌的位置起飞，按距离和落点计算弧线。篝火用带颜色的三角面和动态照明。拍鼓与围舞交替，收尾切入每个人自己的预置舞步。
9. 关闭游戏里的修正器复查动作。筒裙下摆反复抬腿时会被两侧小腿拉开，兰姨坐下时围裙上缘也会被大腿扯动。把上缘逐渐过渡到骨盆权重，按连续布面的相邻顶点限制权重突变。再按 22 段动作里最低点的变化，为每只脚选出最多 18 个鞋底点。和水平外沿合在一起，引擎每只脚最多更新 26 个点，启动后不重复遍历整双鞋。
10. 对照上一版与新版的同机位画面，核对正背面、鞋底、八扇橱窗、路口和夜灯。专项测试里先看见 15 段白线、0 串织饰，再测到 0 段白线和 3 串织饰。轻洒水的水滴分批飞出，测试改在出手 1.20 秒时量水滴，同一轮仍在 2.30 秒检查回礼。
11. 玉香穿筒裙走路时，步幅缩短让后脚抬得太晚。换脚那一刻支撑脚曾离地 29.6 毫米，超过原有 26 毫米上限。按两只鞋的蒙皮算前后脚高度差，抬踝后重新求膝盖位置。游戏中八处采样现在为 8.94 到 9.00 毫米。豆豆站着说话时，两踝间距从 19.3 厘米收至 16.2 厘米。再做[修正前后的逐帧对照](../../evidence/rongwan_village_20261227/contact-regression.json)，同一个检查能拦下两个旧文件。玉香全部走路关键帧的支撑脚最大间隙从 29.6 毫米降至 14.7 毫米。
12. 相册加入活动室以后，旧的借物检查还在用第四项退出，结果进了相册。改为按菜单中的「之后再来」选择，额外从社区正门进相册再合上，检查人物、时间和操作权。原生窗口里，一个画面可能跑过多个物理帧。按键检查现在分开等待每次界面事件，并核对连续三次进入活动时的实际交互目标。最后单独跑完整功能回归，再用解压后的游戏检查。
13. 走进室内再查。小卖部、面包店和活动室后门还有成排的短帘，春婆婆家客厅和奶奶家的两扇窗还留着旧村镇的细节。先用六个固定角度记录旧状，再换上三张竹卷帘。用两道绑带系住竹卷，门楣的织边分别用青绿、砖红和靛蓝。补齐两边透光的门缝，做出木板门和铜拉环。第一次把菱纹铺在长方体上时，右边的织纹被截断了。改用完整的贴图坐标，让整条织边落在门楣上。春婆婆家用整张绿边席，保留实木矮桌和柔软的脚步声。
14. 用 ImageGen 分别画了两张窗外景。楼下看[院子和谷仓](../../game/assets/textures/three_places/rongwan_view.png)，奶奶家二楼看[屋顶和河谷](../../game/assets/textures/three_places/rongwan_upper.png)。20 扇楼下窗和 2 扇楼上窗按各自的长宽比裁切，同时保留昼夜和雨天的着色。把屋内的六组对照也补进图集。
15. 从村活动室的木牌旁开始，给真实的游戏输入 18 次按键。第一次按 1 进泼水节，先轻洒，再和另外两位互泼。回街上重新选 2 参加篝火节。录下从木牌到六拍合奏、回到街上的过程。记录每一帧的动作、水滴数、分数和渲染帧号。录制时由游戏自行更新动作和时钟。

16. 首次录制退出时仍有音频在使用。另做两次无界面检查，一次停在门廊，一次完整操作。核对[资源清单](../../evidence/rongwan_village_20261227/recorder-resources.json)，活动结束后多出鼓声和结算提示音。录制脚本改为写完最后一帧后先关闭音频，等播放器释放再退出。重新录制时两次输入和结果一致，原生录制日志没有再报资源未释放。

## 进村以后

从班车站沿石板路往东走，村活动室在右边。找门廊边的「节日相册」，按 **E** 就能选活动。正门没有交任务时，也可以选第四项。翻相册时街上的时间暂停。回去时人物仍在原来的位置，接着做手头的事。

- **四月泼水节**　按 A、D 或方向键选人。按 E 和对方一起掬水，再按 E 轻洒，或按空格泼水。玉香、豆豆和阿松各回一次礼，三人都见过就记一页。
- **七月十九篝火节**　第 16 天有日历和晚七点的提醒，平日也能从相册进入。等光点进入金色范围，按 E 拍鼓，空格围舞。按 A 可以放慢。六拍顺序为鼓、鼓、步、鼓、步、步。按早了等下一拍，不用从头来。最后大家一起跳。
- **重玩和退出**　结束后按 R 再玩，按 E 回竹街。随时按 Esc 中止。已完成的次数、回礼人和最佳正中拍数随正常存档保存，旧档不需要转换。原有六场日历活动和七月二十的榕下夜市照常进行。两页相册没有新增主线门槛。

[新旧对照和实拍](../../evidence/rongwan_village_20261227/index.html)　·　[七人动作册](../../evidence/rongwan_village_20261227/cast.html)　·　[两场节日实录](../../evidence/rongwan_village_20261227/festivals.mp4)　·　[17 秒模型预览](../../evidence/rongwan_village_20261227/rongwan.mp4)　·　[故事、班车和组合榕树](YUNNAN.md)

## 角色、房子和道具的来源

本轮有 21 个完成的 Hyper3D 任务。下表链接需要有访问权限的账号。每个角色各有一次 Agentic 建模和一次以该人物为输入的 Humanoid 绑定。原始下载包和上传参数留在本机。[模型清单](../../art/manifests/models_village.json)列出任务、参考图、每份源文件和成品的摘要。[图像清单](../../art/manifests/images_codex.json)登记了七张人物和三张建筑参考图。

| 居民 | 身高 | 人物 | 骨架和动作 | 舞步预置 |
| --- | ---: | --- | --- | --- |
| 玉香 | 158 cm | [建模](https://hyper3d.ai/workspace/rodin/32bce1ab-812d-4c9f-adec-949a36018313) | [绑定](https://hyper3d.ai/workspace/rodin/a31d7dd1-2931-4ea6-959b-0a5f015cc4e1) | `human_000009` |
| 林川 | 162 cm | [建模](https://hyper3d.ai/workspace/rodin/002a9b2a-29cc-4576-af0d-8bd7eb54da76) | [绑定](https://hyper3d.ai/workspace/rodin/92b7a808-c256-4e21-9a86-beb5796ba9bf) | `human_000009` |
| 阿松 | 176 cm | [建模](https://hyper3d.ai/workspace/rodin/6c397014-b371-4b16-a2f8-10abc099e041) | [绑定](https://hyper3d.ai/workspace/rodin/95096601-2d03-41c0-b198-409be384e56b) | `human_000114` |
| 春婆婆 | 152 cm | [建模](https://hyper3d.ai/workspace/rodin/40a3e5a9-5a3f-4729-ab13-9469bdd45339) | [绑定](https://hyper3d.ai/workspace/rodin/5a0b42fc-9557-4af6-b7ba-f70616ee6bc4) | `human_000114` |
| 兰姨 | 156 cm | [建模](https://hyper3d.ai/workspace/rodin/0ae51a87-006d-43ca-bde0-d0bcfad69d38) | [绑定](https://hyper3d.ai/workspace/rodin/c8dcfb01-cc9b-4d80-a53a-650c7f48bf2a) | `human_000066` |
| 岩伯 | 160 cm | [建模](https://hyper3d.ai/workspace/rodin/cba156fb-9779-4028-9bd9-a985d5203708) | [绑定](https://hyper3d.ai/workspace/rodin/2561ae43-665d-49a4-81d1-5d885592c6df) | `human_000009` |
| 豆豆 | 130 cm | [建模](https://hyper3d.ai/workspace/rodin/08183bea-6acb-4c5b-9907-8ff1e7b5151a) | [绑定](https://hyper3d.ai/workspace/rodin/552f8698-421f-4e03-bc47-bc3a54080e29) | `human_000066` |

每人各有 52 个关节、10 条经调整的预置动作和 12 条编排动作。预置片段包括站、走、跑、坐、跳舞、投掷等，各角色的选取有差异。日常动作是招手、鞠躬、说话、环顾、伸展、欢呼和照料。节日动作是掬水、轻洒、泼水、击鼓和围舞。玉香的鸡蛋花随头骨移动。她的网格和贴图里没有挎包或肩带。

| 原件 | 制作方式 | 游戏中的用途 |
| --- | --- | --- |
| [院门](https://hyper3d.ai/workspace/rodin/cd4fb26f-f7a4-43d7-bb36-224d79f16548) | Agentic | 东巷的编竹院门和草顶 |
| [竹楼](https://hyper3d.ai/workspace/rodin/c89d79ca-642e-4bd7-921a-7054a804bb4e) | Agentic | 巷口的整栋竹楼，另拆出屋顶给十款街屋配檐口 |
| [谷仓](https://hyper3d.ai/workspace/rodin/485161f6-6f04-4a00-b29a-982417821ebf) | Gen-2.5 Medium | 重新调整挑高、朝向和落脚处，放在三处地块 |
| [水盆](https://hyper3d.ai/workspace/rodin/3479f04b-5490-4471-8085-98adb8dff55b) | Gen-2.5 Medium | 泼水节的水盆和水面 |
| [象脚鼓](https://hyper3d.ai/workspace/rodin/4ceaec77-12f9-4b95-adc3-dd9e77dcbbaa) | Gen-2.5 Medium | 篝火旁的鼓，按林川的手掌高度定位 |
| [灯罩](https://hyper3d.ai/workspace/rodin/51b3c5c8-99a7-4c45-87b5-4d1325d97e10) | Gen-2.5 Medium | 沿街檐灯和双灯柱上的编竹灯罩 |
| [孔雀木雕](https://hyper3d.ai/workspace/rodin/8b336be4-2319-45f3-9b13-9d62f4fa3661) | Gen-2.5 Medium | 村活动室门廊两侧的雕件 |

| 位置 | 变化 |
| --- | --- |
| 竹街北排 | 小卖部、面包店、花坊、杂货铺、邮局、长廊住宅、谷仓、架空竹楼 |
| 竹街南排 | 小阅览室和村活动室 |
| 东巷和南段 | 院门、老照片里的木楼，三处带晒台的住宅和两处谷仓。保留上一版的奶奶家及另两处干栏住宅 |
| 仍在使用的设施 | 以原服务编号连接门、约访、招牌、橱窗和物品。小卖部沿用两张原货台的蔬果，屋体由新模型承担。室内房间和大部分家具沿用原来的布置 |

由此在 20 个地块中的 17 处换上 13 款新建筑。另有七个人物、四件独立道具和八件沿街设施，共 32 个新增 GLB。模型和入口的对应关系见 [Layout](../../game/scripts/world/layout.gd)，夜灯、相册牌和织饰见 [Rongwan](../../game/scripts/world/rongwan.gd)。游戏工程保留上一版的素材用于复查。桌面版导出时排除旧角色及旧店屋资源。

## 复查与再制作

本机证据在 `evidence/rongwan_village_20261227/`。以下命令从仓库根目录运行。拉取 Git LFS 后可以用现有文件启动和检查游戏，不需要重新提交生成任务。模型预览页使用已有的 Three.js 和许可。源动作测量用装有 NumPy 和 SciPy 的 Python。先用另一个目录保存新的报告，避免覆盖上次交付的实拍。

```sh
out="$(mktemp -d /tmp/rongwan-review-XXXXXX)"
export HARUMACHI_SAVE_DIR="$out/save"
python3 tools/check_village.py
python3 art/tools/rongwan/check_motion.py --out "$out/motion.json"
python3 art/tools/rongwan/inspect_cast.py "$out/cast.html"
timeout 650 ./tools/godot --headless --audio-driver Dummy --path game --import
timeout 600 ./tools/godot --headless --audio-driver Dummy --path game res://scenes/tests.tscn -- --only=village --out="$out/village.json"
timeout 760 ./tools/godot --audio-driver Dummy --resolution 1280x720 --path game -- --shots="$out/shots" --clean=1 --views=identity_street_day,village_south,village_hall,village_album,village_store_inside,village_bakery_inside,village_hall_inside,village_haru_mat,village_window_low,village_window_high,village_night,roster_wave,album_water,album_gift,album_return,album_drum,album_fire,album_steps,album_dance
HARUMACHI_SAVE_DIR="$out/full-save" timeout 3600 ./tools/godot --headless --audio-driver Dummy --path game res://scenes/tests.tscn -- --out="$out/full.json"
```

当前七人跑日常、座位、落脚、摆臂、手势和节日测试。早期的分层衣面、独立修形键和布料求解器只适用于当时的模型。对应测试通过 `wardrobe_fixture.gd` 临时装载旧模型，结束后恢复新角色。新人物是单个连续着色表面，使用源姿势采样、接地点和受拉网格边测量。两套衣装指标不能互相替代。

只有要改源资产时才做下一步。需要 Blender 5.2、本机 `art/models/raw/rongwan_village/` 下的参考图、各任务原件和本机记录。七个人各用自己 `-rig` 目录里的 `base_basic_pbr.glb`，不可拿旧人物的骨架补缺。把 Blender 可执行文件放入 PATH，在上方同一个终端里运行。

```sh
set -- mio sora ren haru kazuko tanaka aoi
blender -b --factory-startup --python-exit-code 4 -P art/tools/rongwan/reduce_cast.py -- "$@"
python3 art/tools/rongwan/cast.py "$@"
blender -b --factory-startup --python-exit-code 4 -P art/tools/rongwan/rodin_parts.py -- gate stilt granary bowl drum finial shade
blender -b --factory-startup --python-exit-code 4 -P art/tools/rongwan/street.py --
blender -b --factory-startup --python-exit-code 4 -P art/tools/rongwan/lane.py --
blender -b --factory-startup --python-exit-code 4 -P art/tools/window_aperture_check.py -- game/assets/models game/assets/models/_stats/_village_aperture.json --village
blender -b --factory-startup --python-exit-code 4 -P art/tools/level_check.py -- --rest-pose "$out/level.json" game/assets/models/RV_*.glb
python3 art/tools/model_audit.py game/assets/models "$out/audit.json" --contracts art/models/model_quality_contracts.json
python3 art/tools/rongwan/village_catalog.py --survey "$out/level.json" "$out/audit.json"
```

重新生成后检查 `.glb.import` 的 120 帧采样和动画优化设置，重复前一组导入、测量、实拍和回归步骤。开头脚本、人物立绘和配音沿用[上一轮](YUNNAN.md)，人物三维模型以这里的 `RV_` 文件为准。

## 交付复核 · 2026 年 12 月 27 日

在 Apple M5 Max 上运行 Godot 4.8-dev7 (official)。以下专项有重叠，数量不能相加。游戏未报脚本错误或着色器编译错误，功能断言均通过。无界面测试使用临时目录，特意构造坏库和写入失败以检查恢复流程。空渲染器在释放材质时也会记录诊断。完整日志保留在本机。

[桌面包截图](../../evidence/rongwan_village_20261227/packaged-diagnostics.json)结束时，Godot 报告一项粒子着色器和一个渲染资源句柄未释放。两条报错都在上次桌面包的同类检查里出现过。本次[夏季演示日志对照](../../evidence/rongwan_village_20261227/summer-diagnostics.json)也逐条保留了退出信息。此问题仍存在。

| 检查范围 | 结果 |
| --- | --- |
| [源动作](../../evidence/rongwan_village_20261227/motion.json) | 直接读取七个 GLB，检查 154 段动作的 19,154 个采样姿势。每段另取九个时刻对完整网格测受拉边。鞋底探针和全鞋加权顶点的最大差值为 1.56 毫米 |
| [门窗](../../evidence/rongwan_village_20261227/display7.json) | 五家店共八扇窗。每窗 117 条射线从窗外向内测量，全部留出至少 0.75 米净深。实物货架、糕点、花和黄瓜筐在位 |
| [相册交互](../../evidence/rongwan_village_20261227/native-village.json) | 无界面和原生渲染各 56 项。向实际场景注入按键，自动选菜单，用可控计时测动作和水滴，检查六拍、提前按键、重玩、中途退出和数据库重读 |
| [全量](../../evidence/rongwan_village_20261227/full4.json) | 单独运行 2979 项通过，0 项失败，含相册与街景 56 项。另有 [38 项榕湾复查](../../evidence/rongwan_village_20261227/rongwan7.json)，其中 6 项复查旧裙面 |
| [解压应用](../../evidence/rongwan_village_20261227/summer.json) | 从空存档走到第 24 天，211 项通过，自动行走全程没有传送玩家，Q05 和 Q15 完成，退出码 0 |
| [实拍](../../evidence/rongwan_village_20261227/shot-qa.json) | 51 张原生机位，帧号、内容和写入时间逐张核对，另有 9 张夏季演示画面。包括六组人物与街屋、六组室内同机位比较。相册镜头在指定动作时刻取景 |
| [包内清单](../../evidence/rongwan_village_20261227/pack-files.json) | 4976 个资源条目。32 个新场景和前一版的 9 件榕湾环境模型在包内。查到 34 份原故事美术、两张新窗景和 438 段配音。撤下的街屋和七人旧模型未打包。仍有 24 份旧资源的统计 JSON |
| [节日实录](../../evidence/rongwan_village_20261227/festivals.mp4) | 在同一版 Godot 工程中用 18 次[按键](../../evidence/rongwan_village_20261227/festival-video.json)完成两页，三人回礼，六拍正中，结束后恢复操作。记录的是每秒 24 帧的连续 1070 帧，无声。测试存档从木牌旁开始 |
| [模型预览](../../evidence/rongwan_village_20261227/rongwan.mp4) | 用 Blender 直接读取本次交付的模型和骨骼动作。另搭场景拍摄背面与侧面行走、招手、跳起、交谈、击鼓、围舞和预置舞步。共 404 帧，24 帧每秒，无声。与游戏内实拍分开核对 |
| [本机预览](../../evidence/rongwan_village_20261227/studio-check.json) | 动作册在桌面与窄屏尺寸检查角色切换、背面、骨骼、暂停、进度与环看。逐项点击 154 个动作选项。图集也在两种尺寸下检查本机链接、放大和拖动 |
| [原存档与交付](../../evidence/rongwan_village_20261227/delivery.json) | 原目录的 92 个数据库、保存文件和照片摘要一致。新包通过解压、双架构、图标和本地签名验证后才替换旧包 |

桌面包为 `builds/HareMachi.zip`，共 1,586,294,652 字节。SHA-256 为 `c97df3e79d0166101d750aa98627e222cc4bceceb8aedd656dd9e74190fe7883`。临时解压目录已清理。网页版、官网和独立桌面伴侣沿用上次版本。

这轮验证使用 Apple Silicon。没有在 Intel 机器上运行，也没有进行苹果公证、当地居民审阅或普通玩家长时间试玩。动作册呈现源文件的骨骼动画，正式游戏另外处理动态地形、切换、交互水滴、火光和场景道具。
