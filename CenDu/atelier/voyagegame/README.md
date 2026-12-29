# 巡剑篇 · 开发复查

以下命令在 `Windspire/CenDu` 下运行。需要 Godot 4.8 和 Python 3。录制示范还要用到 FFmpeg 与 FFprobe。本篇玩家操作、存档位置和性能测试见 `Voyage/HOWTO.md`。

## 自动检查

把 `GODOT` 指向编辑器可执行文件。这里给出开发仓库在 macOS 的相对位置。

```sh
export GODOT="$PWD/../../.devkit/Godot.app/Contents/MacOS/Godot"
python3 atelier/voyagegame/check.py --import-assets
```

脚本依序启动无窗口进程，每一项均要求退出成功、得到相应的完成标记，并检查解析失败、运行错误和警告。结果索引写到 `.work/logs/voyage-accept-source.json`，输出文本在同目录。已有导入缓存时可略去 `--import-assets`。

- `--quick` 检查 UI、战斗、武器、受击、镜头、衣装、足底、视线、五槽读写和临时备份恢复。会在独立临时目录测试主存档损坏后的恢复。它不使用玩家的存档。
- `--only wayfinding atlas` 从四个手柄 ID 验证分屏地图、导航、旅行、重连和改编队伍。前者还会走完七条地区委托，复核解封和追踪次序、两种回信、途中保存和队伍能力。后者使用游戏的主界面和四个实际渲染视口。无窗口模式下只检查事件、状态和视口数量，实机截图需按下方说明运行。
- `--only devices` 使用合成的长短型号检查手柄席位和背包标题，验证长名称按实际字宽保留两端，手柄序号独立显示。实际设备名称取决于操作系统。
- `--only shortcuts` 验证菜单主按钮及页脚的实际点击区域、加入与离开、快捷补给、来信翻页、地区追踪、会话退出、手册与建造光标。把笔刷拖过右侧缩放和归位键，核对按钮下方已铺设的地板不会被覆盖或删除。它使用游戏当前绘制出来的按钮中心坐标，修改界面后仍可复测。
- `--only party` 从标题进入本地分屏，依次加入四个手柄、两个键区和键鼠混合手柄，核对出发选项、座位和四套头像的资源。脚本注入的是输入事件。没有接入硬件时，组队仍可复核。
- `--only visitors company lightbox` 复核访客移位、铺地、交谈、独立剧情、5 个蓝图槽与 5 个旅程槽，并从 28 名居民和访客同场的四人冒险进出 F3，确认四个视口的遮挡与绘制标记恢复。可向 `visitors.gd` 的 Godot 参数传入 `-- old-vault=/绝对路径/vault.gd`，额外用未加入访客的旧版 V2 脚本读回并重写每个槽位。
- `--only byways` 校验 14 人远景姿态和逐级简化的三角形数量，确保每套三档共用一个材质，并核对全身轮廓、顶点、脚底与原模型来源。
- 完整检查还会从标题进入「风物鉴赏」，逐一载入行旅 16 项、守军 5 人、行装 21 件、营造 26 件、群岛 11 景、驿物 12 件和草木 7 种，共 98 项。它会试用 14 种行装，核对展示动作、收势和返回标题后的选中状态。无窗口运行不写截图。
- 本轮检查也会切换两种蒙皮方式检查十四名居民、依次模拟一至四人的四十一段行程、恢复通关状态，并完整排演演示视频。原始仓库的 `Windspire/tests/gears.gd` 和 `letters.gd` 若在场，也会加入这轮检查。
- 使用 `python3 atelier/voyagegame/check.py --only folio` 可单独复查鉴赏。也可以一次给出多个名称，例如 `--only motion outfit`。单独复查的索引带有用例名，保留上次完整运行的汇总。鉴赏用例由 `atelier/folio_accept.gd` 执行。
- `check.py --release 可执行文件路径` 在已导出的游戏上运行内置的 `--windspire-check` 检查。macOS 应传入应用包内 `Contents/MacOS` 里的文件。
- 这些用例验证模拟输入、镜头、界面和状态变化。实体手柄热插拔、震动、系统对按键的映射与机器负载对帧率的影响需要在目标设备复核。
- `metrics-3.0.json` 是重构角色后两轮实测记录，方法与结果见 `Voyage/HOWTO.md`。`metrics.json` 留存早期版本数据。

## 单帧查看

按需要把末尾的镜头名换成 `scenes.gd` 或 `screens.gd` 中的选择项。默认写入 `.work/shots`。

```sh
"$GODOT" --path Voyage --no-focus --disable-render-loop --audio-driver Dummy --fixed-fps 60 \
  --script "$PWD/atelier/voyagegame/scenes.gd" -- -high harbor2 launch gateway blades ferry fleet crown quad
"$GODOT" --path Voyage --no-focus --disable-render-loop --audio-driver Dummy --fixed-fps 60 \
  --script "$PWD/atelier/voyagegame/screens.gd" -- title-3 launch inventory gear-jade wear-jade talk-ling
```

实机交互检查需要普通渲染窗口。下面的第一条命令用四个手柄设备号和键鼠事件跑完整界面，第二条只画暂停菜单，可低开销复核各区域全图、局部图、风土志和自建关卡。两者将截图写入指定的复查目录。最后的 `stress` 会扫过 111 个地图位置，检查边缘裁切和多边形绘制，无需为每个位置保存图片。实际硬件连接和振动需要另行实测。

```sh
export ATLAS_REVIEW="$PWD/.work/voyage/letters/field"
"$GODOT" --path Voyage --no-focus --audio-driver Dummy --disable-vsync --max-fps 24 \
  --resolution 1280x720 --script "$PWD/atelier/voyagegame/atlas_journey.gd"
"$GODOT" --path Voyage --no-focus --audio-driver Dummy --disable-vsync --max-fps 24 \
  --resolution 1600x900 --script "$PWD/atelier/voyagegame/atlas_cases.gd" -- \
  early lamps travel travel_zoom team team_zoom entry_zoom west east arena castle lift slope \
  trial custom many court mail spire unlit quest north companions stress
```

### 中文提示与分屏边界

先完成工程导入，再在支持图形界面的机器上运行以下命令。它会在系统临时目录里复制一份工程，用原来的字体和绘制函数度量字宽、行高和点击区域。独立的临时存档会在结束后删除。

```sh
python3 atelier/voyagegame/typeproof.py --all-folio --all-split
```

默认检查 1280 × 720 与 1366 × 768。结果放在 `.work/voyage/typography` 的分辨率子目录中，包含截图、逐页排版记录 `labels.jsonl`、输出日志和 `review.json`。可用 `--sizes 1280x720` 指定窗口，或加 `--brief` 只保留数据。加入 `--strict` 可在出现边界提示时返回失败。七封来信会把实际绘出的正文逐字拼回，核对每行长度、印章上方的行数及文本完整性。去掉 `--all-folio` 时每个鉴赏分类只抽首、中、末三项。去掉 `--all-split` 时只测四人 HUD。

检查包含五个旅程与蓝图槽、七封信、十四位居民及访客、建造工具、手柄重分配、背包、设置、F3 取景和鉴赏。HUD 的低血量、中毒、瞄准边缘与倒地页专为排版检查准备，画面中人物保持原姿态。报告会列出待复核的越界、交叠和同名按钮区域。矩形由文字宽度及字号估算，装饰笔画与世界标签的遮挡还需看原图。

### 邀客造境与留影

```sh
export ATLAS_REVIEW="$PWD/.work/voyage/visitors"
"$GODOT" --path Voyage --no-focus --audio-driver Dummy --resolution 1280x720 \
  --script "$PWD/atelier/voyagegame/company.gd" -- --fullhd
"$GODOT" --path Voyage --no-focus --audio-driver Dummy --resolution 1280x720 \
  --script "$PWD/atelier/voyagegame/byways.gd" -- ling nia ke bai
```

第一条在独立存档下搭建一处有 14 位访客的庭院，进入试玩并与乔翎交谈。随后进入四人远征，让 14 位访客和当地 14 位居民同时出现，轮换四个 F3 拍摄席位。第二条并排复核指定人物。每对的左边是实机人物，右边是制好的单材质造型。文件名以 `stand_` 开头，后缀 `_street` 和 `_far` 对应更远的两个层级。去掉人名即可逐一复核 14 人。

### 组队厅与实机头像

组队厅直接使用岑渡在游戏里的四种织物染色。下面的命令从近景视口逐席拍摄透明肖像，保留 P1 的原始 844 像素，P2 至 P4 生成 384 像素图。默认会先预览到工作目录。需要应用时，给第一条 Godot 命令末尾追加 `-icons`，再用编辑器重新导入。现有 PNG 已随项目提供。

```sh
export PORTRAIT_REVIEW="$PWD/.work/voyage/letters/wardrobe"
"$GODOT" --path Voyage --no-focus --disable-render-loop --audio-driver Dummy --fixed-fps 60 \
  --script "$PWD/atelier/voyagegame/portraits.gd" -- -team
export ATLAS_REVIEW="$PWD/.work/voyage/letters/lobby"
"$GODOT" --path Voyage --no-focus --audio-driver Dummy --resolution 1104x621 \
  --script "$PWD/atelier/voyagegame/party_room.gd" -- --fullhd
```

第二条 Godot 命令保存三组组队大厅实机图。四个手柄、双键区和混合输入分别保存为 `party_pads.png`、`party_keys.png` 和 `party_mixed.png`，均由 1920 × 1080 视口直接输出。在最后追加 `--cards` 可继续打开 F1 手册、翻到战斗和造境两页，再进入工坊的生灵分类检查五名守军。实机图保存为 `handbook.png`、`tools.png` 和 `guards.png`。

手册与造境调色板的六张半身像使用岑渡和五套实机装备。从同一套对话灯光拍摄 768 像素方图，隐藏战斗警示特效和伸入取景框的长兵刃，保留箭袋、盾牌与头饰。每张缩小到 256 像素并保留透明度。下面的命令预览到 `PORTRAIT_REVIEW`，确认取景时可在命令末尾追加 `-- -icons` 写入 `Voyage/art/icons`。

```sh
"$GODOT" --path Voyage --no-focus --disable-render-loop --audio-driver Dummy --fixed-fps 60 \
  --script "$PWD/atelier/voyagegame/role_icons.gd"
```

角色网格已有完整细节和简化版本。只有替换上游模型时，才需要重新运行 `bake_lod.gd`、`bake_residents.gd`。这两支脚本会写入 `Voyage` 中的简化网格。用 `portraits.gd -- -all` 可复查全部近照，加上 `-icons` 会替换书内头像。

若居民的头部、体型或衣服有更换，重新生成居民和造境访客的远景网格。脚本在临时目录编译本地 C++17 工具，按同一姿态制作 14 人的简化网格和共用贴图。三个显示距离各用一份索引，可用八个方向的轮廓投影检查与原模型的差距。玩家运行、编辑或导出现有项目时无需安装编译器。

```sh
GODOT="$GODOT" CXX=clang++ python3 atelier/voyagegame/build_byways.py
python3 atelier/voyagegame/check.py --only byways company
```

## 实机影片

`reel.gd` 为每个镜头准备一次临时行程。切镜之间会设置进度、起点和朝向，镜头内部由脚本提供方向、按键和菜单操作，使用游戏的战斗判定、AI、镜头、分屏、界面和原有混音。建造片段实际放置九个物件并写入蓝图，接着用保存内容开始试玩。

```sh
python3 atelier/voyagegame/film.py sample01 title orbit bag
python3 atelier/voyagegame/encode.py sample01 title orbit bag
```

给出镜头名时只录所选片段，编码后的样片保存在 `.work/voyage/sample01`。完整录制给出全新的目录名并省略镜头名。建议预留 16 GB 临时空间，正式影片检查通过后写入 `preview/Voyage.mp4`。

```sh
python3 atelier/voyagegame/film.py adventure01
python3 atelier/voyagegame/publish.py --recorded adventure01
```

也可直接运行 `python3 atelier/voyagegame/publish.py` 在临时目录录制并编码全片。它会在 .work/voyage/release-capture 留下每章一张实机图和复核报告，再释放本次的逐帧缓存。加 `--keep` 可留下完整原始序列。只想试录标题和环绕镜头时使用 `python3 atelier/voyagegame/publish.py proof`。

录制使用临时工程副本。显示尺寸设为 1920 × 1080，保留原游戏 UI 布局。每帧推进两次 60 Hz 游戏逻辑。相机、骨骼与 UI 的延迟更新完成后，在下一轮起始调用 `RenderingServer.force_draw`。这样即使窗口被遮挡，画面也能继续输出。MovieWriter 的终端自动绘制计数在禁用常规绘制循环时可能显示为零。实际交付依次检查文件编号、可用帧、重复画面、WAV 声道与采样数、视频流参数和全片解码。

首张图片是初始化占位图。有效图片从编号 1 开始，声音从采样 0 开始。每张有效图配 1,600 个 48 kHz 立体声采样，结尾多出的声音舍去。完整演示有 33 个章节，共 6,840 步、3,420 帧，时长 114 秒。输出为 H.264 High、YUV 4:2:0、30 帧/秒和 AAC 双声道。仅在结尾做淡出，沿用游戏原声。

每个录制目录保留 `capture.log`、`cuts.json`、`audit.json` 和 `movie.json`。其中 `cuts.json` 按零起始的视频帧记录每个镜头的起点和长度，事件时间以该镜头内的 60 Hz 模拟步为单位。
