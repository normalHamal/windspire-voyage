"""Assemble a clean Godot workspace or the full Windspire production archive.

Use standard Python 3.9+. The Godot package does not need a Blender install.
The Zip64 master includes DCC files, the two projects, books and films.
Everything is streamed, verified from the actual ZIP and installed atomically.
"""
import argparse
import hashlib
import os
import shutil
import sys
import tempfile
import unicodedata
from pathlib import Path, PurePosixPath
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED, ZIP_STORED

BASE = Path(__file__).resolve().parents[1]
HOME = BASE.parent
FOLDER = "Windspire"
README = "00-从这里开始.md"
SUMS = "SHA256SUMS"
TESTS = ("tests/gears.gd", "tests/letters.gd")
COMMON = ("开始巡剑.command", "看岑渡.command", "开始游戏.txt", *TESTS)
GUIDES = ("Credits.txt", "OFL.txt", "巡剑篇说明.txt", "演武场说明.txt")
PROJECTS = ("Lab", "Voyage")
ALL_ART = ("preview", "model", "output", "palette")
NEEDS = (
    "model/Stage/CenDu.Stage.html", "model/Stage/CenDu.Stage.blend", "model/Stage/CenDu.Stage.glb",
    "model/CenDu.fbx", "model/Investiture/授印.html", "model/Dawn/初霁.html",
    "preview/CenDu.mp4", "preview/Visage.mp4", "preview/Voyage.mp4", "preview/Prologue.mp4",
    "preview/Hairpin/双镜.mp4", "preview/双镜.html", "preview/岑渡面貌对照.html",
    "output/pdf/岑渡角色志.pdf", "output/pdf/七钟风土志·巡剑篇.pdf",
)
NO_DEFLATE = {".jpg", ".jpeg", ".png", ".ogg", ".mp4", ".pdf", ".blend", ".npz", ".gz",
              ".zip", ".webp", ".ttf", ".ase"}
BLOCK = 512 * 1024


def require(value, info):
    if not value:
        raise ValueError(info)


def parts(folder):
    """Prune editor import caches, explicit backups, private files and drafts."""
    for current, names, files in os.walk(folder):
        root = Path(current)
        names[:] = sorted(n for n in names if not n.startswith(".") and n not in
                          {"__pycache__", "node_modules", "tmp", "release", "__MACOSX"})
        for n in sorted(files):
            p = root / n
            if n.startswith(".") or n.endswith(("~", ".tmp", ".bak", ".pyc", ".part", ".pyo", ".pending.mp4")):
                continue
            if ".blend" in n and n.rsplit(".blend", 1)[-1].isnumeric():
                continue
            if "校样" not in n:
                yield p


def sources(full):
    yield from (HOME / n for n in COMMON)
    yield from (BASE / n for n in GUIDES)
    for name in PROJECTS:
        yield from parts(BASE / name)
    for p in parts(BASE / "atelier"):
        # Include import, gameplay, controls, camera and regression tools.
        if full or p.suffix in (".gd", ".gdshader", ".gdshaderinc", ".uid") or p.name in (
            "export_lab.py", "pack_lab.py", "pack_studio.py"
        ) or p.parent.name == "voyagegame" and p.suffix in (".md", ".py", ".json", ".cpp"):
            yield p
    if full:
        yield BASE / "README.md"
        yield BASE / "作品集.html"
        for name in ALL_ART:
            yield from parts(BASE / name)
    else:
        yield BASE / "palette/CenDu.png"
        yield BASE / "preview/重构前后-front.jpg"


def landing(full):
    lead = """# 风栖遗境 · 巡剑篇 3.0

![岑渡同机位对照，左侧为旧版，右侧为本版](CenDu/preview/重构前后-front.jpg)

## 玩和改

用 Godot 4.8 标准版导入 [Voyage](CenDu/Voyage/project.godot)，等待资源首次导入，按 F5。打开 [Lab](CenDu/Lab/project.godot) 可以单独检查角色和动作。两个工程各有自己的资源和导入缓存，可分别复制到别处。请保留随附的 .import 和 .uid 文件。

在游戏标题选择「风物鉴赏」。拖动绕看，滚轮拉近，V 换机位，K 切换发式，G 切换视线，Y 看口型与字幕，F 试剑。要直接在角色近景启动，在 CenDu 目录运行以下命令。

~~~sh
godot --path Voyage -- --cen-du
~~~

macOS 也可以双击「开始巡剑.command」或「看岑渡.command」。启动器会查找 /Applications/Godot.app 或命令行中的 godot，可用环境变量 GODOT 指定位置。本包提供源文件，Godot 编辑器、系统证书和导出模板需另行安装。Windows 可以用编辑器打开相同工程。

- [键位、多人分屏与存档](CenDu/Voyage/HOWTO.md)　·　[上手说明](开始游戏.txt)　·　[角色配色](CenDu/palette/CenDu.png)
- [演武场说明](CenDu/演武场说明.txt)　·　[制作与授权](CenDu/Credits.txt)

## 验证

安装 Python 3 和 Godot 4.8，在 CenDu 目录执行以下命令。GODOT 可指定完整的编辑器路径。检查使用独立临时存档和模拟手柄输入。实体手柄映射和震动需要在目标机器核对。

~~~sh
python3 atelier/voyagegame/check.py --engine godot --import-assets
godot --headless --path Lab --import
godot --headless --path Lab -- --self-check
~~~

[回归测试说明](CenDu/atelier/voyagegame/README.md) 中的 .devkit 对应制作机目录，可替换为安装位置。两个项目的导出预设均有 macOS 和 Windows 版本。发布前请配置自己的签名。SHA256SUMS 按解压后的 Windspire 目录计算，在首次导入前校验，导入过程可能重写资源元数据。
"""
    if full:
        lead += """
## 查看作品与制作资料

先打开 [作品集](CenDu/作品集.html)，保留它与 preview、model、output、palette、Lab 和 Voyage 的相对位置。影片、图像、字体和交互页面都在本地。展开 [角色工程指南](CenDu/README.md) 可以直接进入 56 段表演、发式、配色和骨骼检查。原生文件用 Blender 4.5 LTS 打开。

- [岑渡角色志](CenDu/output/pdf/岑渡角色志.pdf)　·　[七钟风土志](CenDu/output/pdf/七钟风土志·巡剑篇.pdf)
- [角色近景与对白](CenDu/preview/Visage.mp4)　·　[演武场实拍](CenDu/preview/CenDu.mp4)　·　[七地实机导览](CenDu/preview/Voyage.mp4)

atelier 收录本次制作脚本。部分雕刻、贴图烘焙、拍摄和印刷脚本使用制作机上的草稿、外部字体或中间缓存。归档保留可编辑场景和成品，省略用于重演历史制作步骤的临时目录和旧版原件。
"""
    return lead.encode("utf-8")


def portable_key(name):
    parts0 = PurePosixPath(name).parts
    require(parts0 and parts0[0] == FOLDER and ".." not in parts0, name)
    require(not any(k in name for k in '\\:*?"<>|\n\r\0'), name)
    for token in parts0:
        require(token == token.rstrip(". "), name)
    return unicodedata.normalize("NFC", name).casefold()


def inventory(full):
    table = {}
    keys = set()
    for file in sources(full):
        name = FOLDER + "/" + file.relative_to(HOME).as_posix()
        key = portable_key(name)
        require(key not in keys, "Duplicate platform filename: " + name)
        keys.add(key)
        require(file.is_file() and not file.is_symlink(), name)
        file.resolve().relative_to(HOME)
        table[name] = file
    required = ["Voyage/project.godot", "Lab/project.godot", "Voyage/assets/CD.glb", "Lab/assets/CD.glb",
                "atelier/voyagegame/check.py", "atelier/recast/booth.gd", "preview/重构前后-front.jpg"]
    for filename in required + (list(NEEDS) if full else []):
        require(FOLDER + "/CenDu/" + filename in table, filename)
    return table


def content(source, target=None):
    h = hashlib.sha256()
    while True:
        piece = source.read(BLOCK)
        if not piece:
            break
        h.update(piece)
        if target is not None:
            target.write(piece)
    return h.hexdigest()


def verify(path):
    with ZipFile(path, "r") as z:
        root = FOLDER + "/"
        checksum = root + SUMS
        names = z.namelist()
        require(len(names) == len({portable_key(p) for p in names}), "Duplicate")
        listed = z.read(checksum).decode("utf-8").splitlines()
        digests = {root + s[66:]: s[:64] for s in listed}
        require(len(digests) == len(listed) and set(digests) == set(names) - {checksum}, "Manifest mismatch")
        for name, h in digests.items():
            with z.open(name, "r") as member:
                require(content(member) == h, name)
        for script in ("看岑渡.command", "开始巡剑.command"):
            require(z.getinfo(root + script).external_attr >> 16 & 0o111, script)
        print("Read back all files, verified CRC and SHA256", len(names), flush=True)


def write(path, table, full, portable=False):
    if portable:
        sys.path.insert(0, str(BASE / 'atelier' / 'recast_pack'))
        from portable import copy_model
    buf = {}
    with ZipFile(path, "w", allowZip64=True, compression=ZIP_DEFLATED, compresslevel=4) as z:
        def add(name, data):
            z.writestr(name, data)
            buf[name] = hashlib.sha256(data).hexdigest()
        add(FOLDER + "/" + README, landing(full))
        total = 0
        for i, (name, source) in enumerate(sorted(table.items()), 1):
            st = source.stat()
            info = ZipInfo.from_file(source, name)
            if source.suffix.lower() not in NO_DEFLATE:
                info.compress_type = ZIP_DEFLATED
                info._compresslevel = 3
            candidate = source
            if full and portable and source.suffix.lower() in ('.blend', '.fbx'):
                candidate = path.parent / ('asset%04d' % i + source.suffix)
                copy_model(source, candidate)
                info.file_size = candidate.stat().st_size
            with candidate.open("rb") as f, z.open(info, "w", force_zip64=info.file_size >= 2**31 - 1) as target:
                buf[name] = content(f, target)
            if candidate != source:
                candidate.unlink()
            require(source.stat().st_mtime_ns == st.st_mtime_ns, "Source changed: " + name)
            total += st.st_size
            if i % 500 == 0 or i == len(table):
                print("Streamed", i, "of", len(table), round(total / 2**20), "MiB", flush=True)
        manifest = "".join(h + "  " + n.split("/", 1)[1] + "\n" for n, h in sorted(buf.items()))
        add(FOLDER + "/" + SUMS, manifest.encode("utf-8"))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--full", action="store_true", help="Add the complete production archive")
    parser.add_argument("--plan", action="store_true")
    parser.add_argument("--portable", action="store_true", help="Mask studio-local absolute paths in verified embedded DCC data")
    parser.add_argument("--verify", type=Path)
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    if args.verify:
        verify(args.verify)
        return
    project = "CenDu-Atelier" if args.full else "Voyage-Source"
    destination = (args.output or BASE / "release" / (project + ".zip")).resolve()
    files = inventory(args.full)
    total = sum(p.stat().st_size for p in files.values())
    print(project, len(files), "inputs,", round(total / 2**20, 2), "MiB", flush=True)
    if args.plan:
        return
    destination.parent.mkdir(parents=True, exist_ok=True)
    require(shutil.disk_usage(destination.parent).free >= total + 1024**3, "Insufficient free space")
    with tempfile.TemporaryDirectory(dir=destination.parent) as tmp:
        partial = Path(tmp) / destination.name
        write(partial, files, args.full, args.portable)
        verify(partial)
        os.replace(partial, destination)
    with destination.open("rb") as src:
        print(content(src), destination.name, destination.stat().st_size, flush=True)


if __name__ == "__main__":
    main()
