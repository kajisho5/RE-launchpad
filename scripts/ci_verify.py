#!/usr/bin/env python3
"""アプリを実際に動かした結果を確かめる（scripts/ci_run_app.sh から呼ぶ）。

  ci_verify.py export <padtool verify の結果> <アプリ置き場> [--after-change]
  ci_verify.py change <アプリ置き場>            アプリを1つ足し、1つ消す
  ci_verify.py has-newcomer <書き出し先>        足したアプリのエイリアスができたか（待ち合わせ用）
  ci_verify.py update <padtool verify の結果> <アプリ置き場>
"""
import json
import os
import shutil
import sys
import unicodedata
from pathlib import Path

import make_fixture as fx

UNSORTED = "未分類"


def nfc(text):
    return unicodedata.normalize("NFC", text)


def stem(name):
    name = nfc(name)
    return name[: -len(".alias")] if name.endswith(".alias") else name


def fail(message):
    print(f"::error::{message}")
    sys.exit(1)


def load(path):
    data = json.loads(Path(path).read_text(encoding="utf-8"))
    return {nfc(k): v for k, v in data["folders"].items()}, data.get("manifest")


def check_folder(folders, apps_dir, title, expected_names):
    if title not in folders:
        fail(f"フォルダ「{title}」が無い。あるのは {sorted(folders)}")
    entries = folders[title]
    names = sorted(stem(e["name"]) for e in entries)
    if names != sorted(expected_names):
        fail(f"「{title}」の中身が違う。期待 {sorted(expected_names)}、実際 {names}")
    for entry in entries:
        name = stem(entry["name"])
        if not entry.get("isAlias"):
            fail(f"「{title}/{name}」が Finder のエイリアスになっていない")
        want = os.path.realpath(Path(apps_dir) / f"{name}.app")
        got = os.path.realpath(entry.get("target", ""))
        if nfc(got) != nfc(want):
            fail(f"「{title}/{name}」の指す先が違う。期待 {want}、実際 {entry.get('target')}")


def expected_export():
    missing = set(fx.MISSING)
    folders = {
        title: [name for page in pages for name, ident in page if ident not in missing]
        for title, pages in fx.FOLDERS
    }
    folders[UNSORTED] = [name for name, _ in fx.LOOSE + fx.LATER]
    return folders


def cmd_export(result, apps_dir, after_change=False):
    folders, manifest = load(result)
    expected = expected_export()
    if sorted(folders) != sorted(expected):
        fail(f"フォルダの顔ぶれが違う。期待 {sorted(expected)}、実際 {sorted(folders)}")
    removed_name = next(n for _, pages in fx.FOLDERS for page in pages for n, i in page if i == fx.REMOVED)
    for title, names in expected.items():
        if after_change and removed_name in names:
            # アプリを消した直後。エイリアスはまだあるが、指す先はもう無い
            entries = folders[title]
            if sorted(stem(e["name"]) for e in entries) != sorted(names):
                fail(f"更新の前なのに「{title}」の中身が変わっている")
            stale = next(e for e in entries if stem(e["name"]) == removed_name)
            if "target" in stale and os.path.exists(stale["target"]):
                fail("消したはずのアプリを、エイリアスがまだ指している")
            continue
        check_folder(folders, apps_dir, title, names)
    if not manifest:
        fail("目印のファイルが無い")
    want_seen = {fx.PREFIX + ident for _, ident in fx.all_apps() + fx.LATER}
    if not want_seen <= set(manifest["seen"]):
        fail(f"目印の一覧に足りないアプリがある: {sorted(want_seen - set(manifest['seen']))}")
    print(f"OK: フォルダ {len(folders)} 個、エイリアス {sum(len(v) for v in folders.values())} 個を確認")


def cmd_change(apps_dir):
    name, ident = fx.NEWCOMER
    fx.make_app(Path(apps_dir), name, ident, icons=shutil.which("sips") is not None)
    removed_name = next(n for n, i in fx.all_apps() if i == fx.REMOVED)
    shutil.rmtree(Path(apps_dir) / f"{removed_name}.app")
    print(f"足した: {name} ／ 消した: {removed_name}")


def cmd_has_newcomer(root):
    folder = Path(root) / UNSORTED
    names = {stem(p.name) for p in folder.iterdir()} if folder.is_dir() else set()
    sys.exit(0 if fx.NEWCOMER[0] in names else 1)


def cmd_update(result, apps_dir):
    folders, manifest = load(result)
    expected = expected_export()
    removed_name = next(n for n, i in fx.all_apps() if i == fx.REMOVED)
    for title in expected:
        expected[title] = [n for n in expected[title] if n != removed_name]
    expected[UNSORTED].append(fx.NEWCOMER[0])
    if sorted(folders) != sorted(expected):
        fail(f"フォルダの顔ぶれが違う。期待 {sorted(expected)}、実際 {sorted(folders)}")
    for title, names in expected.items():
        check_folder(folders, apps_dir, title, names)
    if fx.PREFIX + fx.NEWCOMER[1] not in manifest["seen"]:
        fail("足したアプリが、目印の一覧に入っていない")
    print("OK: 新しいアプリを「未分類」に足し、消えたアプリのエイリアスがフォルダから無くなったことを確認")
    trash = Path.home() / ".Trash"
    try:
        in_trash = any(stem(p.name).startswith(removed_name) for p in trash.iterdir())
    except PermissionError:
        # ゴミ箱の中身は、OS の許可が無いと外から見られない
        print("::warning::ゴミ箱の中は見られなかった（OS の許可が無い）。ゴミ箱に入ったことまでは確かめていない")
        return
    if not in_trash:
        fail(f"片付けたエイリアス（{removed_name}）がゴミ箱に無い")
    print("OK: 片付けたエイリアスがゴミ箱にあることを確認")


def main():
    args = sys.argv[1:]
    if not args:
        sys.exit(__doc__)
    command, rest = args[0], args[1:]
    if command == "export":
        cmd_export(rest[0], rest[1], after_change="--after-change" in rest)
    elif command == "change":
        cmd_change(rest[0])
    elif command == "has-newcomer":
        cmd_has_newcomer(rest[0])
    elif command == "update":
        cmd_update(rest[0], rest[1])
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
