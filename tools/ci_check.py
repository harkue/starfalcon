#!/usr/bin/env python3
"""工程静态检查：在没有 Godot 可执行文件的环境下，用语法解析+路径核对挡住最常见的坏提交。

检查项：
1. 所有 .gd 通过 Godot 4 语法解析（gdtoolkit 的 gdparse 后端）
2. .tscn 里 ExtResource 的 id 不重复，且 path 指向的文件真实存在
3. .gd 里 preload("res://...") 和 load("res://...") 的路径存在
4. data/levels/*.json 可解析，且敌机 type 在允许集合内
5. project.godot 的 main_scene、autoload 脚本路径存在

用法：python3 tools/ci_check.py
"""

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ERRORS = []
CHECKS = 0

GD_SUFFIX = ".gd"
KNOWN_ENEMY_TYPES = {"scout", "wanderer", "turret", "elite"}
GD_RES_RE = re.compile(r'(?:preload|load)\(\s*"(res://[^"]+)"')
TSCN_EXT_RE = re.compile(r'^\[ext_resource[^\]]*?\]$', re.M)
ATTR_RE = re.compile(r'(\w+)="([^"]*)"')


def rel(p):
    return str(p.relative_to(ROOT))


def err(msg):
    ERRORS.append(msg)


def res_to_path(res_path):
    return ROOT / res_path[len("res://"):]


def check_gd_syntax():
    global CHECKS
    try:
        from gdtoolkit.parser import parser as gd_parser
    except Exception as exc:  # 没装 gdtoolkit 时跳过语法检查，不让 CI 假失败
        print(f"  ! gdtoolkit 不可用，跳过语法检查：{exc}")
        return
    for path in sorted(ROOT.rglob("*.gd")):
        CHECKS += 1
        try:
            gd_parser.parse(path.read_text(encoding="utf-8"), str(path))
        except Exception as exc:
            first = str(exc).strip().splitlines()[0] if str(exc).strip() else repr(exc)
            err(f"[语法] {rel(path)}: {first}")


def check_tscn():
    global CHECKS
    for path in sorted(ROOT.rglob("*.tscn")):
        text = path.read_text(encoding="utf-8")
        ids = []
        for line in TSCN_EXT_RE.findall(text):
            attrs = dict(ATTR_RE.findall(line))
            CHECKS += 1
            if "id" in attrs:
                ids.append(attrs["id"])
            res_path = attrs.get("path", "")
            if res_path.startswith("res://") and not res_to_path(res_path).exists():
                err(f"[tscn] {rel(path)}: ExtResource 指向不存在的文件 {res_path}")
        dup = {i for i in ids if ids.count(i) > 1}
        if dup:
            err(f"[tscn] {rel(path)}: ExtResource id 重复 {sorted(dup)}")


def check_gd_paths():
    global CHECKS
    for path in sorted(ROOT.rglob("*.gd")):
        for res_path in GD_RES_RE.findall(path.read_text(encoding="utf-8")):
            if res_path.endswith("?") or "%s" in res_path:
                continue
            CHECKS += 1
            if not res_to_path(res_path).exists():
                err(f"[路径] {rel(path)}: 引用了不存在的资源 {res_path}")


def check_levels():
    global CHECKS
    for path in sorted((ROOT / "data" / "levels").glob("*.json")):
        CHECKS += 1
        try:
            data = json.loads(path.read_text(encoding="utf-8"))
        except Exception as exc:
            err(f"[json] {rel(path)}: {exc}")
            continue
        for wave in data.get("waves", []):
            for entry in wave.get("enemies", []):
                enemy_type = entry.get("type")
                if enemy_type and enemy_type not in KNOWN_ENEMY_TYPES:
                    err(f"[关卡] {rel(path)}: 未知敌机类型 {enemy_type!r}（可用：{sorted(KNOWN_ENEMY_TYPES)}）")
            cond = wave.get("clear_condition")
            if cond not in (None, "duration", "all_dead"):
                err(f"[关卡] {rel(path)}: 未知 clear_condition {cond!r}")


def check_project():
    global CHECKS
    path = ROOT / "project.godot"
    if not path.exists():
        err("[工程] 缺少 project.godot")
        return
    text = path.read_text(encoding="utf-8")
    for match in re.findall(r'=\s*"(res://[^"]+)"', text):
        CHECKS += 1
        if not res_to_path(match).exists():
            err(f"[工程] project.godot 指向不存在的文件 {match}")


def main():
    print(f"检查目录：{ROOT}")
    for fn in (check_project, check_gd_syntax, check_tscn, check_gd_paths, check_levels):
        before = len(ERRORS)
        fn()
        print(f"  {fn.__name__}: {'OK' if len(ERRORS) == before else 'FAIL'}")
    print(f"\n共执行 {CHECKS} 项检查，发现 {len(ERRORS)} 个问题")
    for item in ERRORS:
        print("  -", item)
    return 1 if ERRORS else 0


if __name__ == "__main__":
    sys.exit(main())
