# 模型、工程与交付流程

[沿途近景](ROADSIDE.md)列出 47 个 Hyper3D 任务与 45 个游戏成品的对应关系。运行 `python3 tools/check_roadside.py` 核验任务编号、GLB 摘要、面数和贴图。原件留在本机，导入与装配脚本在 `art/tools/roadside/`。用独立存档运行 `--only=roadside`，再用 `--only=mountain --climb` 实走复核。

[云岭山路](CLOUD_TRAIL.md)说明六张参考图、Hyper3D 的 21 个单体与四次绑定、自制部件和游戏内装配。源文件在 `art/tools/mountain/`，运行 `python3 tools/check_mountain.py` 核验任务、骨架、面数与摘要。

山寺、指路牌和墙段的后续改造见[云岭山路](CLOUD_TRAIL.md)。上一版 36 个 Hyper3D 原件装配为 42 个可用文件。运行 `python3 tools/check_cloud_craft.py` 核验生成任务、内嵌来源、贴图和箭头朝向。行走姿态由 `art/tools/cloud_craft/check_walk.py` 检查。

## 榕湾寨（2026-12-27）

[新人物和竹街](RONGWAN_VILLAGE.md)列出完整命令。七人用独立的 Hyper3D Agentic 模型和 Humanoid 绑定，成品为 `RV_*.glb`。先跑 `python3 tools/check_village.py` 核对 20 处地块、绑定、预置动作、参考图和模型摘要，再用 `python3 art/tools/rongwan/check_motion.py` 离线测七人的源姿势和衣摆。用 `python3 art/tools/rongwan/inspect_cast.py /tmp/cast.html` 生成单文件动作册。

Godot 的 `--only=village` 共 56 项，检查场景、相册、回礼、六拍、退出与存档。新人物按实际网格测走跑、坐姿和手势。旧模型单独服务于早期布料求解器及旧服装回归，不参与街上演出。桌面导出排除这批旧人物和街屋。

[制作记录与复现命令](YUNNAN.md)列出人物原件、两份 Hyper3D 原稿、Blender 组合件、镜头碰撞、地面检查、配音与图标。已提交的模型与贴图可直接拉取 LFS 后导入。只有重做模型才需要原稿。

`python3 tools/check_rongwan.py` 扫描游戏台词、界面和序章引用。带 `--assets` 还会解码配音、检查图像及模型摘要。Godot 的 `--only=rongwan` 运行 38 项，其中六项使用旧模型复查早期裙摆动作。树干和镜头另用 `--only=tree-locomotion`。两组都使用独立存档。

## 竹楼、跳跃与环境声（2026-12-30）

- `art/tools/rongwan/veranda_fit.py` 的参数是改造前的三件 Hyper3D 建筑所在目录。用 `14cb8a81` 版本已还原 LFS 的 RV_rental、RV_stilt 和 RV_granary。只改顶点和法线，不要对已经改过的建筑再运行一次。重新导入后，用 level_check.py 检查水平，用 `--only=wind-steps` 跑梯段、平台、镜头、跳跃和声音，另用 `--only=dialogue-ui` 检查邻居旁的按键分工。
- `art/tools/rongwan/jump.py` 把 RV_ren 的 jump 按休息姿势转到 RV_sora，写入 `game/assets/motion/sora_jump.tres`。去掉源动作的腾空位移，保留下蹲和收腿。角色落地时转入缓冲帧。校对台阶时让角色沿实物走，检查支撑脚、头顶和平台转角。
- `art/tools/rongwan/soundscape.py` 读取本轮 Sound 原始录音目录里的 9 条立体声 WAV，导出 3 条 Ogg 和 23 条短音效。原音在本机 `evidence/wind_steps_20261230/`。新曲长 82 秒，交给音乐播放器交叉淡化，风和水各自在片段内部接缝。录屏直接取引擎的画面和声音，用 Dummy 驱动让录制进程静音，保持玩家存档和音量设置原样。

## 进村、起跑和田地（2026-12-29）

- 用独立存档跑 `--only=first-steps`，检查开局两畦、锁地拒绝播种、签工单后的稻田、旧档和采摘接触。改过地面探测后复跑 `--only=props`、`--only=public-art` 和 `--only=furniture-hyper3d`。短线段会漏掉小三角面，长线段会损失货架层间精度，现在仅在短线段未命中时重试。
- 林川源动作来自 `art/tools/rongwan/cast.py` 中的 200 号预设，跑步修订号为 5。用 `art/tools/rongwan/check_motion.py` 检查未启用游戏修正的 GLB，再用 `--only=character-gait`、`--only=character-running-arms` 复核实机。分别看起跑、前后摆臂、停步、张望和伸展。
- 用 `RenderingServer.frame_post_draw` 记录从切换主场景到恢复操作的耗时，再记录约 9.4 秒的起跑、停步和第二次起跑。计时进程用 1600 × 900、均衡画质和 60 帧上限。固定 30 帧的录像只看动作。见[同机位对照与帧间隔](../../evidence/first_steps_20261229/index.html)。

## 镜波湖浅滩与村北荷塘（2026-12-29）

- 镜波湖和河道共用连续水面。水面网格向坡内延伸，水线由实际湖床遮挡决定。水下地形与近岸都用 0.5 米网格，`_drawn_terrain_height` 与绘制面使用相同细分规则。改地形时复拍栈桥南侧，检查水下深浅交界是否出现细黑缝。
- `shore_sediment.gdshaderinc` 在真实地形、装饰沙岸和荷塘底面上读取同一张手绘沙纹。A、B 两套地表都要绑定它。水面共用 `lakeside_water_surface.gdshaderinc`，在深度命中处计算水下光纹。荷塘用距塘边的距离表现水色，用实际深度显示鱼苗。稻田保留独立的 `paddy_water.gdshader`。
- 浅湾按组摆放原有 Hyper3D 的 `CC_stone` 和 `CC_grass`，共 181 处岩石、294 簇草。水线染色只作用在湖边批次。避开钓位、鱼漂、抛竿通道和桥面，不增加碰撞体。
- `--only=water-landscape` 共 17 项，`--only=material-water` 共 14 项。另用独立存档从解压应用启动 `--lake-demo`，检查钓台步行、两次收线和存读档。实机检查见[29 秒实机短片](../../evidence/lake_shallows_20261229/lake.mp4) · [17 组同机位对照](../../evidence/lake_shallows_20261229/index.html)。

## 镜波湖、木牌与邻里分食（2026-12-13）

`art/tools/lakeside_carpentry.py` 使用原 MS01 立柱和手绘桥木，生成两种路牌和独立钓台。`art/tools/repair_noticeboard_mount.py` 从原始公告栏重建贴合面。重新导出后跑 `level_check.py` 和带 `art/models/model_quality_contracts.json` 的 `model_audit.py`，更新测量报告后再做 Godot 导入。

`--only=lake-life` 现有 31 项，含荷塘鱼讯。原生检查分别用 `--lake-demo` 和 `--daily-life-demo --qa-fish-share --qa-bakery-sample`。后者用固定位置和渔获复现分食，保留真实选择、动作、存读档与隔天对话。完整命令、截图和性能范围见[实机与回归记录](LAKE_LIFE_20261213.md)。

## 实时神经预览测量（2026-10-26）

`tools/neural_rendering_poc/live_game.gd` 与外部应用 `--live-trial` 同时运行；`run_live.py` 串行采集两场景原生、捕获、512/768 与 30/60 捕获配置，`analyze_live.py` 区分游戏、处理、预览和覆盖窗口。源帧 ID 与非零 Metal 呈现时间配对；零时间戳不以 GPU 完成代替。录屏另跑，不与计时重叠，结果不能称为输入到光子。使用隔离存档、静音和现有显示器，结束后发送 quit 并核对存档摘要。见[方法与覆盖兼容性限制](NEURAL_RENDERING_LIVE_20261026.md)及[工具命令](../../tools/neural_rendering_poc/README.md)。

## 外部神经渲染对照（2026-10-26）

`tools/neural_rendering_poc/` 采集两个原生场景，再通过用户指定 macOS overlay 的未改动渲染器离线处理 PNG。必须隔离存档、静音并使用现有显示器；保留输入、逐帧结果、来源摘要、色彩回写验证与处理耗时。模型和 DLL 不提交；离线处理帧率、原视频播放帧率与游戏实际帧率分别记录。复现见[工具说明](../../tools/neural_rendering_poc/README.md)，本轮结果见[实验记录](NEURAL_RENDERING_POC_20261026.md)。

## 材质与光影实验（2026-10-25）

`python3 tools/material_light_poc.py review` 使用现有屏幕和隔离存档；1/2 全景，3/4 窗框与布篷，5/6 草叶与杉树，左右切时段，空格切模式，Q/E 转镜头，R 复位。`capture` 默认写入 `evidence/bakery_detail_restore_20261025/final/`，保留旧证据时指定新 `--out`。图库默认与第 8 轮比较，并合并 `close/` 近景。建筑恢复检查在实际显示时核对原网格、UV、贴图和颜色运算，不能只在临时还原后证明原资源还存在。生成器默认保留原面包房，旧替换仅在显式 `--experimental-bakery-source` 下重建。见[面包房修复流程](BAKERY_DETAIL_RESTORE_20261025.md)和[植被源模型记录](MATERIAL_SHAPE_ITERATIONS_20261025.md)。

## 跑步、农场与捞金鱼对照（2026-10-25）

该批次完整回归 2861 项，解压包完整演示 211 项通过。`--only=farm-fish-feedback` 共 16 项，覆盖实际农场材质、旧桥装饰后的最终颜色、城镇隔离、道路和小游戏游动。新增断言先在旧版本失败，再验证新版本；现有材质检查同时识别新木材着色器，仍核对原纹理、木件分区和重复覆盖。

`author_crossbody_running_style.py --compact` 只接受明确的 revision3 源，只改 run 六条旋转曲线。导出后同步游戏、素材库、`model_audit.measure()` 和静止 `level_check.py` 实测，不复制旧摘要。最终源为 `art/models/character_run_compact_20261025/exports/`，清单为 `art/manifests/character_run_compact_20261025.json`。原衣物认证保留历史范围，新源失配时继续完整辅助，不补签旧证明。

`tools/feedback_review/README.md` 给出静音、隔离存档、现有屏幕和原生录像命令。对照固定 30 FPS，动态图验证使用均衡档与 `--graphics-benchmark` 避免无焦点窗口的后台限帧；不能由录像推断帧率或发热变化。使用场景同机位、同时段比较，七人分别复拍并检查连续跑动，田中追加四方向四相位。见[证据与限制](RUN_FARM_FISH_20261025.md)。

## 画面与耗电对照（2026-10-24）

该批次完整回归 2845 项、原生检查 18 项与解压应用完整演示 211 项通过。菜单、近景人物和实际包内场景另留原生截图；这些检查不代表用户的长时间体感验收。

`--only=performance-mode` 共 32 项，检查三档、SQLite 设置恢复、室内外光照切换、草叶几何、实际 LOD 切换、相机变焦和拍照即时恢复、人物预算和低帧率物理补算。`scripts/tools/performance_mode_review.gd` 在现有屏幕检查真实菜单、出帧、人物远近/转镜头以及 5 FPS 下的实际物理时钟；全部使用独立 `HARUMACHI_SAVE_DIR` 和 `--audio-driver Dummy`。

`tools/performance/power_compare.py` 使用两份临时冻结工程，向旧版复制同一测量脚本，保留旧版运行时代码；每档新进程，拒绝重叠 Godot 或高负载 Blender/媒体进程。`--raw` 关闭限帧和垂直同步测每帧成本；不带 `--raw` 使用真实档位限帧，`--seconds 90 --views farm,plaza_festival_night` 测持续负载。旧版和新版都输出 2560×1440，不能把新档位较低的 3D 内部分辨率说成画质无损。

CPU 来自进程累计用户与内核 CPU 时间，在 Apple Silicon 上按 `mach_timebase_info` 转换时间单位；100% 代表约一个 CPU 核心。GPU 毫秒/秒仅为 GPU 单帧时间乘实际帧率的工作量估算。拿不到 `powermetrics` 权限时记录瓦数、摄氏度为未测，不能从系统热状态或帧率推算降温。`tools/performance/power_report.py <证据目录>` 生成数据表和真实截图滑动对照。详细参数、结果及局限见[本轮记录](POWER_PROFILES_20261024.md)。

## 车辆细节与深色木材（2026-10-24）

当轮完整回归 2813 项；`--only=vehicle-finish` 5 项，`--only=plaza-timber` 8 项。公交/货车源参数通过 `preserve_source_materials` 与 `VehicleFinish` 保留，只有命名金属部件允许非零金属度；其他模型规则不变。重建后须同步源、游戏、素材库、支撑面与完整模型审计，并复拍轮拱内部、转角、门、灯具和夜间玻璃。两种车辆的源审计、实机性能与本轮桌面交付见[流程与证据](VEHICLE_FINISH_20261024.md)。

## 室外性能优化（2026-10-24）

当轮完整回归 2806 项；`--only=outdoor-render` 共 7 项，按旧源码负例和 126 对完整衣物求解校验。原生库二进制与约束不变；旧平台或缺少方法时继续走原 GDScript。

`tools/performance/run_bench.py` 串行复制临时工程、为每个变体隔离存档并关闭测试声音，拒绝与其他 Godot 重叠。静态采样保留居民活动，走跑预热后记录相同 360 个物理帧；GPU 时间、真实出帧数与 PNG 尺寸一并记录，截图编码放在计时外。现有屏幕会限制超宽窗口，报告按实际像素而非请求尺寸标注。macOS ZIP 已重新导出，解压应用 211 项完整演示通过并原子替换交付包；默认 104 份存档与照片摘要不变，Web 未发布。 见[复现命令与结果](OUTDOOR_PERFORMANCE_20261024.md)。

## 试玩场景修整（2026-10-24）

本轮六个模型的权威源统一在 `art/library/`，导出配置必须放在 `game_assets.json` 的 `assets` 对象内。修改后更新模型统计、真实支撑面和完整模型审计，再进行原生复拍。公交轮胎须按完整轮圈确定轴心，不能只检查已经分出的局部轮胎；海报要同时检查承载面与最终插画材质。当轮全量 2799 项，原生场景复拍及解压应用 211 项完整演示通过，见[本轮流程与交付](SCENE_FEEDBACK_20261024.md)。

`--only=garment-steady-guards` 共 22 项：原认证的真实 revision2 样本保留 19 项保护检查，未获新认证的后续源动画另验 3 项安全回退。样本核对原始导入参数、源摘要和真实导入指纹；不将当前动画补签为旧认证。所有测试资源均在导出包排除，成品 PCK 另作实查。

澪 v17：保留原眼睛注册及中性脸轮廓，`FaceRig.turn` 写入 3×3 小角度源关键形；`MioBindings` 给眼口添加真实脸部遮罩。`--review-performance` 验证 1680 帧情境、45 组表情/视线组合，`verify_web_performance.mjs` 比对 Swift/JS 文字口型；完整接缝仍用 `--review-motion` 与实际可见窗口。`export_mio.py --runtime <独立目录> --inverse-mask-fixture --work <已有工作目录> --reuse-bake` 可导出反向遮罩反例，不覆盖正式源工程。包内五个 exp3 与四个 motion3、physics3 一起分发。详见[表现完善记录](MIO_PERFORMANCE_20261021.md)。下列旧版本流程为历史。

澪 v16 脸部恢复流程：`prepare_face.swift` 从原 `Mio.rig.json` 注册四个原画左右睁闭眼层，不重画或重定眼位；脸型由父级轻微移动和旋转，源脸网格不再作固定下巴的横向扭曲。`review_face.py` 从真实 Core 图批量输出九方向、眨眼和四动作脸部表，并对照原版眼区像素。不能用“参数有变化”证明角色长相正确。见[脸部恢复记录](MIO_FACE_RESTORE_20261021.md)。

澪 v15：`prepare_face.swift` 注册八个透明眼部件 → `MioCubismBake` 写入转头/五官关键形和四动作 → 官方导出器生成 29 参数、34 ArtMesh 的 PSD/CMO3/MOC3。网页需使用 `Idle`（大写 I）自动待机并加载 physics3；手型 ID 曲线必须禁止交叉淡入。完成原生全动作和网页实际播放后，用 `tools/package_web.py` 仅打包 model3 引用的文件。详见[自然度修订与网页验收](MIO_NATURAL_MOTION_20261021.md)。

澪的上下文台词复验：`--review-dialogue <目录>` 在原应用窗口依次发送七条合成消息，不启动系统监控，保存自身主窗口与桌面气泡。`MIO_TEST_CLEF_URL=<地址> swift test --filter DialogueTests.testLiveContextualSentenceSelection` 另验早晚、报时及追问；本地故障使用现有 Postman 模拟，不能代替真实模型。规则与边界见[上下文决策记录](MIO_CONTEXT_DIALOGUE_20261021.md)。

澪统一从 `open_mio_companion.command` 启动原桌面来信，旧预览启动器同样转入该应用。当前四动作；标准导出和构建清理已移除 motion3。复验 5210 帧和 16 组切换，另用 `--smoke-test <目录>` 验证主窗口及桌面角色两处 Cubism 渲染、来信和暂停。详见[应用接入记录](MIO_MAIL_INTEGRATION_20261021.md)。

澪 v14 恢复旧整袖原画的肘部与袖口，保留 v13 肩部源修改。注册后先运行 `native/mio-companion/tools/audit_elbow_artwork.py --output <报告.json>`，再导出 PSD/CMO3 并检查真实 Core 动作及现有屏幕；原图像素一致不替代自然度。流程和边界见[肘部恢复](MIO_ELBOW_RESTORE_20261021.md)。

澪桌面角色 v13 肩部流程：两份新透明源图 → `pack_assets.swift` 上臂注册与袖窿局部合成 → `export_psd.swift` 28 层 PSD → `export_mio.py` 官方 30 ArtMesh CMO3/MOC3。先用 `--review-shoulders` 对照源布局与正式 Core，再跑全动作切换和现有屏幕验收。只检查关节中心不够，必须放大看肩线、腋下、肘部外缘；用户已认可的招手抬起侧保持原位置。详见[肩部修复](MIO_SHOULDER_20261021.md)。

澪 v12 的手臂粗细与动作节奏见 [MIO_ARM_ENERGY_20261021.md](MIO_ARM_ENERGY_20261021.md)。源宽度从 PNG alpha 实测，动作响应通过 30/60 FPS 两种时钟回归；每次重注册后重新导出 PSD/CMO3、图集和标准 motion3，并复拍全部动作及切换。可见窗口目标 60 FPS，独立验收要求平均至少 50 FPS。

澪的肩肘腕源修复与全动作复拍见 [MIO_ARM_NATURALNESS_20261021.md](MIO_ARM_NATURALNESS_20261021.md)。`--review-motion` 输出实际 Core 顶点接合与真实 Metal 图；`audit_arm_connections.py` 检查内部连接带，`check_joint_seams.py` 按注册的皮肤接缝位置检查暗线，并逐项复核放大图。

澪桌面角色的正式 Cubism CLI 导出、Swift Core/Metal 渲染与离线验收见 [MIO_CUBISM_20261021.md](MIO_CUBISM_20261021.md)。入口 `python3 art/tools/live2d/export_mio.py`，使用已安装 Editor，不分发厂商库；`--review-cubism` 不启动监控或网络。

## 澪的 Swift 桌面角色（2026-10-20）

待机源姿势将双臂向内收约 21.8°，手腕垂在胯侧；「放下」按钮沿用 `idle` ID。手势只释放参与动作的手臂偏置，避免招手、托腮时空闲臂仍外张；新增回归检查真实变形后的肩腕距离与动作结束姿态。每次改源动作后重新复拍全组，不能复用前版截图。早期 `harumachi-layer-rig` 格式核对见[历史记录](MIO_REST_AND_FORMAT_20261020.md)，当前运行格式见上方正式 Cubism 流程。

多手型源图在 `art/live2d/mio/pose-parts/`。画面左侧是角色自身右手，不能按源图列名直接绑定；需用真实掌心与手背的拇指像素验证方向。每套手按实际 alpha 轮廓匹配公共前臂的腕宽和中心，每帧只绘制一套源图，经侧掌或握拳中间态几何收放，避免交叉淡化双手影。纹理上传前预乘 RGBA，再进行线性过滤与 source-over 混合；仅修改混合系数不能消除透明黑边。肩根在身体后面，前臂在前面，裙腰保留绘制的隐藏延伸。`PosePartsTests` 检查真实腕边与拇指，`HandPresentationTests` 检查收放网格，`check_joint_seams.py` 检查真实 Metal 图像中的皮肤连接带暗线。

手臂绑定需从源图量肩帽、肘弯和腕线，弯曲跨度存入 rig；肩帽不能按画布 Y 坐标只旋转一半。`ArmDeformationTests` 用 PNG alpha 筛选真实可见三角形，逐相位及中途切换检查有向面积、伸缩和画幅；负面积代表翻面，关节存在或手掌不出画都不能替代此检查。`preview_motion.swift` 从真实 Metal 序列生成全身、抬落手和前后联系表；PSD 导出与运行时都必须应用 rig 的画布原点。现成 Cubism 模型的多套手臂切换资料见 [MIO_LIVE2D_RESEARCH_20261020.md](MIO_LIVE2D_RESEARCH_20261020.md)。

头身及五官比例从 `native/mio-companion/tools/pack_assets.swift` 的源布局修订，再生成两个 rig、PSD 和应用，不能只在运行时缩放蒙混过去。整体头部缩放需以颈部为共同锚点应用到全部七个头部图层。`FaceProportionsTests` 约束头部外轮廓占身体宽高、颈部衔接、眼宽占脸宽、嘴型宽高、眼鼻嘴留白及表情切换中心；新增检查先对旧布局运行，保留失败日志。前后原生渲染使用相同时间和视线参数，至少看静态、闭眼与张嘴，并在现有显示器复验应用。

来信界面入口 `open_mio_companion.command`，本地动作预览入口 `preview_mio_motion.command`，源码和工具位于 `native/mio-companion/`。imagegen 参考澪的定稿生成透明部件，当前上臂根部使用 `articulated/upper-sleeves-clean-20261021.png`，肘部和下袖恢复 `articulated/body-arms-atlas.png`，手型及肩腰部件来自 `pose-parts/`。肩、肘、腕及腕部轮廓注册写入 rig；`tools/pack_assets.swift` 输出自有布局，`tools/export_psd.swift` 导出同布局 28 层 RGB/8 PSD。它们不是 Cubism 模型编译器，不能产出 `.moc3`。Swift Package 与系统 Metal 构建，无第三方下载；`.app` 放忽略的 `dist/`，不进游戏 `builds/`。

动作验收用 `--review-motion <目录>` 导出 6514 帧，再运行 `tools/review_motion.py` 和 `tools/check_joint_seams.py`；检查五动作、25 组各 4 秒的中断、自动周期、说话打断、长时钟和视线极值。`MotionPlaybackTests` 检查实际腕速、重播与相反折肘落臂顺序；`--review-motion-window <目录>` 在现有显示器持续渲染并只缓存本程序视图。动作入口不创建系统监控、Inbox 或网络客户端。API 改动另外使用 `tools/test_simulation.sh`；真实 Clef 固定消息已验证，常驻监控外发的授权边界见[桌面角色 README](../../native/mio-companion/README.md)。静音，不创建虚拟屏幕。

## 跑步摆臂源修订（2026-10-19）

2026-10-19 当时的七人源输出为`art/models/character_run_arm_cross_20261019/exports/`，清单为`art/manifests/character_run_arm_cross_20261019.json`。从明确的revision2源运行`author_crossbody_running_style.py`，只重写run六条Arm/ForeArm/Hand旋转曲线，实现前臂斜向对侧上胸、后臂向后外侧，保留手指及其余源数据；工具拒绝重复叠加revision3。用户要求本轮结束测试，现有屏幕28张姿态预览后仅继续编译和必要包检查，完整动态验收未重跑。旧112项/加密衣物检查属于revision2，莲新源摘要未获得零辅助证明。见[参数与结果](RUN_ARM_POSE_20261019.md)。

## 本轮源衣物与跑步修复（2026-10-18）

先关掉游戏修正器核对源模型，能由网格、蒙皮、骨骼、形态键或源动画解决的先写回资产。上一轮七人源输出统一为 `art/models/character_source_cloth_arms_20261018/exports/`，来源和 SHA 登记于 `art/manifests/character_source_cloth_arms_20261018.json`，相同 GLB 同步游戏和素材库。旧 Blender 文件保持历史作者来源，不能直接覆盖本轮源修形。

本轮跑步手臂/手腕/手指由源轨道提供，Natural 按元数据跳过重复处理。澪采用源接触与接缝修形，和子采用固定模型 X/Y、逆蒙皮 XYZ 接触修形，原权重与静止骨架保留。平地鞋底从完整源鞋面修，均匀小路面偏差允许共同 Hips 上移，高差与坡面保留每脚 IK。源导入明确 120fps、和子 240fps，关闭曲线优化和压缩；独立源、实际游戏、原有压力相位均须检查。详细工具和验收见[本轮记录](SOURCE_CLOTH_ARMS_20261018.md)。本会话一律 `--display existing --screen 0`，禁止自动新建虚拟显示器。

## 前次人物修复与有限验收（2026-10-18）

七人跑步摆臂使用`NaturalLocomotionPose`的run分支按各自原曲线收敛上臂俯仰、动态屈肘，并把fore两骨纳入进出跑步淡入。最新手型调整只在前摆收正Hand方向，后摆回源；左右Hand同样纳入过渡，保留手指局部姿态。`--only=character-running-arms`共98项：原56项最终姿态/保护、新21项手轴/隔离/非run保护和21项真实控制器过渡。过渡用实际AP时间比较新增插值残差，原动画本身的残差单列；不能用内部混合时钟作通过依据，也不能把源姿态seek当连续位移。空、澪的12根动态Cloth骨仅按真实元数据与活跃spring确认后单列，原54骨保护不减少。田中实际手/蓝衣交叉另用`audit_run_hand_clearance.py --native-manifest`核验完整最终蒙皮；paired0不能替代真实边面相交检查。范围、反例与视频见[手型记录](RUNNING_HANDS_20261018.md)和[前次摆臂记录](RUNNING_ARMS_20261018.md)。

前次空、莲的GLB来源在`art/models/character_leg_foundation_20261018/exports/`，其余角色在`art/models/character_rig_review_20261018/exports/`，分别登记于同名art/manifests清单；重新导出必须保留绑定、动画、corrective和原始provider/license。结构/步态/衣物工具在`art/tools/characters/`，袖形重建见`SLEEVE_GUIDE.md`。SCALAR min/max格式规范化只更改JSON范围数组，不重采样或重写BIN。

空、莲的基础修复先在关闭全部游戏修正器的独立源场景检查：莲重建裤腿/围裙权重及四处裤面 Local 模板接缝，空把膝盖弯曲平面写回 walk 六条骨旋转轨道，并跳过旧的逐帧膝向修正。接地继续负责地面辅助。修复、独立审计和原生 A/B 录像工具见[源资产修复](LEG_FOUNDATION_20261018.md)；`capture.py --force-render` 仅用于 QA 显式绘制视口，未开启时维持原流程。

先核对完整源模型/蒙皮、最终SkeletonModifier回调的真实相位和原穿入门槛，再检查轮廓与实际连续位移；不能以代理面或稀疏顶点替代原始布面。和子围裙probe保留全部旧源面，取消静止外层预过滤；仅移除有Local衣物支持的误标签，未知点和中性裤点保留。

`native/character_contact_filter/`记录固定引擎ABI、源码与构建方法；可选macOS arm64扩展在`game/addons/character_contact_filter/`。本轮默认安全缓存启用，缺插件或不匹配时回退GDScript。数值等价、真实原生活动、独占性能、实际导出加载及人工自然度各自记录，不能互相替代。导出会忽略编辑器override.cfg；临时导出要把不抢焦点写入临时project.godot，并读取真实窗口flag。

本地最终录像工具为`evidence/character_videos_final_tools_20261018/final_record.py`：必须显式输入已验收完整工程和七模型，冻结runtime/addon/proof/engine/SHA，再记录实际窗口、native活动、720个连续drawn-frame和媒体全解码。旧录像准备器会恢复旧runtime，不能直接复用为最终版本。新九片已完成，555项媒体/身份检查与两个168s/48s合集的严格完整解码均通过；结果见`evidence/character_videos_final_20261018/delivery.json`。范围与未定人评见[人物逐项记录](CHARACTER_RIG_REVIEW_20261018.md)。

`python3 tools/character_review/video_build.py --evidence evidence/character_videos_final_20261018`为最终影片生成49项复评入口。生成前核对delivery、freeze、录制输入、九片SHA/probe/全解码回执和总验收，再用journal累计帧数除fps定位动作与视角。人物舞蹈使用真实七人同场；不从旧v97图页取图或迁移其判断。评论绑定当前原片、人物动作及视频时间，元数据/定位未确认时不允许记时间点，已有损坏进度不自动覆盖。说明见`tools/character_review/video_README.md`；离线DOM/协议测试与真实浏览器播放、布局验收分开记录。

## 人物绑定人工点评（2026-10-17）

`python3 tools/character_review/build.py --evidence evidence/rig_audit_20261017`把已有五向原生图生成人工点评界面。每个人物的一种动作为一项，共49项；相位、方向、骨架显示与实际移动预览分开。用户可给整体判断、四个分项、文字意见，以及绑定具体画面和位置的点评。浏览器支持存储时即时保存，存储失败持续提示导出；最终下载JSON交回聊天，文字版用于阅读。

导出包含未点评但已写意见的项目、精确相位、视角、标记坐标及原图/叠图摘要。导入先校验整份文件，默认合并保留当前意见，替换前备份且可撤销。重新生成页面不清除点评；原图或叠图变化会改变数据集身份。源码与测试见`tools/character_review/README.md`。本轮仅增加审查工具，游戏测试数、绑定和交付包不变。

## 组合道具、刻字与隔离渲染（2026-10-15）

13个无文字Hyper3D单体、3个组合导出及候车亭修复保留原稿、参考图、Blender文件和实际场景位置。准备及重导出方法见art/library/modular_props_20261015/README.md；来源清单为art/manifests/models_modular_props_20261015.json。格柜与桌面物品按实际承重三角面验证，相框按实际墙面接触验证；新增刻字要生成字体蒙版并检查部件矩阵和正反遮挡。视觉测试使用临时虚拟屏幕、Dummy音频及独立存档，核对Godot实际像素坐标。 详见[本轮记录](MODULAR_PROPS_20261015.md)。

## 前次Hyper3D家具与真实玻璃（2026-10-15）

14个不可变原始GLB与逐件来源位于`art/library/hyper3d_furniture_20261015/`，14张参考图及提示记录位于对应references、manifests目录。原始生成均为不透明单网格，不能直接宣称具备可用玻璃。按源目录README依次运行木作、玻璃柜、咖啡台准备工具和组合工具，再按`game_assets.json`的本批27个ID导出；此流程不调用付费生成。

12个木作单体须保持原三角面数量、UV和图集RGB像素，修承重面时同步原位置相同的UV接缝副本。玻璃柜保留生成柜体，局部窗洞配5块6毫米薄玻璃；咖啡豆仓使用闭合3毫米壳。离线通透射线、商品支撑和原生正侧面/昼夜截图都要通过。不同尺寸复用使用实际网格资源作为缓存键，长边转向与UV一起旋转；墙架需要真实后背接触实际墙面。

`--only=furniture-hyper3d`为11项，`--only=furniture-forms`共87项。`--furniture-finish-review`输出63张图；11处新室内使用`hyper3d_room_<房间ID>`视角。解压应用另验38项坐姿和205项完整演示。质量清单使用`art/models/model_quality_contracts.json`；烤箱作为实际多部件组装检查10种材质的已用面片面积，删去真实玻璃时必须失败。最新交付见[本轮记录](HYPER3D_FURNITURE_20261015.md)及`evidence/hyper3d_furniture_20261015/delivery.json`。

## 前次家具形体与反射验收（2026-10-14）

先从`art/library/furniture_forms_20261014/source/`及`art/library/appliance_forms_20261014/source/`读取不变的前身GLB，再运行`art/tools/refine_furniture_forms_20261014.py`与`art/tools/refine_appliance_forms_20261014.py`生成可编辑Blender源和中间GLB，经`game_export.py`导出。两张imagegen材质原图及提示词见`art/manifests/furniture_forms_textures_20261014.json`，批准的8张预览在`art/references/furniture_forms_20261014/`。完整命令见[FURNITURE_FORMS](FURNITURE_FORMS_20261014.md)。

测量实际曲率、座面、桌面与货架支撑，更新`model_audit`、`level_check.py`及`model_quality_check.py`记录。`--only=furniture-forms`共76项，包含32项新增与44项已有材质回归。`FurnitureForms`仅在构建时缓存圆角网格；木漆和家电通过自定义两段漫反射与GGX保留环境反射，不能再启用会把零金属表面间接反射乘成零的`diffuse_toon`。

此前家具形体批次`--furniture-finish-review`输出54张图，包含货架前后、弧背侧面、日夜雨天及光泽/磨耗关闭对照。解压应用另外拍7张实际坐姿/全景，运行`--seating-demo`与完整`--autoplay`。该历史交付为`evidence/furniture_forms_20261014/delivery.json`；前次材质记录保持历史身份。

## 前次家具材质验收（2026-10-14）

家具按原材质分区处理。`FurnitureWoodFinish` 保留源贴图/UV和暖桌面、深框腿的既有配色，按板件与用途增加接触磨亮；`ApplianceFinish` 区分搪瓷、钢材、铜件和真实玻璃。两者在 `WorldBuilder.spawn()` 的基础处理之后接入，程序桌凳另从 `PublicPlaceArt.bench()` 接入；纸布、橡胶、石板和商品图不随木材一起改。

`--only=furniture-finish` 汇总33项新检查及11项炉件/矩阵回归；旧版33项中29项正常失败。原生 `--furniture-finish-review --furniture-review-out=<绝对路径>` 从标题或解压应用直接启动，须设独立 `HARUMACHI_SAVE_DIR`。包含同机位近景、原图集家具、日夜、户外雨天及光泽/磨耗关闭对照。最终交付以 `evidence/furniture_finish_20261014/delivery.json` 和 [本轮记录](FURNITURE_FINISH_20261014.md) 为准。

## 小货车与日常动作验收（2026-10-14）

`art/tools/rebuild_kei_truck.py`读取`art/library/vehicles/source/D07_textured_predecessor.glb`，保留货斗UV并重建车身，输出可编辑的`art/library/vehicles/authoring/D07_kei_truck.blend`及本地中间GLB。经`game_export.py`保留部件导出后，运行`level_check.py`并刷新`model_audit.measure()`的D07记录；不能仅改旧测量的时间戳。游戏通过`TruckGlazing`对独立窗面应用透光材质。

货车检查既要量实际窗洞、透明面、内饰视线、车轮接地与通路，也要原生拍摄两处前后近景、雨天和夜间。坐姿检查覆盖取消、起身障碍、区域变化、跨午夜和保存恢复，也要量已有纪念册的实际位置；湖畔蓝羽书签彩蛋所在长椅的坐点向空侧偏移0.62米，旧坐点由新增回归正常检出；喝水演出不能再依赖手骨或嘴部目标。钓鱼使用每350毫秒才读取一次可见位置的真实输入验收，不能只用每帧最佳控制证明“更容易”。见[本轮记录](TRUCK_REST_FISHING_20261014.md)。

专项入口为`--only=truck-glazing`（10项）、`--only=seating`（27项）、`--only=fishing-tolerance`（13项）。旧货车正常触发6项失败，旧抓握实现触发3项失败，旧落座位置及直臂触发1项失败，旧钓鱼参数触发8项失败，不能把解析错误当作回归能发现问题的证明。原生入口`--lake-demo --lake-demo-out=<绝对路径>`、`--seating-demo --seating-demo-out=<绝对路径>`和`--shots=<绝对路径> --views=<机位>`均支持从标题或解压应用启动，不叠加`--newgame`。

本轮2170项独占全量、解压应用38项坐姿流程、宽容钓鱼实测和205项完整夏季演示均通过，退出码0；新包另留存34张专项原生截图并复核关键画面。默认104份存档与照片摘要不变，唯一桌面ZIP已原子更新，临时导出工程已删除。 本轮统一证据根为`evidence/farm_truck_seating_fishing_20261014/`，本轮正式包已在全部验收后原子替换。引擎仍为4.8-dev7、模型264件、配音436条；本轮没有新增人物台词。

## 居民故事与道具生命周期验收（2026-10-14）

`ResidentVisits`只保存真实邀请、约定、试坐结果和回访事实；新照片从原生Viewport保存，headless不生成替代图片。读档必须同时恢复室内/户外、区域、镜头、天气与同一居民。新店铺要验证“门→室内操作→原出口”，不能仍以旧门直接购买的脚本代替验收。

相关测试入口为`--only=resident-visits`、`--only=resident-interiors`、`--only=props-lifecycle`、`--only=narrative-continuity`、`--only=public-visits`。原生故事演示从`res://scenes/main.tscn`启动，使用`--resident-visits-demo --evidence=<绝对路径>`（导出包通过独立`--resident-visits-demo`进入；不叠加`--newgame`，以免同时触发安顿回家）；11处室内矩阵使用`--script res://scripts/tools/resident_interiors_visual.gd -- --out=<绝对路径>`。前者明确声明日期/前置夹具，用实际E键走门、看图、选项和试坐；后者用诊断状态检查全景、故事物件与雨夜，不冒充自然剧情流程。`shots.gd`的`lifecycle_*`机位用于同机位比较普通日、施工、开场和收场。

本轮最终全量2120项，新拜访解压实跑和完整夏季205项均通过。以上命令均设置独立`HARUMACHI_SAVE_DIR`；截图、照片、JSON和日志写`evidence/`。最终完整回归独占运行，桌面导出继续解压跑完整`--autoplay`后才能替换唯一ZIP。详见[居民故事记录](RESIDENT_STORY_DELIVERY_20261014.md)。


## 桥、水岸与两猫回归（2026-10-13批次）

当轮全量1841项，`--only=scene-life`41项，分别为桥12、猫12、水山鱼9、语音默认8。低矮花盆必须用完整人物胶囊扫过所有活动停点和移动线；真实草实例也要检查。桥灯与水面使用同一真实灯源、能量比例与容量合同，不能只登记前四盏。水纹须测真实TIME帧差，灯光须做开关和0/0.35/1.0像素配对。远山须从普通及24米高相机四向检查，再做独占配对性能。配音模型比较固定参考、逐字稿、版本与采样条件，ASR和身份相似度只作诊断；听审通过前不批量覆盖正式音频。源工程全量、导出冻结和解压包200项均通过后，原子替换唯一ZIP。见[本轮来源与验收](SCENE_LIFE_20261013.md)。

## 60点模型批次（2026-10-13）

该批全量1800项，`--only=model-diversity`203项。固定60件范围后，每件A/B候选，付费工具以同一账户、150点余额下限和唯一槽位防重提；最终余额证明实际支出60点。逐件来源评审后才register/export，保留原始A/B；原稿、整理稿和游戏成品均以摘要绑定评审。四面及灰模不能替代真实场景检查，使用`tools/visual_qa.py model-diversity`拍四天气，另查作物阶段与树根。新小物用完整底足逐点验证支撑和邻物侵入，工作台同时保持旧E射线与两处居民托盘位置。源树先焊接UV分裂顶点再减面，并独立审计主干闭合；叶卡开放边另算。最终通过全量、配对性能和解压包200项演示后替换唯一ZIP。见[范围、标准与逐件来源](MODEL_DIVERSITY_20261013.md)。

## 素材单体接入与远景验收（2026-10-12）

新增`--only=landscape`40项，覆盖镜头视距、地形/树根、透明图集、单体隔离和室内拍照恢复；该轮全量1597项。`art/tools/import_reviewed_assets.py --source <素材目录>`提取17个已选单体，GLB必须限定当前场景，灰度遮罩必须创建真正RGBA图像。按统一game_export、level_check、model_audit流程更新实际资源与清单。截图用`--qa-landscape=1`，原生旋转镜头用`res://scenes/tools/landscape_probe.tscn`。完整结果见[LANDSCAPE_LIBRARY](LANDSCAPE_LIBRARY_20261012.md)。

## 镜头碰撞预算与人物接触（2026-10-12）

新增`--only=tree-locomotion`18项，旧实现14项失败，最终全量1557项独占通过，解压包200项完整演示通过。修改镜头树皮碰撞时不能直接对高面数可见树皮逐帧球扫，也不能仅关闭碰撞；以实际Godot坐标导出、离线减面、双向表面误差和实际物理射线共同验收。工具为`art/tools/export_tree_detail_source.gd`、`build_tree_camera_proxy.py`、`save_tree_camera_proxy.gd`，低枝锚点用`locate_lower_tree_sprigs.py`，输入/输出均用显式参数及临时目录。人物接触继续复用启动探针，完整鞋蒙皮只在QA使用；`--measure-motion-soles`可检查走跑相位与真实位移。116张原生截图、冻结源码与包的逐文件关系见[TREE_LOCOMOTION](TREE_LOCOMOTION_20261012.md)。

## 材质和矩阵检查（2026-10-11）

材质专项入口为`--only=material-detail`，共40项；实际矩阵及旋转椅背检查为`--only=shader-matrices`，共3项。材质细化轮交付包冻结34284d9的1538项完整测试已独占通过，最终90张原生窗口复拍与解压包200项演示已通过，桌面包已替换。

实际选中的water shader及include共用深度和光源逻辑。mat4显式上传Projection，木纹轴与采样使用同一坐标空间；用真实GPU开关对照核对参数，连续坐标导数过滤雨圈。程序精修还要测封口、排气管、炉腔与51处实际部件接触。六张imagegen原图均为1254²，2048仅为导出上限。详见[MATERIAL_DETAIL](MATERIAL_DETAIL_20261011.md)。

## 实测电视玻璃与商品拆分（2026-10-09）

prepare_shop_refresh.py使用原W14和W18正式网格：保留包装底色/UV拆出五件商品，按玻璃底色与正面三角面生成2303顶点的曲面数据。拆分模型经game_export、level_check、model_audit及实拍检查；原稿与原模型保留，没有新付费任务。雪花除检查uniform，还用audit_shop_noise.py检查实拍玻璃区域的黑白比例与亮度变化，防止shader参数有值但实际黑屏。来源、复现和31项商店回归见[制作记录](SHOP_DISPLAY_FIX_20261009.md)。

当前事实见[CURRENT_STATUS](CURRENT_STATUS.md)，精确引擎入口为`./tools/godot`。早期失败与日期补充保存在[历史流程记录](history/PIPELINE_HISTORY_20261007.md)，旧数字和旧包不代表最新状态。

## 当前运行与交付

1. 运行`./tools/godot --version`核对4.8-dev7；`python3 tools/install_godot_templates.py --platform all --evidence evidence/<本轮目录>/templates`安装同版本macOS及Web模板。
2. 模型、脚本与资源修改后先import。全量使用本轮独立存档、超时和独占监测，检查退出码、SCRIPT ERROR、shader错误与报告。
3. 改模型、镜头或布局必须原生截图；吃饭用真3D食物/空盘，人物不重新生成。CLI生成模型记录来源和任务ID，付费前说明。
4. 桌面冻结、导出、解压、签名/架构检查、完整autoplay退出0，再原子替换HareMachi.zip。保存摘要、截图、默认存档前后和清理记录在evidence。
5. 临时冻结/解压/导出都在本轮临时目录，完成清理。builds最多ZIP+web；旧历史包不得重新堆回去。
6. Web在独立副本由prepare_web切Compatibility，保留UI图集像素坐标、原音频与骨骼。浏览器启动/保存刷新/继续通过才替换Web；线上部署单独按site/README管理。

常用命令与测试组见[AGENTS.md](../../AGENTS.md)。原生Cua持续按键已可用，普通首餐和入口已测；连续三天/两条自然整篇未完成。技术、普通AI与真人体验证据分开。

## 1. 早期模型服务记录（历史版本）

用户指定的是 Hyper3D Rodin。接入时 Blender MCP 里的 Hyper3D 试用 key 返回 `API_INSUFFICIENT_FUNDS`，完全没法生成。经用户同意，改用腾讯混元 3D `hy-3d-3.1`（TokenHub 接口），调用封装在 skill `~/.agents/skills/hunyuan-3d/scripts/hy3d.py`。

所以 v0.1–v0.3 的模型来源都是混元，manifest 里也是这么记的。

**v0.4 起恢复使用 Hyper3D Rodin。** 用户充值后，通过 hyper3d MCP 工具直接调用（不经过 Blender MCP）：`rodin_create_uploads` 拿预签名上传地址 → `curl -X PUT` 上传参考图 → `rodin_generate`（Gen-2.5，Raw 网格，GLB）→ `rodin_wait` 轮询 → `rodin_get_result` 拿到带签名的下载地址 → 保存到 `art/models/raw/<ID>_h3d/model.glb`。27 个任务全部记在 `art/manifests/models_hyper3d.json`（generation_id、档位、面数、参考图、验收结果）。签名下载地址有时效，不写进 manifest；查看结果用 `https://hyper3d.ai/workspace/rodin/<generation_id>`。

| 批次 | 内容 | 档位 / 面数 | 结果 |
| --- | --- | --- | --- |
| 重做最差的 5 个 | M03 二层人字屋、M12b 灌木、M12d 绣球花丛、P05 滑梯、P06 沙池 | 房子 High 60k，其余 Medium 30k–40k | 全部采用（原来的混元版本记在 `game_assets.json` 的 `prev_src`） |
| 新的庭院大树 | T01 榉树 | High | 第一版只有枝干、树冠没长出来，退回；换一张“树冠是几团实心云朵”的参考图重做，第二版采用 |
| 新角色 | 田中爷爷、小葵（正面 + 背面两张参考图一起提交） | High 40k | 采用，再走 `rig_char.py` 绑定 |
| 农园与作物 | 工具棚、手压泵、堆肥箱、稻草人、温室、无人菜摊、木桥、菜地；幼苗、萝卜、小松菜、番茄、黄瓜、毛豆、向日葵、草莓 | Medium 10k–30k | 全部采用 |
| 小动物 | 睡觉的三花猫、麻雀、坐着的橘猫 | Medium 6k–10k | 全部采用 |

挑最差的 5 个模型的方法：把 78 个游戏 GLB 全部用无界面 Blender 渲两个角度，和参考图并排排成对比表（`/tmp` 下的临时图，没入库），逐个看。M03 是一团糊掉的形状（原参考裁图只有 242×432，还混着树叶），M12b、M12d 是扁平、像素化的一片，P05、P06 结构很弱。这几个的参考图先用 codex 重新画成干净的单体三视角图（`art/references/h3d/`），P05、P06 直接用原来 1024² 的裁图。

## 2. 参考图与生成

1. 把四张社区扩展图按编号裁成单体图，放在 `art/references/community/crops/`。一张图只留一个主体，去掉编号文字（`art/tools/grid.py` 用来画网格、核对裁切）。玩家房间的家具先用 codex 画一张家具设定图，再裁到 `art/references/interior/crops/`。
2. 角色另用 codex 画正面立绘和三视图，放在 `art/references/characters/`。
3. 每张图提交一个图生 3D 任务，按用途指定生成面数：9 个建筑和角色 40k，13 个中型道具 20k，8 件家具 15k，11 个小道具 12k。进 Blender 后再减面。
4. 45 个任务全部记录在 `art/manifests/models_hunyuan.json`，包括 job_id、提交时间、参考图、原始 GLB 路径和最终游戏文件的面数、尺寸、贴图大小。下载链接是有时效的签名 URL，没有写进 manifest。
5. 原始 GLB 保存在 `art/models/raw/<ID>/model.glb`，之后一律只读。
6. v0.3 的家具和庭院道具：codex 另画两张设定图（`furniture_sheet2.png` 日式家具，`furniture_sheet3.png` 玄关、缘侧和庭院道具），裁成 18 张单体图（`art/references/interior/crops2/`，J01–J09、G01–G09），用 `hy3d.py batch art/models/raw/jobs_house.json` 一次提交，每个 16k 面，18 个全部完成，用时约 22 分钟。批量命令会覆盖 `art/models/raw/manifest.json`，提交前先备份成 `manifest_v02.json`。G04 盆景生成出来像个花盆，没有用；其余 17 个导出进游戏。

先做了 P02 公告栏、P09 摊位、S02 面包店三个样件，在 Godot 里站在旁边比过比例、走近看过穿模，然后才批量提交。

## 3. Blender 整理（`art/tools/game_export.py`）

全程用无界面 Blender 跑，不开编辑器：

```bash
Blender -b --factory-startup -P art/tools/game_export.py -- art/models/game_assets.json [ID ...]
```

`art/models/game_assets.json` 给每个资产一段参数：

| 字段 | 作用 |
| --- | --- |
| `src` | 原始 GLB |
| `fit` / `size` | 按高度（h）或最长边把模型缩放到真实尺寸，单位米 |
| `yaw` | 转正，让正面朝 Blender −Y，导进 Godot 就是 +Z |
| `trim` / `cut_above` | 切掉生成时自带的地面裙边或顶部杂块 |
| `clear_inside` | 删掉内框里的面（比如摊位棚下多出来的实心块） |
| `min_island` | 删掉悬浮的碎片 |
| `keep_origin` | 默认把原点放在底面中心；需要时保留原点 |
| `tris` | 减面目标。建筑 20k，道具 4k–8k，家具 5k，角色 14k |
| `smooth` | 按角度平滑的阈值 |
| `tex` | 贴图缩到 1K 或 2K |
| `soil` | 种植箱的土面拆成单独网格，给种植状态换材质用 |
| `weld` | 减面前合并重合顶点的距离（相对尺寸）。Rodin 的植物网格一焊接就会出现非流形扇面，把减面卡在 30k 左右，所以 v0.4 的 Hyper3D 模型都设 `weld: 0` |
| `level` | v0.7.3。默认 `"auto"`：把模型立在它凸包最大的朝下的面上（见第 14 节）；这个面不到外形投影的 15%（作物、灯笼、人物）就不动。`true` / `false` 强制放平或不放平 |
| `tilt` | 放平之后再额外转一个轴角 `[ax, ay, az, 度]`，一般用不到 |

每个资产的处理顺序是：导入 → 合并 → 放平 → 转正 → 缩放 → 切裙边 → 定原点 → 减面（v0.4 起最多重复 5 轮，直到面数不超过目标的 110%）→ 平滑 → 缩贴图 → 保留颜色贴图和材质分区，以漫反射作为导出基础 → 导出 GLB（JPEG 贴图），并写 `_stats/<ID>.json`（里面有放平前后的倾角 `lean_src_deg` / `lean_deg`）。`art/tools/ce_preview.py` 会从前、后、左、右和俯视出预览图，逐个检查。**导出之后要跑一次 `level_check.py`**（第 14 节），PROPS 测试读它的结果。

v0.4 之后是 100 个游戏用 GLB，约 76 万三角面、57 MB（v0.3 时 78 个、约 64 万面），其中 27 个来自 Hyper3D。v0.3 的数字：78 个游戏用 GLB，约 64 万三角面、47 MB（v0.2 时是 61 个）。其中 47 个来自这次的 45 个任务（种植箱 H12a 拆成箱体、植物、整体三份）；另外 14 个（灯笼、长椅、自动售货机、自行车、町屋等）复用上一轮新海诚街景做的混元模型，用同一个脚本重新减面导出，来源记在 `art/models/game_assets.json` 的 `provider` 字段。

## 4. 角色绑定（`art/tools/rig_char.py` v3）

生成的角色是一整块静态网格，不带骨骼。绑定脚本同样在无界面 Blender 里跑：

```bash
Blender -b --factory-startup -P art/tools/rig_char.py -- art/models/static_chars/CH_x.glb out.glb [预览目录]
```

1. 按网格包围盒比例放一套人形骨骼：髋、脊柱、胸、颈、头，双臂到手，双腿到脚。
2. 这些网格用自动热权重会失败，所以按几何位置自己算权重：
   - 左右腿按离中线的距离柔和过渡，中间留一条混合带，裙子和宽裤不会被撕开；
   - 大腿根往髋部混合，宽松衣服往髋部靠；
   - 手臂按离躯干的距离分配。
3. 生成三段动画：
   - idle：48 帧，缓慢呼吸，头部轻微摆动；
   - walk：22 帧，按 8 个相位查表驱动髋、膝、踝弯曲，右腿比左腿晚半个周期；支撑脚落地时骨盆下沉，脚跟着地、脚尖离地；髋部左右扭转、上身反向转，手臂摆动带手肘弯曲；
   - 从正面、背面看的动作（v3 补上的）：两只脚落在靠近中线的两条线上，而不是模型站姿那样分得很开；骨盆每一步移到支撑脚上方（约身高的 1.9%）；摆动腿一侧的骨盆下沉 5°，每步换一边；每一帧重新算两条腿的内收角，让踩在地上的脚不跟着骨盆滑动，脚掌保持水平，头保持端正；
   - 摆臂（v3 之后又修过一次）：生成的角色是 A 字站姿，手臂离开身体 8–22°。以前统一放下 22°，结果有的角色手插进了上衣和裤子，往前摆时还会越过中线。现在每个角色单独算放下的角度：手垂到身体最宽处外侧约身高 2.5% 为止（sora 左 9.7° / 右 11.3°，mio 5.8° / 8.8°，ren 1.6° / 2.5°，haru 12.4° / 12.4°）。摆动前后不对称，走路向前 11°、向后 20°，手肘主要在向前摆时弯（−24°），向后时几乎伸直。走路上身前倾 3°，跑步 7°；
   - 跑步摆臂（再修一次）：之前跑步时大臂只在 −34°（肘在身后）到 +17° 之间动，主要是小臂在肩膀旁边上下甩，看起来大臂没动。现在大臂向前 26°、向后 44°，量出来是 −55° 到 +19°（四个角色差 ±3°）；手肘固定弯 82–88°，整条手臂作为一个整体摆；跑步时手臂比放松站姿多张开 6°，向前摆时大臂绕自身长轴内旋 26°，手收到胸前而不是抬到肩旁；锁骨跟着摆动转 4°，上身反向转从 9° 加到 12°。走路的参数没有变。这里的角度是上臂骨在侧面（Y–Z 平面）上偏离竖直向下的角度，正值表示肘在身体前面；改前改后对比图在 `evidence/run_arm_before_after.png`；
   - run：16 帧，步幅更大、膝盖抬得更高，节奏更快；
   - v0.4 的 7 段手势：wave（举右手挥两下）、bow（鞠躬）、look（左右张望）、stretch（伸懒腰）、cheer（双手举高）只播一次；tend（弯腰照料作物）、talk（说话手势）循环。每段都从 idle 的放松站姿开始、回到它结束，腿部骨骼也打关键帧（固定在站姿），这样在 Godot 里从走路切过来时腿不会留在半步上。预览时要先把 NLA 轨道静音，否则底下的 walk/run 会叠上来。
4. 从支撑脚的移动距离算出每段动画对应的地面速度（主角走约 1.42 m/s、跑约 2.39 m/s，按各人身高不同），作为 glTF extras 写在 `Rig` 节点上。

v0.4 用同一个脚本重新绑定了全部 6 个角色（新增田中爷爷、小葵），走路和跑步的速度和 v0.3 完全一致（sora 1.417 / 2.385 m/s 等），说明步态没有被动到。

v1（只有整腿前后摆，看起来像两根筷子）和 v2（侧面正常，但从背后看两条腿仍是分得很开的两根直杆，骨盆侧倾方向每步不换边）都备份在会话目录，没有放进项目。脚本会从侧面、正面和游戏镜头的 35° 俯角前后各出一组预览，用来检查这两个方向。

## 5. Godot 接入

- 引擎固定Godot4.8-dev7，精确版本由`tools/godot-version.json`指定，入口为`./tools/godot`。使用相同4.8.dev7模板；不要依赖可能被覆盖的全局应用。4.7.2是历史基线，不能混用旧模板。
- GLB 直接放 `game/assets/models/`，由 `world_builder.gd` 按 `layout.gd` 的表格摆放，不手动拖场景。重新导出 GLB 不会丢掉交互和碰撞。
- 碰撞用简单的盒子（`add_box_collider`），不做逐三角形碰撞；地面、墙、建筑分层。
- 交互点和 NPC 站位写在数据里，换模型不用改玩法代码。
- 角色 GLB 导入后的结构是 `Rig/Skeleton3D/CH_x`，加一个带 idle、walk、run 的 AnimationPlayer。`CharAnim`（`game/scripts/player/char_anim.gd`）负责：
  - 读取 `Rig` 的 extras，拿到每段动画的原生步速；
  - 实际速度超过 2.85 m/s 用 run，否则用 walk，停下用 idle，切换时混合 0.22 秒；
  - 播放速率 = 实际速度 ÷ 原生步速，走限制在 0.6–1.35 倍，跑 0.8–1.45 倍。到了上下限宁可有一点滑步，也不让腿乱抡；
  - 模型没有动画时返回 invalid，玩家和 NPC 退回到原来的程序化上下起伏。
- 玩家速度：走 1.8 m/s，跑 3.7 m/s。
- 每次脚跟着地（walk / run 动画的 0 和 0.5 相位），`CharAnim` 发出 `stepped` 信号，驱动脚步声。

## 6. 玩家的家（`game/scripts/world/house_builder.gd`）

家是一个 `HouseBuilder` 节点，全部由脚本里的几张表搭出来：`ROOMS`（房间范围、地面、脚步声）、`WALLS`（墙线和上面的门、玻璃拉门、窗）、`FURNITURE`（模型、位置、朝向、碰撞）、`POINTS`（交互点）。坐标是相对家原点（`Layout.ROOM_ORIGIN`，z = 400）的米数。

- **剖面视角**：每面东西向墙挂在一个枢轴节点下。玩家进入某个房间时（`track_player` → `update_cutaway`），z 不小于这个房间南边界的东西向墙用 0.35 秒缩到 32 cm，门框横梁、窗格、玻璃一起隐藏；南外墙一直是矮的。墙的碰撞体不跟着缩，所以矮墙照样挡人；墙和家具在 `L_PLACED` 层，挡人不挡镜头，镜头的弹簧臂在家里也关掉碰撞。
- **地面着色器** `shaders/house_floor.gdshader`：一个着色器四种地面（木地板、榻榻米、洗石子、缘侧木板）。贴图按世界坐标采样，两种尺度混合去掉重复感；榻榻米按 1.8×0.9 米错缝算出每一块，每块换一点色相和纹理偏移，长边画布边（ヘリ），短边画接缝；靠墙的地方画一圈淡淡的暗边。
- **墙面着色器** `shaders/house_wall.gdshader`：灰泥贴图加低频手绘斑驳；0.86 米以下是竖向木腰板（用木地板贴图竖着铺，画板缝），上沿压一条深色压条；底部踢脚线，1.86 米门楣高度一条长押，顶部一圈天花边线。这些线脚都按世界高度画，墙被切矮时自然只剩踢脚线和腰板。厨房的瓷砖和客厅的隔扇纸用同一个着色器，关掉线脚。
- **卡通光照**：两个着色器和地毯着色器 `house_rug.gdshader` 的 `light()` 都是两段色阶：平行光在 0.5 附近做一个柔和的阶跃，受光面平涂，阴影面加 `shadow_tint`（淡紫）× `shadow_fill` 的补光；点光源分两级亮度。普通家具的基础材质由 `HouseBuilder.toonify()` 处理为卡通漫反射；木家具与家电先按独立表面应用专用着色器，再进入室内。木漆接触区、金属、搪瓷和玻璃按 ART_STYLE 保留克制光泽，纸、布、橡胶不受影响。不能用全局去高光覆盖已分类的家具材质。
- **阳光与光柱**：屋顶不画出来，只用两块 `SHADOWS_ONLY` 的盒子投影（`ROOF_PARTS`）：缘侧上方的屋檐故意留短，下午的阳光能照进客厅深处；卧室那块屋檐到墙为止，格子窗的影子落在书桌和地板上。光柱 `_build_sunbeams()`：按白天的太阳方向（`SUN_DAY_ROT`，和 `WorldBuilder.apply_phase` 共用），从每个北面开口里屋檐挡不住的那一段，扫出 5 层平行的四边形薄片，一直落到地面。着色器 `house_beam.gdshader` 是加法混合、不写深度，从开口到地面逐渐变淡，两侧和斜看时淡出，拉门的柱子和窗格留出暗缝，还有缓慢漂移的条纹。傍晚光柱隐藏，太阳压低变橙，吊灯、台灯（带影子的点光源）和灯罩自发光亮起。室内还打开了体积雾、SSIL 和偏紫的环境光（`WorldBuilder.set_indoor_look`）。
- **窗外和院子**：厨房、客厅侧窗后面 12 cm 贴一张 codex 画的街景（`card_window`），面朝屋里，从外面看是背面被剔除，所以从院子里看不到。北面庭院画 `card_garden` 向后倾斜 47°，正对家里固定镜头的视线，看起来像一幅平整的背景画。四周是木板围墙。小镇的远景地面原来铺到 z = 400，正好盖住家的北院，现在收到 z = 360。
- **状态**：`sync_state()` 按标记切换纸箱（`house_tidy`）、缘侧金鱼缸（`goldfish_home`）和卧室墙上的地图相框（`map_framed`，贴图就是拼图小游戏的那张地图）。
- 贴图：7 张室内无缝贴图（木地板、榻榻米、灰泥、厨房瓷砖、洗石子、缘侧木板、隔扇纸）和两张背景画由 codex 生成，处理成 1024 px（背景 1536×1024），放在 `game/assets/textures/house/`。

## 7. 小游戏（`game/scripts/minigames/`）

- **基类** `minigame.gd`（`class_name MiniGame`）：统一的全屏框架——1640×960 的纸纹面板、标题、分数、剩余时间、底部操作提示，中间 1560×760 的舞台；状态机 规则卡 → 倒数 → 游玩 → 结果卡 → 关闭；星级、最好成绩、奖励回调（`GameState.record_minigame`）；Esc 离开（游玩中离开不记成绩）。子类只写 `mg_info / mg_build / mg_reset / mg_begin / mg_process / mg_input / mg_time_up / mg_result_lines`，外加三样便于测试和演示的东西：`mg_auto`（演示用的自动玩法）、`mg_simulate(skill, seed)`（不开画面、按熟练度算出一局的分数）、`mg_self_test`（至少 6 项自检）。
- **接入**：`GameUI.play_minigame(id)` 负责加载脚本、锁输入、藏 HUD，太鼓会先停掉镇上的音乐，结束后恢复；测试用的 instant 模式直接按熟练度 0.85 算一局。`Story.play_mg(id)` 从交互里调用它。暂停菜单的“小游戏记录”列出 4 个游戏的星数和最好成绩。
- **沙盒** `scenes/mg_sandbox.tscn`：`-- --mg=<id>` 直接玩一个；`--auto` 让演示 AI 玩；`--shots=<dir>` 每 1.5 秒截一张图；`--selftest` 跑游戏自检，再检查星级门槛递增、熟练度 1.0 必得 3 星、0 必得 0 星、同一种子结果相同、平均分随熟练度上升。
- **用 codex 做游戏**：每个游戏一份规格（玩法、时长、操作、星级思路、画面要求、可用的音效名），加上一份共同要求（都在 `art/manifests/prompts/minigames/`）（只能改 `mg_<id>.gd` 和 `assets/minigames/<id>/`，不许改基类，画面由 codex 自己生成并写 `CREDITS.md`，必须自检全过）。把 `game/` 复制 5 份到临时目录，用 `codex exec -s workspace-write` 同时跑 5 个任务，10–16 分钟全部完成，再把两类文件拷回工程。收回后逐个在 4.7.2 下自测、开窗口自动玩一局、看截图。统一修了一个问题：TextureRect 先设贴图、后设 `EXPAND_IGNORE_SIZE`，尺寸会被撑成贴图原始大小（饭团订单卡里的菜碗、太鼓的鼓都大得出框），把 `expand_mode` 挪到设贴图之前。太鼓的倒计时从 49.5 秒放宽到 52 秒，保证最后一个音符之后才结束。
- **太鼓曲子和谱面**：`art/tools/audio/taiko_song.py` 用合成器写一段 132 BPM、约 52 秒的祭囃子（篠笛旋律、締太鼓的八分音符、每小节开头的大太鼓、摇铃，谱面上的每个音符还有一声轻的引导鼓；玩家敲下去的响声由游戏播放），同时输出 `game/data/taiko_chart.json`（104 个音符，第一个音符在 3.636 秒），两者出自同一份节拍表，所以不会错位。游戏里用音频播放位置加输出延迟校正来算当前时间。

## 8. 音乐与音效

### 音乐（MiniMax Music 3）

四段音乐用本地部署的 MiniMax Music 3 生成（`/Users/jack/workpath/research/music`，社区移植的 MLX 8-bit 版，`mlx-serve 26.8.7`，只监听 127.0.0.1:11438）。

```bash
cd /Users/jack/workpath/research/music && ./run-server.sh      # 另开终端
art/tools/gen_music_minimax.sh [title day market ending]       # 请求在 art/manifests/music_minimax/<名字>.json，输出 art/audio/music_raw/<名字>.wav
<venv>/python art/tools/music_to_game.py                       # 切掉首尾静音，统一到 −20 LUFS、真峰值不超过 −1.5 dBTP，写成 game/assets/audio/music/<名字>.ogg
```

在 M5 Max 上，生成时间大约是曲长的 2–2.3 倍。请求格式是 `{prompt, lyrics, duration_seconds, steps: 30, seed}`，prompt 按 `### Global Metadata / ### Vocal Details / ### Timed Arrangement` 三段写：风格、调性、速度、编制，然后按秒写段落安排。

调提示词时踩过的坑（逐条记录在 `art/manifests/music_minimax/takes.json`）：

- `duration_seconds` 只是上限。歌词只写 `[Instrumental]` 时，模型大约 24 秒就收尾。
- 歌词里写 `[Verse]`、`[Chorus]` 这类段落标签能撑满长度，但模型会配上无词的哼唱。换成器乐段落标签（`[Piano Solo]`、`[Interlude]`、`[Strings Solo]`、`[Flute Solo]`、`[Break]`、`[Outro]`）后，长度够了，也没有人声。
- 在 prompt 里罗列“不要唱、不要哼、不要合唱……”没有用，可能反而把人声引出来了。改成正面描述（“Pure instrumental chamber piece for piano, strings and celesta only”，`Vocal Details` 写 None）效果更好。
- 写满上限的曲子会在上限处直接截断。循环播放的曲子无所谓，结尾曲不行：把上限设得比计划的结尾长（60 秒），段落安排里写明最后一个和弦“自然衰减到完全安静，之后不再开始新的内容”，得到一条 37 秒、自然收尾的版本。

人声检测（`art/tools/music_vocal_check.py`）：只用 Whisper 转写会漏掉无词哼唱，所以每条都做两项独立检查：

- demucs（htdemucs）分离出人声轨，记下人声轨和整段混音相差不到 12 dB 的秒数；
- AudioSet 分类模型（AST）分别给人声轨和整段混音的每 4 秒打分，看 Singing / Humming / Choir / Speech 等类别。

拿之前代码合成的标题和白天音乐（不可能有人声）做对照，两项都没有报警。前几版的标题、白天和结尾都检出了哼唱（人声轨 Humming 最高 0.49，混音里出现 Female singing），集市有一段像约德尔唱法的声音，都换掉了。最后留下的四首，人声轨最高分分别是 0.05、0.11、0.30、0.03，混音最高 0.04。集市那一格在 40–46 秒，比混音低 28–60 dB，实际听不到。

MiniMax 生成的曲子有前奏和结尾，不是无缝循环，所以音乐不再用 Vorbis 的 loop 标记。`Audio._maybe_loop()` 在曲子结束前 3 秒启动第二个播放器，从头交叉淡入。结尾曲单独播放一次，放完后回到原来的曲子。

许可：权重受 MiniMax-Music3 Community License 约束。用于商业产品时要在界面上显著标明“MiniMax-Music3”，公开发布时要说明内容是机器生成的，所以标题画面底部写了“音乐：MiniMax-Music3（AI 生成）”。

### 环境声和音效（`art/tools/synth_audio.py`）

环境声和音效由代码合成，不含任何采样或第三方录音：

```bash
<venv>/python art/tools/synth_audio.py          # 输出到 game/assets/audio（环境声和音效），清单写到 art/manifests/audio_synth.json
<venv>/python art/tools/synth_audio.py game/assets/audio music   # 只在需要时：重新渲染代码合成的备用音乐，会覆盖 MiniMax 的曲子
```

依赖 numpy、scipy、soundfile（自带 Vorbis 编码的 libsndfile）。代码分三块：

- `audio/synth_core.py`：乐器和效果。
  - 加法钢琴：略微拉伸的泛音、两根弦微失谐、两段衰减、击弦噪声；
  - 钟琴 / 钢片琴 / 风铃 / 金属声，用非谐泛音做；
  - Karplus–Strong 拨弦（尼龙吉他、筝），用全通滤波做小数延迟调音，音高误差在 2 音分以内；
  - 带气声的横笛、柔和弦乐铺底、贝斯；
  - 太鼓、梆子、沙锤、拍手、底鼓；
  - 合成的立体声混响；
  - 把循环尾部的余音叠回开头，循环接缝处没有断点。
- `audio/sfx.py` 和 `audio/amb.py`：脚步（石板、碎石、草地、木地板、榻榻米）、UI、提示音、拟音、猫的呼噜声和三段环境声；`sfx.mg()` 是 35 个小游戏音效（倒数、判定、盛饭、捏饭、海苔、放东西、滑块、入水、破纸、咚、咔……），文件名 `mg_<名字>.wav`，由基类的 `sfx()` 播放。
- `audio/music.py`：第一版的四段合成音乐，现在只作备用，默认不渲染。

生成后逐项检查过：各频段能量分布、循环接缝、峰值和响度。

Godot 这边是 `Audio` 自动加载（`game/scripts/autoload/audio.gd`）：

- 总线：Master（硬限幅）接 Music、Ambience、SFX、UI 四条子总线。Music 总线上挂一个低通，进屋时把截止频率降到 900 Hz，听起来像隔着墙。
- 音乐和环境声各用两个播放器交叉淡入淡出；音乐快放完时从头交叉淡入，环境声是无缝循环；结尾曲单独播放，原来的音乐先淡下去，结尾曲放完再回来。
- 提示音有优先级：完成委托的提示音盖过同时出现的“获得物品”，大的提示音会让音乐让位约 2 秒。
- 所有按钮在节点加入场景树时自动接上悬停和点击声；对话翻页、打开和关闭面板、布置、旋转、放不下，都在各自的位置调用。
- 脚步：玩家的脚步声不带方位，NPC 用 3D 播放器，离得远就听不见。
- 读档恢复期间和测试里不播放游戏提示音（`game_on` 开关）。
- 设置页有三档音量：总音量、音乐、音效与环境声，保存在 SQLite 的 settings 表；旧 settings.json 只用于首次迁移。

## 9. 验证方式

- **湖岸视觉回归（2026-10-07）**：当轮开发1235项；新增 --only=lakeside-polish 八项，旧场景8失败、最终8通过。岸线必须同时更新 LakesideLayout 和 lakeside_shape.gdshaderinc，贴水地形用0.5米采样。水深读取实际深度纹理；溪石用 L_GROUND 射线支撑，再直接 rest_on，避免 rest_on_terrain 把水面当支撑。立牌纹理使用实际板面坐标映射，防止 BoxMesh 图集裁掉边饰。相关128项与21秒原生视频见 LAKESIDE_POLISH_20261007.md；全量未在另一游戏运行期间并发执行。

- **选款进入普通游戏（2026-10-06）**：game/data/material_selection.json 记录用户的 A/B/B/A/A/A，Main 在世界建好后调用 MaterialChoiceProfile。带 --material-options 的对比进程保留原始选项；普通启动及截图使用已选默认组合。selected_material_entry.gd 先等 autoload 与 Main 就绪，再加载录制控制器，避免 SceneTree 入口预加载依赖时出现未注册 singleton 的错误。默认组合、原模型／碰撞签名、实际六视角和 12 秒录像见 evidence/material_selection_20261006/verification.json；环境联动 23 项通过。

- **当前场景材质选款（2026-10-06）**：`python3 art/poc/material_scene_options_20261006/run.py --preview` 直接加载当前 `main.tscn`，对六类表面分别选择四款。用 `--tag final-review` 原生录制 24 款，成片在 `evidence/material_scene_options_20261006_v2/`。每次进程都设置独立存档目录；选项只写本轮评价记录。材质切换检查原模型、草簇数量、碰撞身份与变换不变，R 恢复原材质。面板使用 UIKit；草叶 vec3 色值显式转线性空间后传给着色器。完整操作与素材来源见 POC 的 README。

- **材质视频样板（2026-10-06）**：`art/poc/material_review_20261006/godot/` 是独立 Godot 4.7.2 Forward+ 工程，六种地表各有 A/B；四张 imagegen 图用于实际材质，已有 Hyper3D 住宅用于实景。运行 `python3 art/poc/material_review_20261006/record.py --tag review` 原生录制 40 秒 1080p/30fps 并编码 MP4；视频、8 张截图、日志和检查在 `evidence/material_review_20261006_v1/`。窗口 override 与录制分辨率保持一致，避免 Movie Maker 输出 720p 而截图仍为 1080p。隔离工程不加载游戏 autoload，不修改默认存档。详见该 POC 的 README。

- **测试入口（2026-10-24）**：F5 用于普通试玩；F6 误开 `tests.tscn` 会回到标题。测试必须同时提供 `--run-tests` / `--only=…` / `--out=…` / `--test-db=…` 中的显式参数，以及真正独立的存档目录。例如 `HARUMACHI_SAVE_DIR="$(mktemp -d /tmp/harumachi-tests.XXXXXX)" timeout 240 ./tools/godot --headless --audio-driver Dummy --path game res://scenes/tests.tscn -- --only=dialogue-ui --out=/tmp/dialogue-ui.json`。对话专项现为 24 项，座位专项 27 项；完整回归未在本轮重跑。入口负例和复现见 [INTERACTION_ENTRY_20261024.md](INTERACTION_ENTRY_20261024.md)，独立检查为 `python3 tools/check_test_entry.py`。

- 寨北和山寺沿用下方测试入口。用 `--only=harvest --walk-north` 走完两条北上环路，用 `--only=mountain --climb` 检查上下山和供桌。原生窗口用 `--only=harvest --food-shots=<绝对路径>` 记录双岸钓鱼、八道炭烤菜与厨房。山顶实景可用 `--views=mountain_hall,harvest_tower,harvest_summit`。
- [北坡开田与采收](CROPLAND.md)使用 25 件 Hyper3D Rodin 成品。用 `python3 art/tools/cropland.py` 核对来源、网格与色图。本机原件在 `art/models/raw/cropland/`。单独跑 `--only=cropland` 检查按键、作物握点、解锁和牧场存读档。接着跑 `--only=fields`、`--only=country`、`--only=lakeside`，复查网箱和封路提示的交界、两处食盆及北界。录像按成熟地块分别操作，逐帧看收获前后是否还握着同一个果实。
- 从正面和侧面看翻地、挖土豆、起青菜的下蹲和起身。双脚落定时，踝关节横向间距要小于 37 厘米，膝关节间距小于 56 厘米。再从侧面看铲尖是否落在根旁，抬手时铲刃是否离开膝盖。
- 用 `art/tools/rongwan/check_motion.py` 单独播放角色的原动画。林川掬水时，首尾各三帧的手指和大腿在左右方向至少留出 4 毫米。进入游戏后，`wrist_checks.gd` 在采收进度 2.4% 至 10% 之间检查双肘相对同侧肩膀的位置，最后 6% 检查收手。这两段都要采到。割麦和割向日葵起身时另查双肘高度。正面录像从动作第一帧开始，保留工具出现前的片段。[前版双臂记录](../../evidence/elbow_entry_20261228/elbows.json)
- 林川的源动画由 `art/tools/rongwan/arm_clearance.py` 和 `gait.py` 调整。导出后用 `check_motion.py` 遍历全部角色。林川站立、掬取、撒水和行走时，肘到腕的向量与腕到四指指根中心的向量夹角应小于 11°。完整表演允许主动曲腕。
- `wrist_checks.gd` 在动作完成 2.5% 至 14.5% 时检查空手掌心方向，67% 至 94.5% 时测量前臂与髋到胸连线的最近距离。南瓜和西瓜在 62.5% 至 80% 的抬升段另查双肘高度差，须小于 5.5 厘米。浇水、添水时检查左前臂和大腿的位置。
- [本机对照页](../../evidence/wrist_views_20261228/index.html)保留调整前后 13,882 张图。实机从 `modification_processed` 采样，源动画按最接近的姿势配对。Apple Vision 仅辅助识别遮挡与关节，角度和相交帧按骨骼与可复原的蒙皮表面统计。[测量范围和数据](../../evidence/wrist_views_20261228/audit-summary.json)
- 检查握柄时，在掌背平面取垂直于腕到中指根的横向，用它与工具轴线的锐角检查斜握，角度应低于 24°。握持中段沿柄分三段取最近的皮肤顶点，比较实测半径，防止柄穿掌或悬空。近景和骨骼记录保存在 `evidence/tool_grips_20261228/`。
- 改动采收动作时，单跑 `--only=cropland` 和 `--only=handwork`。在 `modification_processed` 内读取肘、腕和中指根关节，覆盖伸手、握持、收手三个阶段。两侧前臂与掌背的夹角须低于 29°，手腕相对静止姿势的转角须低于 50°。下蹲和起身时检查脚踝相对绑定姿势的转角。双脚落地发力时，检查小腿向鞋侧偏斜的角度，脚踝与前脚掌在世界坐标里的移动须小于 5 毫米。采收时检查双手与头部的间距，摘黄瓜时另取五帧，检查变形后的角色网格到瓜身中轴的最小距离。检验代码见 [wrist_checks.gd](../../game/scripts/tests/wrist_checks.gd)。最后看[新旧截图对照与慢放](../../evidence/harvest_wrist_20261228/index.html)，检查指尖、果皮和叶柄。
- 田园近景见[收菜、钓鱼与养鸡](HANDWORK.md)。用 `python3 art/tools/handwork.py` 核对 16 份 Rodin 成品。原始 GLB 在 `art/models/raw/handwork/`，保留原网格，色图单独打包。运行 `--only=handwork` 复查相机、手脚和工具接触，再看四面收菜与沿途实录。

- 田园扩展见[从荷塘菜园到三鲜摊](COUNTRY_LIFE.md)。`--only=country` 跑 222 项。原生窗口加 `--fixed-fps 30 --resolution 1600x900`，在 `--` 后加 `--graphics-benchmark --graphics-profile=quality --country-shots=<绝对路径>`，此时共查 247 项，包括相册真实渲染、取景和落盘。游戏内相册 JPEG 在隔离存档的 `field_photos/`。
- [15 个动物及配套物件](../../art/manifests/models_field_animals.json)由 Hyper3D Rodin Gen-2.5 Medium 生成。原始 GLB 及回执在本机 `art/models/raw/fourways/`。用 `python3 art/tools/field_animals.py` 验证成品。有原件时加 `--pack` 将颜色贴图转为底色，保持顶点、索引、法线与 UV。足底和游动方向另在游戏内测。四段鸡叫从 Sound 生成的两段音效中分切。
- 田园手记可以通过 `--only=fields` 单独检查。用原生窗口再加 `--field-shots=<绝对路径>` 记录西岸抛竿、稻田、菜畦、网箱、鸡舍、菜篮和备菜流程。单独检查不要和完整回归同时运行，先给 `HARUMACHI_SAVE_DIR` 指定空目录并在进程内使用 `--audio-driver Dummy`。
- 自动测试：`res://scenes/tests.tscn`，当前 3756 项独占完整功能回归通过、退出 0，见[本机验收记录](../../evidence/wind_steps_20261230/delivery.json)。独立 `HARUMACHI_SAVE_DIR`、超时和 SCRIPT/SHADER ERROR 检查必须同时使用，全量不与其他 Godot 并发。原 5mm 衣面、12cm 模板及 8ms 求解门槛不变。dummy renderer 与主动制造的保存失败日志已分类，不能称为严格零 ERROR；最终数量以 JSON 报告为准。
- 卡顿检查要让时钟实际推进，记录逐帧耗时，不能只看平均FPS。工具`evidence/desktop_stutter_20261007/perf_probe.gd`的`--fixed`模式在真实起床卧室和商店街记录480帧，截图回读放在计时之后；使用固定引擎、置顶原生窗口和独立存档。运动清晰度检查在固定镜头距离下核对人物与镜头的渲染插值位置，镜头避障另跑`--only=camera-body`。桌面缓存用晚会专项检查移动、旋转后的实际食物支撑；方法与结果见[卡顿修复](DESKTOP_STUTTER_20261008.md)。
- 自动演示：普通标题入口`--autoplay`沿实际碰撞路径、Story交互、摆放控制器、料理面板、灯笼输入、日历赴约和拍照完成新夏季至Q15，检查控制与保存恢复。本轮解压包 211 项通过，见[新档演示报告](../../evidence/wind_steps_20261230/summer.json)。自动对白与阶段暂停明确记录，不作为自然四小时；`--showcase`是节日展示夹具。打印的AP mark/frame用于录像剪辑。
- 录制时游戏窗口不能被别的窗口完全挡住：macOS 会停止给被挡住的窗口画帧，演示就停在原地。本会话按用户要求只使用现有显示器，不创建或启动虚拟屏幕；实测屏幕编号与 Godot 像素坐标后设置 `--screen`、`-t --position`，并在测试进程使用 `--audio-driver Dummy`。以下历史命令中的机位须按当前可见屏幕调整。

  ```bash
  W="-t --position 3100,1990"
  $GODOT --path game $W --write-movie <dir>/play_full.avi --fixed-fps 30 res://scenes/main.tscn -- --autoplay
  $GODOT --path game $W --write-movie <dir>/play.avi --fixed-fps 30 res://scenes/main.tscn -- --autoplay --no-music > <dir>/play_log.txt
  $GODOT --path game $W --write-movie <dir>/fest.avi --fixed-fps 30 res://scenes/main.tscn -- --showcase --no-music > <dir>/fest_log.txt
  $GODOT --path game $W --write-movie <dir>/title.avi --fixed-fps 30 --quit-after 210
  python3 art/tools/make_highlight_reel.py <dir>       # 精华（按 play_log.txt 的标记切）
  python3 art/tools/make_festival_reel.py <dir>        # 节日合集（按 fest_log.txt 的标记切，需要 Pillow）
  python3 art/tools/make_minigame_reel.py <dir>        # 小游戏合集（需要 Pillow）
  ```

  剪辑公共部分在 `art/tools/reel_lib.py`（读标记、0.4 秒交叉淡化、字幕卡、垫音乐、−16 LUFS）。全程录像用 ffmpeg 两遍 loudnorm 压到 −16 LUFS。
- 2026-10-15宣传片使用`art/tools/record_promo.py`在临时工程隔离存档和录制控制器，原生1080p/30fps；视口设置与Movie Maker分辨率必须一致。`build_promo.py`按镜头清单剪辑，`download_promo_video.py`只按已有任务ID断点续传。动画人物要抽帧检查实际迈步、落脚、手臂与位移，不能用镜头缩放代替；`queue_promo_video.py`要求动作样片已完成视觉复核，主片导出要求清单`review_status=approved`。输出各段及主片统一为有限范围BT.709与yuv420p，避免PNG和视频混合后黑位偏灰。`review_promo.py`完整解码并抽帧；`verify_promo_delivery.py --media-only`检查媒体，最终模式还要求远端提交及CI证据。记录见[PROMO_20261015](PROMO_20261015.md)。
- 实机：导出包解压后运行，`--print-fps` 记录帧率，记录见 [PLAN.md](PLAN.md)。

## 10. 时间、天气、风与小动物（v0.4）

| 部分 | 实现 |
| --- | --- |
| 时钟 | `GameState` 里的 day / minute / weather，`_process` 里按 1.5 游戏分钟/秒推进；暂停、任何输入锁（对话、界面、小游戏、转场）都会停。每过一分钟发 `time_changed`，NPC 作息和 HUD 都挂在这上面 |
| 光影 | `WorldBuilder.update_time()` 每帧按 13 个关键帧插值太阳角度、颜色、强度、环境光、雾、饱和度、路灯；天空是自写的 sky 着色器 `shaders/sky_blend.gdshader`，三张全景图混合 + 缓慢旋转。天空辐照度重算很贵，所以天空参数每 2 游戏分钟才更新一次（天空用 INCREMENTAL 模式） |
| 天气 | `GameState.weather_for(day)` 用天数作种子；`WEATHER_MOD` 乘到光影上；`WeatherFX` 是跟着镜头走的 GPU 粒子雨（1400 根竖直 billboard 雨丝，叠加混合） |
| 风 | `shaders/foliage_sway.gdshader`：导入的哑光材质换成同贴图的着色器，顶点按高度平方摆动，相位来自 `NODE_POSITION_WORLD`，全局 uniform `wind_strength`（晴 1.0 / 多云 1.35 / 雨 2.1）。`WorldBuilder.SWAY` 列出会摆的模型，`spawn()` 时自动替换，同一材质共享一份 |
| 河 | `shaders/water.gdshader`：两层流动噪声、高光条纹、岸边泡沫，顶点小波浪；颜色乘时刻色调 |
| 地块 | `PlotView`：F08 菜地模型 + 按作物摆 1–4 个作物模型（幼苗 C01 → 0.55 倍 → 1 倍），浇水后土色变深、成熟时有呼吸的光斑；状态没变就不重建 |
| 小动物 | `AmbientLife`：麻雀跳、啄、被惊飞，蝴蝶和蜻蜓摆翅；两只漫游猫使用59关节、八权重与九个动画片段，`CatWalker`控制走停与休息，独立头部张望和世界脚掌支撑。慢走对角配合的作者文件、实际蒙皮检查与新旧录像见[猫慢走记录](CAT_NATURAL_WALK_20261007.md) |
| 区域 | 小镇、家（z=400）、农园（x=700）三个区域；`WorldBuilder.set_region()` 只显示玩家所在的那一块 |
| 对话 | `data/dialogue.json`（105 条）+ `scripts/story/dialogue.gd`：按时段、天气、星期、熟悉度、flag、委托、区域、集市筛选，选条件最具体、今天没说过的一条；♥4/♥5 事件优先级 100、只播一次 |

新增的环境声 farm（河水、麻雀、远处的鸣蝉）、night（铃虫、蛙鸣）、rain（雨声和滴水）和音效 flap（麻雀起飞）、hoe（锄地）、pump（手压泵）、harvest（拔菜）同样由 `art/tools/synth_audio.py` 合成（`python synth_audio.py <out> farm night rain`；新音效用 `sfx.build_farm()` 单独渲，不会重渲旧的）。

2D 素材：黄昏和夜晚的天空全景、河对岸远景、20 个农园图标、田中爷爷和小葵的头像都由 codex 生成，`art/tools/process_farm_2d.py` 负责把天空左右接缝接上、抠远景卡片、切图标去白边和黄边、抠头像。

## 11. v0.5：Pixal3D、Blender 程序模型、草地

### Pixal3D（优先使用，自建、免费）

- 服务在局域网 `192.168.10.202:8099`（RTX 4080），通过 skill `pixal3d-image-to-3d` 的客户端调用，一张图生成一个带贴图的 GLB。一次只跑一个任务，一个约 7 分钟（1536 分辨率），队列最多 3 个。`/tmp` 下的 `pix_queue.py` 负责排队、下载，结果放 `art/models/raw/<ID>_pix/model.glb`，记录在 `art/manifests/models_pixal3d.json`。
- 先做了质量对比：用同一张参考图生成手压泵（已有 Hyper3D 版）、迷你番茄和二层人字屋。Pixal3D 的形状和贴图都很接近参考图，和 Hyper3D 相当，所以 v0.5 的 24 个新模型（8 种新作物、商店货架、面包推车、屋台、七夕竹子、12 个农园和街景小道具）全部用 Pixal3D。
- Pixal3D 的网格约 100 万面、4K 贴图，而且是不连续的三角面。Blender 的 decimate 在焊接后停在 5–10 万面（非流形边太多），所以加了 `rebake` 流程（`game_export.py` 里的 `rebake()`）：
  1. 焊接后导出 OBJ，交给 `art/tools/meshlab_decimate.py`（pymeshlab 二次误差边收缩，不保护 UV 和边界）减到目标面数；
  2. 导回 Blender，自动展 UV；
  3. 用 Cycles 把原模型的颜色烘焙到新贴图上（只烘颜色，不带光照）。
  作物 7000 面（胡萝卜叶和麦穗很细，减到 7000 面会碎成散点，这两个用 14000），小道具 8000 面，贴图 1024。
- 朝向和高度都由 `game_assets.json` 的 `fit / size / yaw` 统一处理，和 Hyper3D、混元的模型走同一条导出流程。
- 失败和重试：E01 屋台、G10 商店货架、G11 面包推车三张参考图里小物件很多，1536 分辨率下服务端报 “Inference exited with status 1”（同一时段别的任务都正常）。改用 1024 分辨率、换一个种子各重试一次，manifest 里用 `retry_of` 记着第一次的任务。队列后半段的小道具也改用 1024，每个任务更快。三个模型在 1024 重试后都成功了。
- 游戏里缺哪个 GLB 就跳过哪个（启动时记在 `stats.missing`），所以模型没生成完也能跑测试和演示。

### Blender 程序生成（`art/tools/proc_models.py`）

适合规则结构、需要精确尺寸或要给 Godot 留碰撞面的东西，直接在无界面 Blender 里用代码搭：

| 模型 | 说明 |
| --- | --- |
| P_bridge | 10 米拱桥：26 块桥板沿抛物线排列，桥下纵梁，两侧栏杆和扶手，石砌桥台；单独一条隐藏的“deck”网格给 Godot 做三角网格碰撞 |
| P_farm_gate | 农园入口的木门，小屋顶、两盏红灯笼 |
| P_signpost | 三向路牌，文字由 Godot 的 Label3D 写 |
| P_yagura | 夏祭盆舞台：四柱平台、红白条纹围布、栏杆、屋顶、梯子 |
| P_toro | 灯笼流用的纸灯笼（纸面自发光） |
| P_long_table | 品评会长桌 |
| P_chest | 家里的收纳箱 |
| P_offer_stand | 月见供台和团子 |

材质只用纯色，靠游戏里的卡通光照出效果；8 个模型一共约 4500 面。

### 草地和地面

- `shaders/ground.gdshader` 的 `use_variety`：三张 codex 画的草地贴图（`meadow`、`grass_dark`、`dirt`，先做成左右上下无缝）按世界坐标的两层噪声混合，出现野花斑块、深色草丛和裸土。
- `GrassField`（`scripts/world/grass_field.gd`）：把 codex 画的 8 种草丛/野花切成 4×2 图集（`process_v05_2d.py` 抠掉叶子之间的白底），用十字交叉的双面片 MultiMesh 按区域撒开，排除小路、菜地、建筑和道具；每 16 米一块，55 米外淡出；着色器 `tuft.gdshader` 按实例随机选图、调色、跟着全局风力摆动。农园约 3600 丛，小镇和小院约 840 丛（启动日志里的 `GRASS ... tufts`）。

### 2D 素材（`art/tools/process_v05_2d.py`）

4 张图标表（80 个图标：8 种新种子和作物、10 种调料、24 种料理面包、背包/箱子/洒水壶、节日小物、天气图标、背包标签、等级徽章、日历、锅和烤箱……）、8 张横幅（商店、面包店、厨房、五个节日；裁成 3:1）、草丛图集和 3 张地面贴图。

### 角色

绑定脚本新增 `dance`（盆舞：拍手、左右举手、踏步，循环），6 个角色重新绑定，走路和跑步速度不变。

## 12. v0.6：草叶、纸灯笼、店内、配音、音乐、片头

### 草地（`game/scripts/world/grass_field.gd`、`game/shaders/grass_blade.gdshader`）

v0.5 的草地是照片风格的地面贴图加十字面片草丛，远看像一块平涂的绿布，上面撒着稻草色的贴片，和小路的交界是直线。v0.6 改成：

- **草叶**：一丛是 11–17 片锥形草叶（每片 3 段 + 尖，UV.y 从根 0 到尖 1），三种形状变体，MultiMesh 按 8 米一块分区，38–46 米外按距离淡出。三种风格：lawn（庭院、小院，11–24 cm）、meadow（农园，18–42 cm）、tall（河岸和墙根，45–90 cm，更多枯黄草尖）。农园约 1.2 万丛，小镇约 4000 丛。
- **着色**：`world_vertex_coords`，草叶按地面法线（向上）打光，所以一片草地像一整块柔软的表面而不是一根根线；颜色从根部的深绿过渡到草尖，草尖颜色由世界坐标上的两层噪声在黄绿、蓝绿和少量晒白的暖色之间变化；一侧略暗，像画出来的折痕；少数草尖是枯黄色。
- **风**：沿风向移动的“风带”让一片片草先后弯下去，被风压到的草尖会亮一点（新海诚片子里草地上那种银色的波纹），每片草还有自己的小抖动。全局参数 `wind_strength` 随天气变化；新加的全局参数 `grass_push` 每帧写入玩家位置，0.85 米内的草会往外倒。
- **地面**：`ground.gdshader` 的 `lawn_mode` 用和草叶完全相同的调色函数画地面，颜色取根部和草尖之间偏暗的位置，再加一点刷子笔触，所以草叶之间露出来的地面和远处看不清草叶的草地都和草叶连得上。
- **边缘**：`feather` 参数让平面边缘 0.3 米内的像素按噪声丢掉（`plane_size` 用 instance uniform 传给每个平面），农园小路边缘被草盖住一些，庭院草坪的边也是不规则的；草丛允许伸进路面 14 cm，离路越近草越矮。
- **花**：v0.5 画的 8 种草丛只留下三叶草、蒲公英、紫花和波斯菊，以很低的密度撒在草里。

### 纸灯笼（`art/tools/lantern_textures.py`、`art/tools/proc_models.py`）

- `lantern_textures.py` 画和纸贴图：纸色、斑驳和短纤维，每一圈竹骨一道阴影，两端变暗；红灯笼正反面写“祭”、侧面写“晴町”，白灯笼画红圈“晴”字纹和上下红边，盆提灯画蓝色桔梗和草叶；灯笼流的四面分别是“祈”、莲花、“想”和“晴”字纹。字用的是游戏自带的 OFL 字体霞鹜文楷，没有用系统字体。
- `P_chochin_red / white / bon`：车削出来的灯身，22 道竹骨之间纸面微微内凹（每道骨两行顶点），黑漆上下圈带一道金线、顶盖、铁丝提环和小坠；纸面贴图同时接到发光，所以墨字不会发亮。原点在提环上，Godot 里直接挂在绳子上。每盏约 2400 个三角面。
- `P_toro`：木底座和四个脚、四根角柱、上下框，四面贴图纸，里面一根蜡烛和发光的火苗。
- `P_farm_gate`：两盏白底“晴”灯笼代替原来的红球。
- 一个坑：用 bmesh 新建的 UV 层名字和 Blender 基本体的“UVMap”不一样，`join()` 以后会被丢掉，灯笼流四面的贴图全变成一个像素的颜色。现在建 UV 层时统一命名为“UVMap”。
- Godot 里 `WorldBuilder.hang_chochin()` 挂灯笼，所有挂着的灯笼在 `_process` 里按各自的相位小幅摆动。

### 店内（`game/scripts/world/interior_builder.gd`）

两间店用同一个构建器：8 × 6 米的房间，后墙和两侧墙满高，前墙只有 0.85 米高留出门口（剖面视角能看到里面），隐形的只投影屋顶让阳光从敞开的前面照进来；地板和墙用家里的着色器（木地板、灰泥、白瓷砖），模型进来时换成卡通材质；货架上的商品是 codex 画的 6 × 4 商品贴图集，每件商品是一张贴在薄盒子正面的面片；面包是 Pixal3D 生成的六种面包模型，一层一种。门口、柜台、烤箱、石磨、冷饮柜、冰柜、蛋糕柜都是交互点。

### v0.6 的 Pixal3D 模型

15 个任务（`art/manifests/models_pixal3d_v06.json`）：和子阿姨，店里的柜台、面包架、蛋糕柜、冷饮柜、冰柜、石磨、双层烤箱、商店货架，六种面包。两个没用上：商店货架（I06）在服务端推理失败，烤箱（I01）生成出来是一块发黑的斑驳方块（Pixal3D 对不锈钢和玻璃这种反光的东西不太行），这两个改成 Blender 脚本生成（`P_gondola` 的层高和摆商品的代码完全对得上，`P_deck_oven` 有发光的炉窗、把手、旋钮和数码屏）。

`game_export.py` 的 `rebake()` 加了 `fill_holes()`：烘焙前把目标贴图设成全透明，烘焙后所有没被烘到的像素（UV 岛之间的缝，以及射线没打中原模型的小块）用 push-pull 金字塔从周围填上。以前这些地方是黑色，远处 mipmap 一混就成了模型上的黑斑；和子阿姨的第一版就满身黑洞，现在干净了。

### 和子阿姨

codex 画正反两面的 A 字姿势设定图 → 取正面交给 Pixal3D → `rebake` 到约 2 万面、2048 贴图（Pixal3D 的人物朝向和混元相反，在 `game_assets.json` 里加了 `yaw: 180`）→ `rig_char.py` 自动绑定。走、跑、鞠躬都正常；抬手的动作（欢呼、伸懒腰、盆舞）会把围裙和披在肩上的开衫一起拉起来（生成的网格手臂和身体连在一起，自动权重分不开），所以她的待机动作只用张望和鞠躬，也不参加盆舞。头像是 codex 画的。

### 配音（`art/tools/voice/`）

- **试听选角**：`make_voice_samples.py` 给 8 个角色各做 2–4 个候选：CustomVoice 的预设音色加风格指令；或者“重塑音色”——先用 CustomVoice 说一句参考句，用 ffmpeg 变调改变音色，再让 Base 模型克隆这个音色说台词，这样新台词的语调是自然的而不是被重采样过的。每条都用 Qwen3-ASR 转写回来算字错率。`evidence/voice_samples/index.html` 是试听页（响度统一到 −18 LUFS，可以勾选并复制选择）。第一轮用户选了 7 个角色；春的候选都“不像奶奶”，第二轮 `make_haru_v2.py` 改音色本身：VoiceDesign 模型按文字描述造声音，或者用 WORLD 声码器把年轻女声“变老”（降基频、加慢速抖动和气声、共振峰下移 5–7%）再克隆。用户选了 VoiceDesign 的 V1。选择记录在 `art/manifests/voice_cast.json`。
- **生成全部台词**：`gen_voice_lines.py` 从 `dialogue.json` 和所有脚本里的 `say("谁", "心情", "台词")` 收集台词（运行时拼接的、带 `%` 的跳过），CustomVoice 角色按台词的心情（开心 / 难过 / 惊讶）在风格指令后加一句，克隆音色的角色用各自的参考音频。每句转写回来检查，字错率超过 0.3 就换种子重来（最多三次，留最好的）。一共生成了 545 句；全部完成后只有 6 句超过 0.3，逐条看过都是数字读法（“2011”读成“二零一一”）或同音字（河童 / 合同），没有读错。输出 `game/assets/audio/voice/<角色>/<台词的 md5>.ogg`，游戏里 `Audio.voice()` 用同样的 md5 找文件，所以对话数据不用加任何编号。
- **去掉旁白**：用户试听后指出旁白“你把活动标牌端端正正地贴在公告栏中央……”停顿断错了（读成“贴在公告栏中，央路过的人”——字都对，所以字错率是 0，ASR 检查不出来）。旁白改成只有文字：删掉 106 句旁白配音，`voice_cast.json` 里旁白设为空（生成脚本会跳过），`Audio.voice()` 不再给旁白和地点描写配音。现在是 7 个角色、439 句、约 34 分钟、16 MB。教训：字错率只能查读错字，查不出断句和语气，长句的旁白最容易出这种问题。
- **断句检查和多音字**（`pause_check.py`）：ASR 转写带标点，标点的位置跟着音频里的停顿走。脚本对比原句和转写的断句位置，找出“原句的断句被丢掉、在旁边 2–3 个字处又冒出一个”的句子——也就是停顿挪了位置。剩下的 439 句里查出 4 句（例如田中的“我是习惯了，不来反而睡不着”被读成“习惯了不来，反而……”），现在它是生成脚本的验收条件之一：挪了停顿的版本算比读错字更差，会换种子重来（最多 5 次）。有一句（澪的“活动标牌放在……社区活动中心，门口挂着……”）五次都读成“中心门口，”，把台词改成了“……社区活动中心。那儿的门口挂着一块木牌子，很好认。”
- 同一次检查发现 TTS 不认识“澪”这个字（líng），9 句带澪名字的台词都读成了“木 / 莫 / 秒 / 谬”或者直接吞掉。生成脚本加了读音替换表（`PRON`，澪 → 玲），送进 TTS 的是同音的常用字，文件名仍按原文的 md5 算，游戏里不用改。这 9 句已重新生成。
- **播放**：`GameUI.say()` 显示台词时播放，自动演示会等配音播完再翻页；新的“Voice”总线，说话时音乐压低约 5 dB。

### 音乐（v0.6）

13 个新请求在 `art/manifests/music_minimax/`（七夕、品评会、夏祭、盆舞、花火、灯笼流、月见、农园、夜晚、雨天、店内、回忆、片头），每首两个种子，全部过一遍 `music_vocal_check.py`（demucs 人声分离 + AudioSet 分类）。10 首第一轮就有干净的一版；农园两版都被判成含有人声类的声音（很可能是竖笛主旋律），换成吉他、曼陀林、马林巴的编制重做三版才过；品评会和夜晚的合格版本太短，各补了三版。选中的版本和理由记在 `takes.json`。

### 序章（`art/tools/make_prologue.py`，`scripts/ui/prologue.gd`）

最初的片头是视频：codex 画 6 张关键帧，LTX-2.5 逐张图生视频（1024×576，每段 9.7 秒），加独白、字幕和片头曲后编成 Godot 能播的 Ogg Theora。用户看过后要动漫风，这个视频和它的剪辑、编码工具都删掉了（LTX 和 MiniMax-H3 的对比结论保留在 README 的“视频模型”一节）。

现在的序章：

- **插画**：codex 画 7 张 16:9 动漫风插画（`art/references/v06/prologue_anime/`，提示词在 `art/manifests/prompts/v06/prologue_anime/`），画风写成“日本 TV 动画的一帧：干净的线稿、平涂和两层阴影”，明确不要厚涂、不要写实。每次都附上游戏里空和澪的头像作为人物参考（用 `codex exec -i` 附图，脚本在 `art/tools/codex_gen_ref.sh`），第一张（夏祭回忆）画好后也作为画风参考附给其余 6 张，所以 7 张里的空是同一个人。
- **处理**：`make_prologue.py` 按 `game/data/prologue.json` 的顺序把插画裁成 1920×1080 放进 `game/assets/ui/prologue/`。
- **播放**：`prologue.gd` 用两层 TextureRect 交替：每张按 json 里的 zoom / pan 缓慢推拉（放大量保证不露边），1 秒交叉淡入；字幕在下方渐显，底下垫一条渐变暗带；空的独白就是普通的配音台词（`gen_voice_lines.py` 也读 prologue.json），每张停留“这句的长度 + 2.2 秒”，最后一张多停 2.5 秒；全程放 MiniMax 的片头曲，说话时音乐自动压低。`-- --prologue-only`（从标题画面进，导出包里也能用）播完就退出，用来录 `evidence/prologue.mp4`。
- **读音**：TTS 把“晴町”读得忽对忽错（ASR 听成晴天、晴晴、秦丁……），发音替换表里加了“晴町 → 晴挺”，19 句带“晴町”的台词和序章一起重录了。第二句开头紧接着“晴町”时仍然容易含糊，加了“下了车，”起头。

### codex 并行

v0.6 的 30 张图（6 张片头关键帧（后来随片头视频一起弃用，换成 7 张序章插画）、15 张模型参考图、2 张旧物插图表、2 张徽章表、商品贴图集、和子阿姨头像、两张店内概念图、1 张图标表）8 个一组并行生成；另开一个 codex 任务按 LORE.md 写第三章相关的邻居台词和和子阿姨的台词（60 条），收回后逐条读过再合并进 `dialogue.json`（旁白条目改挂到新的“榉树”交互上）。

## 13. v0.6 模型复查

1. **全部渲染**：150 个 GLB 每个两个角度渲染（`/tmp` 下的 Blender 脚本，EEVEE，420 px），拼成三张总览图挑出最差的一批。
2. **先看是不是导出的问题**：把 Pixal3D 的原始输出和游戏里的版本并排渲染。菜箱、商店货架、面包推车、面包架、柴堆的原始输出还可以，是 `game_export.py` 按 8000 面减面时把细木条减坏了（菜箱变形、推车的轮子没了、面包架少了横档）。这 5 个改成 30000 面、2048 贴图重新导出。
3. **转正**：Pixal3D 是在参考图的相机视角下重建的，参考图是前右 3/4 视角，所以模型在自己的坐标里是斜的（20–65 度）。对每个模型取水平投影的点，在 0–90 度里找外接矩形面积最小的角度，就是它斜了多少；再按 90 度的四个方向各渲一张正面图，对照参考图选出正面，把 `yaw` 写进 `game_assets.json`，导出时先转。15 个方形的模型转了正（小卡车、两个柜台、蛋糕柜、面包架、石磨、货架、推车、屋台、菜箱、手推车、花箱、工具架、柴堆、小祠堂、石灯笼）；圆的（水桶、植物）不用管。古井一开始也被当成圆的漏掉了，它的屋顶架是方的，第二轮补上（转 38 度）。场景里的摆放角度原本就是按“正面朝哪”写的，转正后大多不用改，只挪了卡车和柜台。
4. **重做**：
   - 柜台 I04：旧参考图上有糖罐、小物件，Pixal3D 生成出一根悬空的杆子。让 codex 重画一张只有柜台和收银机的参考图，Pixal3D 1536、种子 7 重做，`min_island` 去掉一个飘着的小瓶子。
   - 收纳箱 P_chest：以前是程序生成的方盒子。codex 画了一只带铁包角和圆锁的木箱，Pixal3D 生成。
   - 冷饮柜 I03、冰柜 I07：Pixal3D 把玻璃和不锈钢做成灰色的一团，改在 `proc_models.py` 里用方块搭柜体，玻璃门 / 玻璃顶是一张贴图平面，贴图是 codex 画的正视饮料架和俯视冰淇淋（带一点自发光，像开着灯）。
   - 第一轮复查时 Hyper3D 用不了（会话里没有 Rodin 工具，Blender MCP 没连上），按“Pixal3D → Hyper3D → Blender”的顺序只用到了第一步和最后一步。之后 `hyper3d-rodin_*` MCP 工具重新连上：上传参考图（预签名 PUT）→ `rodin_generate`（Gen-2.5-Medium，Raw，3 万面）→ `rodin_wait` → 下载 GLB。用 v0.5 的参考图重做了小卡车 D07，质量明显好过 Pixal3D 版（车身、车窗、货箱里的菜都清楚），导出 1.2 万面。Rodin 的模型本来就是摆正的，不用转。
5. 前后对比：`evidence/model_review_v06.jpg`。

### 邻居的活动路线

`NPC.set_roam(key, stops)`：每站 `[位置, 朝向, 动作, 停留秒数]`，第 0 站就是原来的站位。停留时间到了、玩家不在 2.4 米以内，就走向下一站；到站后转身、换站姿或做一次手势。走路时 `_avoid()` 把前方 1.7 米内的玩家和邻居折算成侧向推力，离目标越近推力越小（不然有人站在目标旁边会绕着目标打转）；玩家正挡在前面 0.8 米内时先等最多 1.5 秒。`Main._sync_roams()` 每秒按“今天的节日 / 周六集市”给每个人设置或清空路线；`NPC.freeze` 每帧由 Main 设置（对话、过场、转场、界面、盆舞）。脚本安排的走路（集市开场、节日过场）不受暂停和让路等待影响，一定会走到。自动演示去找某个邻居时先让他 `hold`，停在原地等玩家走过去。测试里默认关掉路线，CROWD 组单独打开检查。

### 店门口掉出地图（v0.6 反馈）

商店和面包店的室内在远处（z = 400）单独搭的。前墙中间留着 1.6 米的门，门外画了一片街面，但地面碰撞体只比房间大 1 米，从门口直接走出去就踩空往下掉，而“掉下去就放回原处”的检查又只在室外生效。改成：

- 从门口走出 0.3 米就自动回到主街（和家的前门一样），按 E 出门照旧；
- 地面碰撞体盖满门外画着的整片街面；
- 掉落保护对所有地方生效：玩家每在地面上站稳 0.4 秒记一次位置，掉到 −3 米以下就放回最后记下的位置（隔得太远就放回这个区域的入口）。
测试 SHOP6 覆盖这几条。

## 14. v0.7.3：模型摆放和穿模怎么系统地查

这一轮用户连着指出了几处“歪”和“穿”：店门口货架后仰、面包推车歪、古井歪、和子阿姨穿进柜台、推车旁边多了一块不相干的招牌、招手时衣服被拉起来。上一轮是一件一件手调的（量一个角度、截图看一眼），调完还是歪。这次把它们分成三类，每类都换成能对全部模型批量跑、跑完有数字的办法。

### 模型自己歪（导出时解决）

- **原因**：Pixal3D 按参考图的相机坐标建模。参考图是略微俯拍的 3/4 视角，出来的模型就整体向后仰一个俯角（10°–30°），同时绕竖轴偏 45°–65°。`yaw` 只修得了后者。
- **怎么量**：“立着”的物理定义是凸包上最大的那个朝下的面贴着地。`art/tools/level_util.py` 取凸包里和竖直向下夹角 40° 以内的面，把共面的合在一起，面积最大的就是底座，它和水平面的夹角就是倾角。四条腿的脚尖、平底、两个轮子加一只支脚都能算对。上一轮试过顶点回归、上下截面质心、主成分分析，对不对称的模型（带顶棚的货架、带把手的推车）结果从 11° 到 37° 都有，不能用。
- **怎么修**：`game_export.py` 导出时自动把底座放平（`level: "auto"`）。底座不到外形投影 15% 的模型（作物、纸灯笼、人物、法棍）没有“底座”这回事，不动；要强制就写 `level: true`。
- **转正**：`squareness()` 对模型下 60% 的高度求最小外接矩形，矩形占外形 90% 以上（方形底座）时，它偏离坐标轴的角度就是 `yaw` 还差多少。
- **检查**：`$BLENDER -b --factory-startup -P art/tools/level_check.py` 量全部 GLB，写 `game/assets/models/_stats/_level.json`（2 秒）。PROPS 测试要求：记录比 GLB 新；底座占 45% 以上的模型倾角 ≤ 2°；方形底座的模型转正 ≤ 2°。

### 摆的位置不对（在建好的世界里普查）

- **原因**：坐标写在 `layout.gd`、`house_builder.gd`、`interior_builder.gd` 的表里，靠目测填。模型换了（放平以后变深）、房间放大了、墙挪了，旧坐标不会跟着动。和子阿姨穿进柜台就是店放大以后她的站位没跟着改。
- **怎么查**：`WorldBuilder.spawn()` 给每个实例打上 `model_id`。`scripts/tests/prop_audit.gd` 在测试里对整个世界（镇、农园、家、两家店）逐个模型用网格本身算，不用包围盒（货架的顶棚、推车的把手会把包围盒撑得很大）：
  1. 落地面（离底 0.3 米以内的部分）的凸包互相重叠 → 两个道具挤在一起；
  2. 楼房的竖直墙面采样点落进道具的外形 → 道具插进楼里；
  3. 道具外形碰到 `Layout.WALLS` 或不属于任何模型的碰撞体（手搭的墙、柜台、壁橱）→ 穿墙；
  4. 往下打射线找地面，底比地面高 4 cm 以上又没有东西托着 → 悬空；低 6 cm 以上 → 陷地。
  植物、动物、挂着的灯笼本来就会交叠或离地，列在 `LOOSE` 里跳过。
- **人站的位置**：店主的站位不要写死在日程里，进店时按 `InteriorBuilder.spec_for(k).keeper` 放；测试量“离这个点多远”，容差 0.6 米。以前的测试是“离房间原点 5 米以内”，错的和对的位置都满足，所以从来没抓到过。
- **不相干的东西挨在一起**（推车旁边的荞麦面招牌）程序判断不了语义，只能靠截图。`shots.gd` 的 `close_*`、`facade_*` 视角挨家店拍一遍。

### 动起来才穿（绑定时解决）

- **原因**：生成的角色是一整块封闭网格，A 字站姿下手臂内侧从腋下起和衣服侧面焊在一起。权重怎么调都没用：同一条边的两个顶点，一个跟手臂走，一个跟身体走，抬手时这条边就被拉成一片布。
- **怎么修**：`rig_char.py` 的 `separate_arms()` 在绑定时，把腋下以下“手臂面”和“身体面”之间的顶点复制一份，手臂的面改用复制出来的顶点，两边各自只跟自己的骨骼走，再给两个开口补上一块面。手臂面的判断除了权重，还要落在手臂骨骼的粗细范围内（手臂顶点到骨骼距离的下四分位 ×1.5，朝身体那侧收紧，封顶 0.05 倍身高），这样贴着手臂的围裙、开衫留在身体上。环境变量 `RIG_SEPARATE_ARMS=0` 可以关掉。
- **检查**：PROPS 测试在 Godot 里把每个角色摆到招手最高点，在 CPU 上算蒙皮，统计被拉长到 3 倍以上的边的总长；修之前 30–208 米，修之后 0.7–6.4 米，阈值 12 米。
- **截图工具**：`shots.gd` 的 `npc_wave`、`npc_wave_close`、`npc_bow`、`npc_cheer` 把 7 个邻居排成一排、定格在手势中间。

### 以后加模型的顺序

1. 导出（自动放平）→ 看 `_stats/<ID>.json` 里的 `lean_src_deg`，大于 5° 的截图确认一下放平后对不对；
2. 跑 `level_check.py`；
3. 写进摆放表以后跑 `-- --only=props`（约 3 分钟）；
4. 用 `shots.gd` 截图看朝向和语义（离谁近、像不像这家店的东西）。

## 15. 店面橱窗：真实陈列室（2026-10-03）

五家店有八个底层开口。`shop_windows.gd` 只放透明玻璃，`shop_displays.gd` 在门面里搭出 2.2 米进深的地板、墙、腰板、窗台、家具和独立商品；`shop_glass.gdshader` 不读取货架或商品图片。傍晚提高实际 OmniLight 的亮度。

开口先从房屋实际网格量出，位置保存在 `ShopWindows.WINDOWS` 与 `art/models/rodin_shop_windows_20261003.json`。`open_shop_display_cavities.py` 使用 `mesh_cavity_clip.py` 裁切开放网格，插值原 UV，保留开口外的框、柱和底部地台。连续布尔在不封闭的生成壳上可能产生残片或误删外墙，不能仅凭 Blender 退出码判断成功。

改 S01/S02/S03/S05/S08 时，先重新生成开口源文件、导出，再跑 `window_aperture_check.py`、`level_check.py` 和原有建筑审计；等待 Godot import 完成后跑 `--only=display`、PROPS 与正面 / 斜侧 / 夜间截图。陈列台与商品应留在玻璃内侧至少 2.5 厘米。S01 两个黄瓜筐另由 `replace_store_cucumbers.py` 按菜台实际坡度拼入导出模型。

小模型参考图由内置 imagegen 生成，Pixal3D 自建服务生成网格，再用 `game_export.py` 定尺、放平、转正、减面和重烘焙；素材原稿与每次任务保留。完整经验及来源见 [小模型拼接与真实橱窗](WINDOW_DISPLAYS_20261003.md)。v0.7.3 旧的室内映射 shader 与图片保留为历史素材，街面陈列不再加载它们。

## 16. v0.7.3：对话头像

codex 可以直接画透明背景。14 张头像一张一张重画（`art/manifests/prompts/v07/portraits/`，附上旧头像那一格当长相参考），`art/tools/cut_portraits.py` 只裁掉空白、缩成 512×512，不再按颜色抠底。以前从奶白底的整张表里抠，和底色接近的衣服会被抠出洞。测试 UI6 检查透明背景和衣服上的洞。

## 17. 官网部署（2026-09-30）

`site/` 已部署到 <https://harumachi.nightc.com/>，服务器 `root@nightc.com`。复用已有的 Podman Caddy 容器，独立域名配置、自动 HTTPS，静态文件放在持久数据卷的 `/data/harumachi/releases/<版本号>/`，用 `current` 软链接切换版本。首次版本是 `20260930-235301`。

更新命令、服务器路径和回滚方法见 [site/README.md](../../site/README.md)。上线前校验所有页面资源引用和 JavaScript 语法、备份现有 Caddy 配置，上传后校验文件摘要，再校验配置并热加载。上线后检查 HTTPS、HTTP 跳转、44 个发布文件的状态和摘要，并用浏览器查看实际画面和控制台。证据保存在 `evidence/site_deploy_20260930/`。

### 壁纸与配乐页（2026-10-01）

页头固定显示“晴町 / 壁纸 / 游戏音乐”。壁纸用内置 imagegen 生成 3 个主题、各 2 种构图，共 6 张，原图和提示词保存在 `art/references/site/wallpapers/`、`art/manifests/prompts/site/wallpapers/`，记录写入 `images_codex.json`。导出 JPG 下载文件和 WebP 预览，不裁剪、不放大；尺寸取实际图片尺寸。

将游戏里的 18 首完整 OGG 配乐复制到 `site/assets/music/`，另用 ffmpeg 转成 192 kbps MP3 供浏览器试听。曲目名、用途、时长和文件地址集中在 `site/assets/library.json`，页面逻辑在 `site/library.js`；曲名也要包含在字体子集里。

验证电脑、手机两种布局，实际点击播放检查音频时间和解码状态、切换页暂停、实际下载 JPG 和 MP3 并校验摘要；检查头部 tab 的键盘切换和直接链接。发布时把 `library.js` 也打进包，上传新版本、校验文件，再原子切换 `current`，不用重新加载 Caddy。证据在 `evidence/site_tabs_20261001/`。


日期追加、旧包路径与当轮验收移到[历史流程记录](history/PIPELINE_HISTORY_20261007.md)，不作为当前构建目录规范。

- 场景质感专项：`--only=scene-quality`共27项；旧版同范围25项失败，新版通过。牌面先测真实表面和倾角，背面文字要避开木柱；墙切低时的牌签应依附家具。木纹按分件长轴取样，玻璃单独保留。声音范围、左右声道和演出落点用实际引擎录音核对，不能只检查播放方法存在。全量1359和解压包200项记录见[场景质感](SCENE_QUALITY_20261008.md)。

- 应用图标：新系统用满幅不透明方形插画与Icon Composer `.icon` 原生目录，避免图片自带圆角/透明留白后再被系统套底板。导出设置为 `application/liquid_glass_icon="res://harumachi.icon"`；`art/tools/export_app_icon.py <选定方形PNG> --evidence <本轮证据目录>` 只做尺寸与备用ICNS封装。import后在临时工程导出，确认Assets.car、Info.plist的CFBundleIconName和备用ICNS，再在Finder实际查看解压应用，不能只核对字节。用 `art/tools/audit_app_icon.py --source game/icon.png --native game/harumachi.icon --bundle <解压应用> --out <证据JSON>` 检查，完整autoplay退出0后替换唯一最新ZIP。沙箱内actool的系统服务错误可能让Godot跳过原生图标，须解决后重导出；新增记录写本轮目录。

## 18. 用实景改绘提升已有场景（2026-10-09）

已有足够元素但质感不足时，先固定机位拍实际游戏，用imagegen改绘整张截图，保留功能与尺度；用户接受后，分别落实形体、材质、植被分布和光影。木作需板缝、厚度、连接与不同新旧程度，植物需疏密、生长和边缘过渡。回到Godot拍同机位和玩家距离近景，补背面、黄昏和夜景；改绘只作为目标，不算游戏运行证据。方法见[广场改绘](PLAZA_PAINTOVER_20261009.md)。

本轮源工程1374项独占全量通过，其中`--only=plaza-quality`8项；新老树仍待原Hyper3D账户登录，桌面新包未交付。

2026-10-10续验：老树采用Hyper3D原始枝干、保留每面UV的物理顶点焊接、减面和独立alpha树冠。先用错误候选证明闭合与实际碰撞回归会失败，再做四面、根部、日夜、独占渲染时钟及完整玩法验收。新的根部必须同时核对居民路线、可用吊点与观察通道，不能只改显示模型。1376项全量及解压包200项通过，当前交付见[广场升级](PLAZA_DELIVERY_20261010.md)。

## 19. 树冠透光与短绒苔藓

`foliage_structure_audit.py`批量测量四种近树，按11:30太阳方向对实际叶片和alpha取441条光线，记录摘要、冠层顶部高差、杉树单叶片边长。用旧模型跑新测试证明其会失败，再用原生截图验收疏密和光斑；光线路径比例不能当成画面照度。

老树的八层苔藓壳体依赖`moss_pile.gdshader`，贴图使用三向采样，绒毛随树皮低频风动，18米外淡出。素材库预览须从原生游戏取图；普通GLB查看器不具备该材质。地形改动须同时检查实际可见三角面和物理地面高度。新增`--only=foliage-depth`8项，当前全量1384项。桌面解压包200项通过，完整记录见[树冠与苔藓](CANOPY_DEPTH_20261010.md)。

## 20. 复用imagegen实景改绘流程

完整方法见[经验总结](IMAGEGEN_SCENE_WORKFLOW.md)。三处公共场景使用六张实景改绘和四项实际素材；真实窗洞要同时检查旧墙框与日照方向，地板缝使用屏幕导数过滤。新增桌面陈设接入`support_surface`和实际表面测量，保持专项与全场普查一致；截图工具离开室内后复位光照和镜头。新增`--only=public-art`15项，包含实际几何光线路径、桌面支持、夜色和通路；旧场景失败14项。1399项全量及解压包200项通过，当轮交付见[三处场景](THREE_PLACES_IMAGEGEN_20261010.md)。

## 公共空间格局与可选生活（2026-10-11）

先做正常场所用途对照与分区图，再让imagegen重排主家具，布局确定后验证走线。四类甜点由单物参考转Pixal3D；直线柜体、玻璃冷柜、咖啡设备和座椅用精确建模。去掉水果塔的生成阴影碎片后再量真实糕底；巴斯克切面朝向与尺寸仍需原生近景。透明图标直接进入ui_kit，牌面中文与价格由游戏绘制。

`PublicRoomLife`组织家具与使用点，`PublicLife`处理阅读、坐下与同份消费，`PublicSeatPose`适配现有Mixamo及自制骨架命名；起身检查真实碰撞，保存安全站位。饮品独立标记，不能误入餐盘食物系统。新增`--only=inhabited`22项，旧场景首批10项全失败，饮品和糕底错误候选另外验证会失败。全量1421项、解压包200项、32场景视角、2商店UI与新旧帧比较通过。记录见[格局与制作](INHABITED_PLACES_REDESIGN_20261010.md)，方法见[imagegen经验](IMAGEGEN_SCENE_WORKFLOW.md)。

工作姿态还要对齐真实操作面：店主在柜台后能通过真实通路走到货架或咖啡机前，按实际工作面转身并伸手。取消后释放对应姿态，旧工作协程不能再清理新一轮工作。两店朝向旧候选失败、修后通过，并补原生工作近景。

## 19. 原生多机位视觉检查（2026-10-11）

`tools/visual_qa.py`支持环境、人物、动物、真实活动与图库；可指定`--project`使用冻结工程。截图阶段不并发Godot，隔离真实存档，日志拒绝SCRIPT ERROR和SHADER ERROR；人工审查按文件SHA核对。角色定相位图与真实移动分开登记，座椅量实际蒙皮鞋底，湖路同时量最高可见面与物理射线。运行时鞋底只用启动缓存的少量极值点，不每帧遍历完整网格。全鞋蒙皮仅在测试/截图帧启用，性能取排除PNG与探针的原生帧。围裙需量足部修正后的真实前后蒙皮，保留自然侧口，完整裤区不能仅用静态极值代表；精确去重、连续数组与局部signedZ下界只改变计算，不改变几何。循环片段结束按实际回绕时间检查，近远挥手每段重新启动并核实际clip和递增时间；鸟虫绘制前跟随机位后再量完整投影，逻辑视口与保存PNG单位分开记录。旧版参考图、当前复拍及最终冻结矩阵分别绑定SHA，复用几何参考需要独立数学/源码审计。`rain-probe`以真实GPU粒子作定距、俯仰和院内外边界8项像素回归，原实现失败5项；测试先预热并同步世界粒子变换，不能用未出生粒子的黑图冒充近景淡出。室内拍照专项通过实际F8/Esc输入核对六处首帧、边界和恢复；共享世界照片渲染与独立活动镜头都不能露出只为固定镜头构图的花园画片。细节见[本轮检查](VISUAL_AUDIT_20261011.md)。
