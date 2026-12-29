# 风栖遗境 · 巡剑篇

四百年前寄出的七封信，收信人都是你。带上剑「霰」，从长风驿出发，替消失的归汀城找回七枚印信。

**[下载 Windows x64 安装包 · 3.0.0 · 491.5 MB](https://github.com/normalHamal/windspire-voyage/releases/download/v3.0.0/Windspire-Voyage-3.0.0-Windows-x64-Setup.exe)**　·　[版本说明与校验值](https://github.com/normalHamal/windspire-voyage/releases/tag/v3.0.0)　·　[游戏官网](https://windspire.pagey.site/)

![岑渡站在云海之上，远望七地](https://windspire.pagey.site/images/share.jpg)

## 第一次启程

1. 在 64 位 Windows 上下载文件名以 `Setup.exe` 结尾的安装程序。此版本尚未进行数字签名，系统可能提示发布者未知。请先核对下方的 SHA-256，如不一致请勿运行。
2. 双击安装，完成后从桌面或开始菜单打开「风栖遗境 · 巡剑篇」。安装和游玩都可以离线进行。
3. 选择「启程巡剑」，靠近旅伴按 **E**，点亮第一盏风灯。按 **F1** 查看操作，**M** 打开地图，**F5** 保存。
4. 与朋友同游时，在标题页选择「本地分屏」，每位同伴按手柄 **A** 加入。支持同一台电脑上 2 至 4 人游玩。

[快速上手](开始游戏.txt)　·　[按键、分屏、造境与存档](CenDu/Voyage/HOWTO.md)

<details>
<summary>核对 Windows 安装包</summary>

在下载文件夹中打开 PowerShell，运行下方命令。

```powershell
Get-FileHash .\Windspire-Voyage-3.0.0-Windows-x64-Setup.exe -Algorithm SHA256
```

文件大小为 491,488,597 字节。核对输出的 64 位十六进制值，可忽略字母大小写。

```text
aeecb4308032ac3b7fbccebf43b76c1dc7a7e7569233e9f401ef842bfd8c1572
```

</details>

## 运行源码

[下载 3.0.0 源码 ZIP](https://github.com/normalHamal/windspire-voyage/archive/refs/tags/v3.0.0.zip) 或克隆此仓库。完整解压后，用 **Godot 4.8 标准版**导入下表中的工程。等待首次资源导入完成，再按 **F5**。模型、关卡、音频和字体都随工程提供，运行游戏无需安装 Blender。

| 工程 | 用途 |
| --- | --- |
| [CenDu/Voyage/project.godot](CenDu/Voyage/project.godot) | 主游戏，含七地冒险、本地分屏、造境工坊和风物鉴赏 |
| [CenDu/Lab/project.godot](CenDu/Lab/project.godot) | 岑渡演武场，独立查看角色、装备和动作 |

两个工程相互独立。请保留各自的 `.import` 和 `.uid` 文件。源码与运行资源的校验清单见 [SHA256SUMS](SHA256SUMS)，请在首次导入前校验。导入后引擎可能重写资源元数据。

## 测试与打包

需要 Python 3.9 或更高版本。下方命令在 macOS 或 Linux 的终端中执行，假设 `godot` 已在 PATH 中。也可以将环境变量 `GODOT` 设为可执行文件的完整路径。

```sh
cd CenDu
python3 atelier/voyagegame/check.py --engine godot --import-assets
godot --headless --path Lab --import
godot --headless --path Lab -- --self-check
```

要生成 Windows x64 安装包，先为 Godot 4.8 安装对应的导出模板，并准备 FFmpeg 和 NSIS 3.13。继续在 `CenDu` 目录执行下列命令。

```sh
# macOS 上请为打包工具使用系统支持的 UTF-8 区域设置
if [ "$(uname -s)" = Darwin ]; then export LC_ALL=en_US.UTF-8; fi
PROJECT=Voyage python3 atelier/export_lab.py Windows
PROJECT=Voyage python3 atelier/pack_lab.py Windows-x64
python3 atelier/windows_setup/assemble.py
```

安装程序输出到 `.work/setup21/build/`，免安装版输出到 `release/`。可使用 `TEMPLATES` 指定导出模板目录、`MAKENSIS` 指定 NSIS 编译器路径。新构建文件应单独校验，页面上的安装包校验值对应已发布的文件。

[回归测试说明](CenDu/atelier/voyagegame/README.md)　·　[安装向导与卸载检查](CenDu/atelier/windows_setup/README.md)

## 制作与许可

本仓库收录《巡剑篇》3.0.0 的 Godot 工程、运行资源、测试与 Windows 安装包构建脚本。原始美术制作工程、工具缓存、导出模板和本机签名材料未随仓库发布。

[制作与素材来源](CenDu/Credits.txt)　·　[Godot 与第三方组件](CenDu/Voyage/NOTICE.txt)　·　[字体许可](CenDu/OFL.txt)　·　[信纸字体许可](CenDu/Voyage/desk/OFL.txt)。项目原创内容尚未指定统一的开源许可证，第三方内容保留各自的许可说明。
