#!/usr/bin/env python3
"""テスト用の架空データを作る（Python の標準ライブラリだけ）。

  make_fixture.py record <種類> <出力フォルダ>   昔の Launchpad の記録ファイル（<出力フォルダ>/db）を作る
      種類: normal（ふつう） wal（未書き込み分つき） empty（フォルダなし） broken（壊れている） schema（表が違う）
  make_fixture.py apps <出力フォルダ> [--without ID,ID] [--with ID=名前,ID=名前] [--icons]
      架空のアプリ（中身は Info.plist と空の実行ファイルだけの .app）を作る。--icons でアイコンも付ける

アプリ名・フォルダ名・Bundle ID はすべて架空。実在の製品とは関係ない。
"""
import argparse
import plistlib
import random
import shutil
import sqlite3
from pathlib import Path

PREFIX = "test.kakuu."

# フォルダ名 → ページごとのアプリ（名前, ID の末尾）。「音あそび」は中が2ページに分かれている。
FOLDERS = [
    ("しごと道具", [[("ソラノート", "soranote"), ("ハネペン", "hanepen"), ("カゾエ表", "kazoehyo"),
                    ("ツヅリ帳", "tsuzuricho"), ("マドグチ便", "madoguchibin")]]),
    ("おえかき", [[("コハク写真室", "kohakushashin"), ("イロミズ", "iromizu"), ("センビキ", "senbiki")]]),
    ("音あそび", [[("ツキミ録音", "tsukimirokuon"), ("ネイロ箱", "neirobako")], [("ハクシュ", "hakushu")]]),
    ("そのほか", [[("トケイ草", "tokeiso"), ("ミズタマ計算機", "mizutamakeisanki")]]),
]
# フォルダに入れていなかったアプリ
LOOSE = [("ヒトヤスミ", "hitoyasumi"), ("カサタテ", "kasatate"), ("ユウヤケ便り", "yuuyakedayori")]
# 記録に載っているが、もう Mac に入っていないアプリ
MISSING = ["senbiki", "hakushu"]
# Launchpad が無くなったあとに入れたアプリ（記録には載っていない）
LATER = [("アトカラ", "atokara")]
# 更新の場面で、あとから入れるアプリと、消すアプリ
NEWCOMER = ("シンイリ", "shin-iri")
REMOVED = "neirobako"

SCHEMA = """
CREATE TABLE items (rowid INTEGER PRIMARY KEY ASC, uuid VARCHAR, flags INTEGER, type INTEGER,
                    parent_id INTEGER NOT NULL, ordering INTEGER);
CREATE TABLE apps (item_id INTEGER PRIMARY KEY, title VARCHAR, bundleid VARCHAR, storeid VARCHAR,
                   category_id INTEGER, moddate REAL, bookmark BLOB);
CREATE TABLE groups (item_id INTEGER PRIMARY KEY, category_id INTEGER, title VARCHAR);
"""
ROOT, FOLDER, PAGE, APP = 1, 2, 3, 4


def all_apps():
    """記録に載っている全部のアプリ（名前, ID の末尾）。"""
    out = [a for _, pages in FOLDERS for page in pages for a in page]
    return out + LOOSE


def installed_apps():
    """いま入っているアプリ（名前, ID の末尾）。"""
    return [a for a in all_apps() if a[1] not in MISSING] + LATER


def rows(with_folders=True):
    """items / apps / groups の行を作る。番号はわざと並び順と関係ない値にする。"""
    rng = random.Random(7)
    ids = list(range(100, 400))
    rng.shuffle(ids)
    items, apps, groups = [], [], []

    def add(kind, parent, ordering):
        rowid = ids.pop()
        items.append((rowid, f"UUID-{rowid}", 0, kind, parent, ordering))
        return rowid

    def add_app(app, parent, ordering):
        rowid = add(APP, parent, ordering)
        apps.append((rowid, app[0], PREFIX + app[1], None, None, 0.0, None))

    items.append((1, "ROOT", 0, ROOT, 0, 0))
    groups.append((1, None, None))
    pages = []
    for ordering in range(2):
        page = add(PAGE, 1, ordering)
        groups.append((page, None, None))
        pages.append(page)

    # 1ページ目：アプリ、フォルダ2つ、アプリ ／ 2ページ目：フォルダ2つ、アプリ
    layout = [
        (pages[0], [("app", LOOSE[0]), ("folder", 0), ("folder", 1), ("app", LOOSE[1])]),
        (pages[1], [("folder", 2), ("folder", 3), ("app", LOOSE[2])]),
    ]
    for page, entries in layout:
        for ordering, (kind, value) in enumerate(entries):
            if kind == "app":
                add_app(value, page, ordering)
            elif with_folders:
                title, inner_pages = FOLDERS[value]
                folder = add(FOLDER, page, ordering)
                groups.append((folder, None, title))
                for inner_ordering, inner_apps in enumerate(inner_pages):
                    inner = add(PAGE, folder, inner_ordering)
                    groups.append((inner, None, None))
                    for app_ordering, app in enumerate(inner_apps):
                        add_app(app, inner, app_ordering)

    for table in (items, apps, groups):
        rng.shuffle(table)  # 入れる順番にも頼らせない
    return items, apps, groups


def insert(conn, with_folders=True):
    items, apps, groups = rows(with_folders)
    conn.executemany("INSERT INTO items VALUES (?,?,?,?,?,?)", items)
    conn.executemany("INSERT INTO apps VALUES (?,?,?,?,?,?,?)", apps)
    conn.executemany("INSERT INTO groups VALUES (?,?,?)", groups)
    conn.commit()


def make_record(kind, out):
    out.mkdir(parents=True, exist_ok=True)
    db = out / "db"
    for stale in (db, Path(str(db) + "-wal"), Path(str(db) + "-shm")):
        if stale.exists():
            stale.unlink()

    if kind == "broken":
        db.write_bytes(b"this is not a database. " * 200)
    elif kind == "schema":
        conn = sqlite3.connect(db)
        conn.execute("CREATE TABLE memo (id INTEGER PRIMARY KEY, body TEXT)")
        conn.execute("INSERT INTO memo (body) VALUES ('kakuu')")
        conn.commit()
        conn.close()
    elif kind in ("normal", "empty"):
        conn = sqlite3.connect(db)
        conn.executescript(SCHEMA)
        insert(conn, with_folders=(kind == "normal"))
        conn.close()
    elif kind == "wal":
        # 表だけ本体に書き、中身は -wal に残したままの状態を作る
        work = out / "work"
        work.mkdir(exist_ok=True)
        live = work / "db"
        conn = sqlite3.connect(live)
        conn.execute("PRAGMA journal_mode=WAL")
        conn.execute("PRAGMA wal_autocheckpoint=0")
        conn.executescript(SCHEMA)
        conn.commit()
        conn.execute("PRAGMA wal_checkpoint(TRUNCATE)")
        insert(conn)
        for suffix in ("", "-wal", "-shm"):  # つないだまま写す（閉じると -wal が本体に書き込まれる）
            shutil.copyfile(str(live) + suffix, str(db) + suffix)
        conn.close()
        shutil.rmtree(work)
        if Path(str(db) + "-wal").stat().st_size == 0:
            raise SystemExit("wal fixture: -wal is empty")
    else:
        raise SystemExit(f"unknown kind: {kind}")
    print(db)


ICON_HUES = [205, 18, 150, 268, 42, 184, 338, 224, 96, 0, 30, 164, 250]


def icon_png(seed, size=512):
    """架空アプリのアイコン（角の丸い四角に、白い図形）を PNG で作る。標準ライブラリだけ。"""
    import colorsys
    import struct
    import zlib

    hue = ICON_HUES[seed % len(ICON_HUES)] / 360
    top = [int(c * 255) for c in colorsys.hls_to_rgb(hue, 0.62, 0.62)]
    bottom = [int(c * 255) for c in colorsys.hls_to_rgb(hue, 0.42, 0.62)]
    margin, radius = size * 0.1, size * 0.18
    low, high = margin, size - margin
    glyph = seed % 4
    center = size / 2
    rows = []
    for y in range(size):
        t = (y - low) / (high - low)
        base = [int(top[i] + (bottom[i] - top[i]) * min(max(t, 0), 1)) for i in range(3)]
        row = bytearray([0])
        for x in range(size):
            inside = low <= x < high and low <= y < high
            if inside:  # 角を丸める
                cx = min(max(x, low + radius), high - radius)
                cy = min(max(y, low + radius), high - radius)
                inside = (x - cx) ** 2 + (y - cy) ** 2 <= radius ** 2
            if not inside:
                row += b"\x00\x00\x00\x00"
                continue
            dx, dy = x - center, y - center
            if glyph == 0:
                white = size * 0.12 <= (dx * dx + dy * dy) ** 0.5 <= size * 0.19
            elif glyph == 1:
                white = abs(dx) <= size * 0.15 and abs(dy) <= size * 0.15
            elif glyph == 2:
                white = -size * 0.17 <= dy <= size * 0.15 and abs(dx) <= (dy + size * 0.17) * 0.6
            else:
                white = abs(dx) <= size * 0.18 and (abs(dy) % (size * 0.12)) <= size * 0.035 and abs(dy) <= size * 0.16
            row += bytes([255, 255, 255, 255] if white else base + [255])
        rows.append(bytes(row))

    def chunk(kind, data):
        body = kind + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    header = struct.pack(">IIBBBBB", size, size, 8, 6, 0, 0, 0)
    return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header) + chunk(b"IDAT", zlib.compress(b"".join(rows), 6)) + chunk(b"IEND", b"")


def make_app(folder, name, ident, icons=False):
    """架空のアプリを作る。icons を付けると、アイコンも作る（Mac の sips が要る）。"""
    import subprocess

    contents = folder / f"{name}.app" / "Contents"
    (contents / "MacOS").mkdir(parents=True, exist_ok=True)
    stub = contents / "MacOS" / "stub"
    # 起動されたら印のファイルを残す（「ひらく画面」から本当に開けたかを確かめるのに使う）
    stub.write_text('#!/bin/sh\n: > "$(dirname "$0")/../launched"\nsleep 3\nexit 0\n')
    stub.chmod(0o755)
    info = {
        "CFBundleIdentifier": PREFIX + ident, "CFBundleName": name, "CFBundlePackageType": "APPL",
        "CFBundleExecutable": "stub", "CFBundleShortVersionString": "1.0",
    }
    if icons:
        resources = contents / "Resources"
        resources.mkdir(exist_ok=True)
        png = resources / "icon.png"
        png.write_bytes(icon_png(sum(ident.encode())))
        subprocess.run(["sips", "-s", "format", "icns", str(png), "--out", str(resources / "AppIcon.icns")],
                       check=True, stdout=subprocess.DEVNULL)
        png.unlink()
        info["CFBundleIconFile"] = "AppIcon"
    with open(contents / "Info.plist", "wb") as f:
        plistlib.dump(info, f)
    return contents.parent


def make_apps(out, without, extra, icons=False):
    out.mkdir(parents=True, exist_ok=True)
    skip = set(without)
    for name, ident in installed_apps() + extra:
        if ident not in skip:
            print(make_app(out, name, ident, icons))


def main():
    parser = argparse.ArgumentParser()
    sub = parser.add_subparsers(dest="command", required=True)
    record = sub.add_parser("record")
    record.add_argument("kind")
    record.add_argument("out", type=Path)
    apps = sub.add_parser("apps")
    apps.add_argument("out", type=Path)
    apps.add_argument("--without", default="")
    apps.add_argument("--with", dest="extra", default="")
    apps.add_argument("--icons", action="store_true")
    args = parser.parse_args()
    if args.command == "record":
        make_record(args.kind, args.out)
    else:
        extra = [tuple(reversed(pair.split("=", 1))) for pair in args.extra.split(",") if pair]
        make_apps(args.out, [x for x in args.without.split(",") if x], extra, args.icons)


if __name__ == "__main__":
    main()
