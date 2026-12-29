# 归汀山庭

把整个 `nature/` 保留在 Godot 工程的 `res://nature/`。所有模型以米为单位，Y 轴向上，建筑的正面朝向局部负 Z，放置角度用弧度。随附模型、贴图、压缩网格与导入设置，首次打开工程时由 Godot 建立导入缓存。素材作者与授权见 [CREDITS.md](CREDITS.md)。

## 布置示例

将下列函数放入已加入场景树的 Node3D 脚本。植物和建筑分别在放置完毕后调用一次 `build()`。

```gdscript
func wooded_gate():
 var grove = preload("res://nature/grove.gd").new()
 var shrine = preload("res://nature/architecture.gd").new()
 add_child(grove)
 add_child(shrine)
 grove.initialize(7391)
 grove.pine(Vector3(7, 0, 9), 13.5, .4)
 grove.ash(Vector3(-8, 0, 7), 9.8, 1.8)
 grove.fern(Vector3(-6, 0, 6), 1.5)
 grove.rock(Vector3(-5, 0, 6), 1.4, .61)
 grove.grass(Vector3(-5, 0, 6), 1.1, 18)
 grove.leaves(Vector3(-5, .008, 6), 1.4, 7)
 grove.build()
 shrine.gate(Vector3(0, 0, 15), 0.)
 shrine.fixture("banner", Vector3(-5, 0, 10))
 shrine.tower(Vector3(-14, -3, 35), 1., .7, false, true)
 shrine.build()
```

## 模块

- `grove.gd` 中的松树、杉树与秋树使用高度参数。苔岩、树桩、蕨与藤蔓使用倍率。草和落叶按半径与簇数分布。默认以 18 米网格批处理并启用轻量模型。近景特写可在放置前将 `compact` 设为 `false`。远处林带可先将 `cast` 设为 `false` 以节省阴影绘制。
- `architecture.gd` 提供门楼 `gate`、山廊 `passage`、塔楼 `tower` 与小件 `fixture`。小件可选 `wall`、`ruin`、`stela`、`lamp`、`brazier`、`banner`、`rail`、`barrier`。弧形石栏与链障各占半径 9.92 米的圆周 18 度。塔楼的 `far` 参数启用保留轮廓的远景模型。
- 植被和建筑脚本通过 `placed(label, geometry, poses)` 传递渲染实例的本地变换。可在项目中接入碰撞体。归汀的实际移动、镜头边界和五锣命中判定由 `src/trial.gd` 处理。
- `masonry.gd` 提供世界坐标三向投影材质 `wall`、`ashlar`、`stone`、`timber`、`rock`、`tiles`，参数依次为贴图覆盖米数、颜色和苔藓生长量。
- `air.gd` 的 `morning()` 初始化日光和天空。将相机的 `environment` 指向其 `view`。用 `highlands.gd` 的 `valley()` 生成远山与针叶林。
- `beacons.gd` 提供 `flare()` 与 `firelight()`，布置完后调用 `build()`。通过 `advance(t)` 传入累计秒数。用 `sunbeams.gd` 的 `initialize()`、`bundle()` 和 `build()` 按日光方向布置林间光束及花粉。每个视口各自计算光束横截面和亮度。

## 重新生成

下列命令以 `Windspire/CenDu/` 为当前目录，使用 Python 3 和 Godot 4.8 编辑器。仅在修改模型来源后需要执行。项目内已经包含生成结果。

```sh
python3 atelier/forest_plants.py
python3 atelier/forest_ivy.py
python3 atelier/forest_shrine.py
python3 atelier/forest_passage.py
python3 atelier/forest_fixtures.py
python3 atelier/forest_gong.py
godot --headless --path Lab --editor --import
python3 atelier/forest_import.py
godot --headless --path Lab --editor --import
godot --headless --path Lab --script "$PWD/atelier/forest_lod.gd"
```

## 检查

```sh
godot --headless --path Lab --script "$PWD/atelier/labtest.gd"
godot --headless --path Lab --script "$PWD/atelier/forest_qa.gd" -- forestQa check
```

第一条覆盖角色动作、连击、受击、模式切换与打光恢复。第二条检查庭院几何净距、角色与锣的碰撞、近墙相机、锣受击后的复位、落叶物理和返回角色观赏界面后的渲染状态。

在有图形设备的环境中，实机预览与性能记录可分别使用 `views`、`details`、`borders` 和 `profile`。预览截图输出到 `.work/shots/`。

```sh
mkdir -p .work/shots
godot --path Lab --no-focus --fixed-fps 60 --disable-vsync --disable-render-loop --script "$PWD/atelier/forest_qa.gd" -- forestQa views
```

