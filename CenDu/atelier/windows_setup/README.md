# 《风栖遗境 · 巡剑篇》Windows 安装包

玩家只需接收一个文件 `Windspire-Voyage-3.0.0-Windows-x64-Setup.exe`。双击完成安装后，从桌面或开始菜单打开《风栖遗境 · 巡剑篇》。在开始菜单的 Windspire Voyage 文件夹里点「看岑渡」可以直接看模型，点「操作指南」可以查键位。

## 从发行包构建

在 CenDu 目录下准备已验证的 `release/Voyage-Windows-x64.zip`。构建机需要 Python 3.9 以上版本、NSIS 3.13 和 FFmpeg。可用环境变量 `MAKENSIS` 指定编译器位置。

~~~sh
python3 atelier/windows_setup/assemble.py
~~~

结果位于 `.work/setup21/build`。安装包内含 64 位游戏、两份中文指南、署名与许可文件。安装向导直接使用游戏的多尺寸图标和岑渡渲染图。程序数据已嵌入 Voyage.exe，安装与游玩均不需要联网。安装文件未做数字签名。

## 发布前检查

在独立测试账户安装，核对程序和文档的 SHA-256 与构建目录中的 `payload.json`。可运行下方的自检，再分别从开始菜单打开游戏和角色近景。

~~~powershell
& "$env:LOCALAPPDATA\Programs\Windspire Voyage\Voyage.exe" --headless --quit-after 2400 -- --windspire-check
~~~

默认位置为 `%LOCALAPPDATA%\Programs\Windspire Voyage`。正常安装结束时可选择是否创建桌面快捷方式。静默安装参数为 `/S`，静默模式创建快捷方式但不启动游戏。使用 `/D=` 时请放在最后，路径不加引号。首次安装请选择空目录。重复安装会沿用已登记的位置。

从 Windows 应用列表或安装目录内的 `Uninstall.exe` 卸载。确认开始菜单、桌面和应用列表中的项目都已删除，`%APPDATA%\Windspire Voyage` 下的存档、蓝图和设置仍可使用。完成测试后将通过检查的 Setup.exe 放入 release，只分发该文件。
