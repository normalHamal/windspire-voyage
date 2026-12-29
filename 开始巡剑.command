#!/bin/sh
set -eu
cd "$(dirname "$0")/CenDu"
if [ -d release/Voyage.app ]; then
    if [ "$#" = 0 ]; then exec open "$PWD/release/Voyage.app"; fi
    exec open -n "$PWD/release/Voyage.app" --args -- "$@"
fi
engine="${GODOT:-$PWD/../../.devkit/Godot.app/Contents/MacOS/Godot}"
if [ ! -x "$engine" ]; then engine=/Applications/Godot.app/Contents/MacOS/Godot; fi
if [ ! -x "$engine" ]; then engine="$(command -v godot || true)"; fi
if [ ! -x "$engine" ]; then
    printf '请安装 Godot 4.8 后打开 CenDu/Voyage/project.godot，或者解压巡剑篇的 macOS 发行包。\n'
    exit 1
fi
if [ ! -e Voyage/.godot/imported ]; then
    printf '正在导入风栖遗境的游戏资源。\n'
    "$engine" --path "$PWD/Voyage" --headless --import
fi
exec "$engine" --path "$PWD/Voyage" -- "$@"
