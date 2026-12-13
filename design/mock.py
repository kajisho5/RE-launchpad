#!/usr/bin/env python3
"""デザイン案の画面見本（SVG）を作る。標準ライブラリだけで動く。

使い方: python3 design/mock.py  → design/out/*.svg
PNG にするには: rsvg-convert -z 2 design/out/a.svg -o design/out/a.png
アプリ名・フォルダ名はすべて架空。
"""
from pathlib import Path
from xml.sax.saxutils import escape

OUT = Path(__file__).parent / "out"
W, H = 920, 640
FONT = "Noto Sans CJK JP, Noto Sans JP, sans-serif"

# 色の決まり（正常なときは地と文字の色だけ。手を出す所にだけ色）
BG = "#FFFFFF"      # 地
PANE = "#F4F4F2"    # 面
LINE = "#DEDEDA"    # 罫線
INK = "#1D1D1F"     # 文字
SUB = "#6B6B70"     # 補足の文字
WARN = "#A85A00"    # 注意（消えたアプリ）
WARN_BG = "#FFF4E0"
STOP = "#B3261E"    # 停止（同じ名前のフォルダ）
STOP_BG = "#FDECEA"
ACT = "#0A62C9"     # 押せる所

FOLDERS = [
    ("しごと道具", ["ソラノート", "ハネペン", "カゾエ表", "ツヅリ帳", "マドグチ便"]),
    ("おえかき", ["コハク写真室", "イロミズ", "センビキ"]),
    ("音あそび", ["ツキミ録音", "ネイロ箱", "ハクシュ"]),
    ("そのほか", ["トケイ草", "ミズタマ計算機"]),
]
MISSING = {"センビキ", "ハクシュ"}   # 異常の見本：もう Mac に入っていない
CONFLICT = "音あそび"                # 異常の見本：書き出し先に同じ名前がある
DEST = "ホーム ▸ アプリの分類"

ALL_APPS = [a for _, apps in FOLDERS for a in apps]
ICON_FILL = ["#5B7F95", "#B0705A", "#6E8B5E", "#8A6FA0", "#B79A4A", "#4F8F8B", "#9A5B73"]


def t(x, y, s, size=13, fill=INK, weight=400, anchor="start"):
    return (f'<text x="{x}" y="{y}" font-size="{size}" fill="{fill}" '
            f'font-weight="{weight}" text-anchor="{anchor}">{escape(s)}</text>')


def icon(x, y, s, name, missing=False):
    """アプリのアイコン（本番では実物のアイコンが入る）。消えたものは点線の空枠。"""
    r = s * 0.23
    if missing:
        return (f'<rect x="{x+.75}" y="{y+.75}" width="{s-1.5}" height="{s-1.5}" rx="{r}" fill="{WARN_BG}" '
                f'stroke="{WARN}" stroke-width="1.5" stroke-dasharray="4 3"/>'
                f'<path d="M{x+s*.36} {y+s*.36} L{x+s*.64} {y+s*.64} M{x+s*.64} {y+s*.36} L{x+s*.36} {y+s*.64}" '
                f'stroke="{WARN}" stroke-width="1.6" stroke-linecap="round"/>')
    k = ALL_APPS.index(name)
    fill = ICON_FILL[k % len(ICON_FILL)]
    cx, cy = x + s / 2, y + s / 2
    g = (k * 3 + k // 4) % 4
    if g == 0:
        glyph = f'<circle cx="{cx}" cy="{cy}" r="{s*.2}" fill="none" stroke="#fff" stroke-width="{s*.09}"/>'
    elif g == 1:
        glyph = (f'<rect x="{x+s*.28}" y="{y+s*.3}" width="{s*.44}" height="{s*.09}" rx="1" fill="#fff"/>'
                 f'<rect x="{x+s*.28}" y="{y+s*.46}" width="{s*.44}" height="{s*.09}" rx="1" fill="#fff"/>'
                 f'<rect x="{x+s*.28}" y="{y+s*.62}" width="{s*.28}" height="{s*.09}" rx="1" fill="#fff"/>')
    elif g == 2:
        glyph = f'<path d="M{cx} {y+s*.27} L{x+s*.73} {y+s*.7} L{x+s*.27} {y+s*.7} Z" fill="#fff"/>'
    else:
        glyph = f'<rect x="{x+s*.3}" y="{y+s*.3}" width="{s*.4}" height="{s*.4}" rx="{s*.08}" fill="#fff"/>'
    return f'<rect x="{x}" y="{y}" width="{s}" height="{s}" rx="{r}" fill="{fill}"/>{glyph}'


def folder_glyph(x, y, s=18, color=SUB):
    return (f'<path d="M{x} {y+s*.2} h{s*.36} l{s*.12} {s*.14} h{s*.52} v{s*.56} h{-s} Z" '
            f'fill="none" stroke="{color}" stroke-width="1.4" stroke-linejoin="round"/>')


def button(x, y, w, label, primary=True, disabled=False, h=30):
    if disabled:
        return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="#E9E9E6"/>'
                + t(x + w / 2, y + h / 2 + 4.5, label, 13, "#A0A0A3", 500, "middle"))
    if primary:
        return (f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="7" fill="{ACT}"/>'
                + t(x + w / 2, y + h / 2 + 4.5, label, 13, "#fff", 500, "middle"))
    return (f'<rect x="{x+.5}" y="{y+.5}" width="{w-1}" height="{h-1}" rx="7" fill="{BG}" stroke="{LINE}"/>'
            + t(x + w / 2, y + h / 2 + 4.5, label, 13, INK, 400, "middle"))


def window(body):
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}" '
            f'font-family="{FONT}">'
            f'<rect width="{W}" height="{H}" rx="12" fill="{BG}"/>'
            f'<rect x=".5" y=".5" width="{W-1}" height="{H-1}" rx="12" fill="none" stroke="#C9C9C5"/>'
            f'<circle cx="22" cy="22" r="6" fill="#FF5F57"/><circle cx="42" cy="22" r="6" fill="#FEBC2E"/>'
            f'<circle cx="62" cy="22" r="6" fill="#28C840"/>'
            + t(W / 2, 27, "RE-launchpad", 13, SUB, 500, "middle")
            + f'<line x1="0" y1="44.5" x2="{W}" y2="44.5" stroke="{LINE}"/>'
            + body + '</svg>')


def footer(bad, y=H - 62):
    """下の帯：書き出し先と、書き出すボタン。"""
    s = f'<line x1="0" y1="{y+.5}" x2="{W}" y2="{y+.5}" stroke="{LINE}"/>'
    s += t(24, y + 27, "書き出し先", 12, SUB)
    s += folder_glyph(24, y + 35, 16, INK) + t(46, y + 49, DEST, 13, INK, 500)
    s += button(236, y + 16, 70, "変える", primary=False)
    if bad:
        s += t(W - 222, y + 36, "同じ名前のフォルダがあるので止めています", 12, STOP, 500, "end")
        s += button(W - 210, y + 16, 186, "フォルダを作る", disabled=True)
    else:
        s += t(W - 222, y + 36, "フォルダ 4 つ、エイリアス 13 個を作ります", 12, SUB, 400, "end")
        s += button(W - 210, y + 16, 186, "フォルダを作る")
    return s


def n_missing(apps, bad):
    return sum(1 for a in apps if bad and a in MISSING)


# ---------- 案A：棚の一覧（左にフォルダ、右に中身） ----------
def design_a(bad):
    s = f'<rect x="0" y="45" width="280" height="{H-45-62}" fill="{PANE}"/>'
    s += f'<line x1="280.5" y1="45" x2="280.5" y2="{H-62}" stroke="{LINE}"/>'
    s += t(24, 76, "昔の Launchpad のフォルダ", 12, SUB)
    sel = 2 if bad else 0
    y = 92
    for i, (name, apps) in enumerate(FOLDERS):
        if i == sel:
            s += f'<rect x="12" y="{y}" width="256" height="44" rx="8" fill="#E2E2DE"/>'
        conflict = bad and name == CONFLICT
        miss = n_missing(apps, bad)
        s += folder_glyph(26, y + 12, 20, STOP if conflict else INK)
        s += t(58, y + 28, name, 14, INK, 500)
        if conflict:
            s += t(256, y + 28, "同じ名前あり", 12, STOP, 500, "end")
        elif miss:
            s += t(256, y + 28, f"{len(apps)} 個（{miss} 個なし）", 12, WARN, 500, "end")
        else:
            s += t(256, y + 28, f"{len(apps)} 個", 12, SUB, 400, "end")
        y += 48
    s += f'<line x1="24" y1="{y+14.5}" x2="256" y2="{y+14.5}" stroke="{LINE}"/>'
    s += t(24, y + 42, "フォルダに入れていなかった", 12, SUB)
    s += t(24, y + 61, "アプリ 27 個は書き出しません", 12, SUB)

    name, apps = FOLDERS[sel]
    x0 = 312
    s += t(x0, 86, name, 22, INK, 700)
    s += t(W - 32, 86, f"アプリ {len(apps)} 個", 13, SUB, 400, "end")
    y = 108
    if bad:
        s += f'<rect x="{x0}" y="{y}" width="{W-32-x0}" height="64" rx="8" fill="{STOP_BG}"/>'
        s += t(x0 + 16, y + 26, "書き出し先に、もう「音あそび」というフォルダがあります。", 13, STOP, 500)
        s += t(x0 + 16, y + 47, "上書きはしません。書き出し先を変えると進めます。", 13, INK)
        y += 80
    for a in apps:
        m = bad and a in MISSING
        s += icon(x0, y + 8, 36, a, m)
        s += t(x0 + 52, y + 31, a, 14, INK if not m else SUB, 400)
        if m:
            s += t(W - 32, y + 31, "この Mac に見つかりません。エイリアスは作りません", 12, WARN, 500, "end")
        s += f'<line x1="{x0}" y1="{y+52.5}" x2="{W-32}" y2="{y+52.5}" stroke="{LINE}"/>'
        y += 53
    return window(s + footer(bad))


# ---------- 案B：対応の図（左が昔、右がこれから。線でつなぐ） ----------
def design_b(bad):
    lx, lw = 32, 250
    rx_, rw = 430, W - 430 - 32
    s = t(lx, 78, "昔の Launchpad", 13, SUB, 500)
    s += t(rx_, 78, "これから作るフォルダ", 13, SUB, 500)
    s += t(rx_ + rw, 78, DEST, 12, SUB, 400, "end")
    y = 96
    rowh = 104
    for name, apps in FOLDERS:
        conflict = bad and name == CONFLICT
        miss = n_missing(apps, bad)
        cy = y + 44
        # 左：昔のフォルダ
        s += f'<rect x="{lx+.5}" y="{y+.5}" width="{lw-1}" height="{88-1}" rx="10" fill="{PANE}"/>'
        s += t(lx + 18, y + 38, name, 16, INK, 700)
        s += t(lx + 18, y + 62, f"アプリ {len(apps)} 個", 12, SUB)
        # 線（主役）
        x1, x2 = lx + lw, rx_
        if conflict:
            mid = (x1 + x2) / 2
            s += f'<line x1="{x1}" y1="{cy}" x2="{mid-18}" y2="{cy}" stroke="{STOP}" stroke-width="2"/>'
            s += f'<line x1="{mid+18}" y1="{cy}" x2="{x2}" y2="{cy}" stroke="{STOP}" stroke-width="2" stroke-dasharray="3 5"/>'
            s += f'<circle cx="{mid}" cy="{cy}" r="11" fill="{BG}" stroke="{STOP}" stroke-width="2"/>'
            s += f'<rect x="{mid-5}" y="{cy-1.5}" width="10" height="3" fill="{STOP}"/>'
        else:
            s += f'<line x1="{x1}" y1="{cy}" x2="{x2-8}" y2="{cy}" stroke="{INK}" stroke-width="2"/>'
            s += f'<path d="M{x2-10} {cy-6} L{x2} {cy} L{x2-10} {cy+6} Z" fill="{INK}"/>'
        # 右：これから作るフォルダ
        stroke = STOP if conflict else LINE
        s += (f'<rect x="{rx_+.5}" y="{y+.5}" width="{rw-1}" height="{88-1}" rx="10" fill="{STOP_BG if conflict else BG}" '
              f'stroke="{stroke}"/>')
        if conflict:
            s += t(rx_ + 18, y + 36, "もう「音あそび」というフォルダがあります", 13, STOP, 500)
            s += t(rx_ + 18, y + 60, "上書きはしません。書き出し先を変えると進めます。", 12, INK)
        else:
            ix = rx_ + 18
            for a in apps:
                s += icon(ix, y + 16, 34, a, bad and a in MISSING)
                ix += 44
            if miss:
                s += t(rx_ + 18, y + 72, f"{miss} 個はこの Mac に見つからないので、エイリアスを作りません", 12, WARN, 500)
            else:
                s += t(rx_ + 18, y + 72, f"エイリアス {len(apps)} 個", 12, SUB)
        y += rowh
    s += t(lx, y + 18, "フォルダに入れていなかったアプリ 27 個は書き出しません", 12, SUB)
    return window(s + footer(bad))


# ---------- 案C：開いたフォルダを縦に並べた一枚（アイコンと名前が主役） ----------
def design_c(bad):
    x0 = 40
    s = t(x0, 84, "昔の分類が見つかりました", 22, INK, 700)
    s += t(W - 40, 84, "フォルダ 4 つ、アプリ 13 個", 13, SUB, 400, "end")
    y = 104
    rowh = 112
    cell = 104
    for name, apps in FOLDERS:
        conflict = bad and name == CONFLICT
        miss = n_missing(apps, bad)
        s += f'<line x1="{x0}" y1="{y+.5}" x2="{W-40}" y2="{y+.5}" stroke="{LINE}"/>'
        s += t(x0, y + 38, name, 16, STOP if conflict else INK, 700)
        if conflict:
            s += t(x0, y + 62, "同じ名前のフォルダあり", 12, STOP, 500)
            s += t(x0, y + 80, "上書きしません", 12, STOP)
        elif miss:
            s += t(x0, y + 62, f"{miss} 個は見つかりません", 12, WARN, 500)
            s += t(x0, y + 80, "エイリアスを作りません", 12, WARN)
        else:
            s += t(x0, y + 62, f"{len(apps)} 個", 12, SUB)
        ix = 236
        for a in apps:
            m = bad and a in MISSING
            s += icon(ix + (cell - 44) / 2, y + 18, 44, a, m)
            s += t(ix + cell / 2, y + 84, a, 12, WARN if m else INK, 500 if m else 400, "middle")
            ix += cell + 24
        y += rowh
    s += f'<line x1="{x0}" y1="{y+.5}" x2="{W-40}" y2="{y+.5}" stroke="{LINE}"/>'
    return window(s + footer(bad))


def sheet(fn, title, note):
    """正常と異常を縦に並べた1枚にする。"""
    pad, head = 40, 96
    tw, th = W + pad * 2, head + (H + 56) * 2 + 16
    out = (f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="{tw}" height="{th}" '
           f'viewBox="0 0 {tw} {th}" font-family="{FONT}"><rect width="{tw}" height="{th}" fill="#E9E8E4"/>')
    out += t(pad, 46, title, 24, INK, 700) + t(pad, 74, note, 14, SUB)
    y = head
    for bad, label in ((False, "正常なとき"), (True, "消えたアプリと、同じ名前のフォルダがあるとき")):
        out += t(pad, y + 22, label, 14, INK, 500)
        inner = fn(bad)
        inner = inner.replace('<svg ', f'<svg x="{pad}" y="{y+36}" ', 1)
        out += inner
        y += H + 56
    return out + '</svg>'


def main():
    OUT.mkdir(exist_ok=True)
    sheets = {
        "a": (design_a, "案A　棚の一覧", "左にフォルダ、右に中身。Finder と同じ見方。主役は選んだフォルダの中身。"),
        "b": (design_b, "案B　対応の図", "左が昔、右がこれから。主役は2つをつなぐ線。止まる所で線が切れる。"),
        "c": (design_c, "案C　開いたフォルダの一枚", "全部のフォルダを開いた形で縦に並べる。主役はアイコンと名前。"),
    }
    for key, (fn, title, note) in sheets.items():
        (OUT / f"{key}.svg").write_text(sheet(fn, title, note), encoding="utf-8")


if __name__ == "__main__":
    main()
