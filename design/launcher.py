#!/usr/bin/env python3
"""デザイン案（3回目：ひらく画面）の画面見本を HTML で作る。

使い方: python3 design/launcher.py → design/out/l1.html l2.html l3.html
画像にするには node design/shot.js 2 l1 l2 l3
アプリ名・フォルダ名はすべて架空。
"""
from html import escape
from pathlib import Path

OUT = Path(__file__).parent / "out"

FOLDERS = [
    ("しごと道具", ["ソラノート", "ハネペン", "カゾエ表", "ツヅリ帳", "マドグチ便"]),
    ("おえかき", ["コハク写真室", "イロミズ", "センビキ"]),
    ("音あそび", ["ツキミ録音", "ネイロ箱", "ハクシュ"]),
    ("そのほか", ["トケイ草", "ミズタマ計算機"]),
]
LOOSE = ["アサヤケ地図", "ユキミ電卓", "コトリ便", "ホシゾラ暦", "カワセミ写し", "モクレン帳", "ナギサ音",
         "シズク絵", "ヒダマリ窓", "クモマ箱", "ツムジ風", "カゲロウ鍵", "ミナモ鏡", "オボロ月"]
ALL = [a for _, apps in FOLDERS for a in apps] + LOOSE
MISSING = {"センビキ"}

HUES = [(205, 70), (18, 78), (150, 48), (268, 52), (42, 85), (184, 60), (338, 62),
        (224, 68), (96, 45), (0, 68), (30, 80), (164, 55), (250, 55)]
GLYPHS = [
    '<circle cx="12" cy="12" r="5" fill="none" stroke="#fff" stroke-width="2.4"/>',
    '<path d="M7 8h10M7 12h10M7 16h6" stroke="#fff" stroke-width="2.2" stroke-linecap="round"/>',
    '<path d="M12 6.5l6 10.5H6z" fill="#fff"/>',
    '<rect x="7" y="7" width="10" height="10" rx="2.5" fill="#fff"/>',
    '<path d="M6.5 15.5c3-9 8-9 11 0" fill="none" stroke="#fff" stroke-width="2.4" stroke-linecap="round"/>',
    '<path d="M8 6.5v11l9-5.5z" fill="#fff"/>',
    '<path d="M7 16V9m5 7V6.5m5 9.5v-5" stroke="#fff" stroke-width="2.6" stroke-linecap="round"/>',
]


def icon(name, size, missing=False):
    r = round(size * 0.235)
    if missing:
        return (f'<span class="ic miss" style="width:{size}px;height:{size}px;border-radius:{r}px">'
                f'<svg viewBox="0 0 24 24"><path d="M8.5 8.5l7 7m0-7l-7 7" stroke="currentColor" '
                f'stroke-width="1.8" stroke-linecap="round"/></svg></span>')
    k = ALL.index(name)
    h, s = HUES[k % len(HUES)]
    bg = f"linear-gradient(160deg,hsl({h} {s}% 62%),hsl({h} {s}% 42%))"
    return (f'<span class="ic" style="width:{size}px;height:{size}px;border-radius:{r}px;background:{bg}">'
            f'<svg viewBox="0 0 24 24">{GLYPHS[(k * 3 + k // 3) % len(GLYPHS)]}</svg></span>')


def cell(name, size, missing=False, cls=""):
    m = " gone" if missing else ""
    return f'<div class="cell{m} {cls}">{icon(name, size, missing)}<span class="nm">{escape(name)}</span></div>'


def tile(folder, apps, size):
    minis = "".join(icon(a, round(size * 0.24), a in MISSING and False) for a in apps[:9])
    return (f'<div class="cell"><span class="tile" style="width:{size}px;height:{size}px;'
            f'border-radius:{round(size*0.235)}px">{minis}</span><span class="nm">{escape(folder)}</span></div>')


CSS = """
*{box-sizing:border-box;margin:0;padding:0}
body{font-family:"Noto Sans CJK JP","Noto Sans JP",sans-serif;color:#1d1d1f;background:#dcdad5;
 -webkit-font-smoothing:antialiased;width:1100px;padding:36px 40px 44px}
h1{font-size:26px;font-weight:700}
.note{font-size:15px;color:#55555a;margin:6px 0 26px;line-height:1.7}
.cap{font-size:15px;font-weight:500;margin:0 0 12px}
.scr{position:relative;height:638px;border-radius:14px;overflow:hidden;margin-bottom:34px;color:#fff;
 background:
  radial-gradient(520px 380px at 18% 22%,rgba(255,170,110,.75),transparent 70%),
  radial-gradient(600px 460px at 84% 30%,rgba(90,150,255,.8),transparent 70%),
  radial-gradient(560px 420px at 60% 92%,rgba(60,200,170,.65),transparent 70%),
  radial-gradient(480px 380px at 10% 95%,rgba(170,110,220,.6),transparent 70%),#2a3350}
.scr::before{content:"";position:absolute;inset:0;background:rgba(18,20,30,.42);backdrop-filter:blur(40px) saturate(1.3)}
.in{position:absolute;inset:0}
.ic{display:inline-flex;align-items:center;justify-content:center;flex:none;
 box-shadow:0 6px 16px rgba(0,0,0,.28),inset 0 1px 0 rgba(255,255,255,.35)}
.ic svg{width:58%;height:58%}
.ic.miss{background:rgba(255,179,64,.10);border:1.6px dashed #FFB340;color:#FFB340;box-shadow:none}
.cell{display:flex;flex-direction:column;align-items:center;gap:8px;width:104px}
.nm{font-size:12.5px;line-height:1.3;text-align:center;text-shadow:0 1px 3px rgba(0,0,0,.45);white-space:nowrap}
.gone .nm{color:#FFB340}
.tile{display:grid;grid-template-columns:repeat(3,1fr);place-items:center;align-content:start;gap:5%;padding:10%;
 background:rgba(255,255,255,.20);border:1px solid rgba(255,255,255,.30);
 box-shadow:inset 0 1px 0 rgba(255,255,255,.35),0 6px 16px rgba(0,0,0,.18)}
.tile .ic{box-shadow:none}
.glass{background:rgba(255,255,255,.16);border:1px solid rgba(255,255,255,.30);
 box-shadow:inset 0 1px 0 rgba(255,255,255,.4),0 10px 30px rgba(0,0,0,.22);backdrop-filter:blur(24px) saturate(1.5)}
.bar{position:absolute;left:50%;transform:translateX(-50%);bottom:20px;height:44px;border-radius:22px;
 display:flex;align-items:center;gap:14px;padding:0 8px 0 18px;font-size:13px;white-space:nowrap}
.bar b{font-weight:500}
.btn{height:30px;padding:0 14px;border-radius:15px;display:flex;align-items:center;font-size:13px;
 background:rgba(255,255,255,.92);color:#1d1d1f;font-weight:500}
.quiet{position:absolute;right:22px;bottom:22px;font-size:12px;color:rgba(255,255,255,.7)}
.sec{font-size:15px;font-weight:700;text-shadow:0 1px 3px rgba(0,0,0,.4)}
.cnt{font-size:12px;font-weight:400;color:rgba(255,255,255,.7);margin-left:8px}
"""

NOTICE = ('<div class="bar glass"><span><b>新しいアプリが 2 個</b>、無くなったアプリが 1 個あります</span>'
          '<span class="btn">分類を更新</span></div>')
QUIET = '<span class="quiet">分類を更新…</span>'


def page(key, title, note, frames):
    body = "".join(f'<p class="cap">{escape(c)}</p><div class="scr"><div class="in">{h}</div></div>' for c, h in frames)
    (OUT / f"{key}.html").write_text(
        f'<!doctype html><html lang="ja"><meta charset="utf-8"><style>{CSS}</style>'
        f'<h1>{escape(title)}</h1><p class="note">{note}</p>{body}</html>', encoding="utf-8")


def grid(cells, cols, top, gapy=26):
    return (f'<div style="position:absolute;left:0;right:0;top:{top}px;display:grid;justify-content:center;'
            f'grid-template-columns:repeat({cols},104px);column-gap:26px;row-gap:{gapy}px">{"".join(cells)}</div>')


# 案1：Launchpad の形（フォルダは札、押すと開く）
def d1(state):
    cells = [tile(f, a, 68) for f, a in FOLDERS] + [cell(a, 68) for a in LOOSE]
    base = grid(cells, 7, 70, 30)
    if state == "normal":
        return base + QUIET
    f, apps = FOLDERS[1]
    inner = "".join(cell(a, 68, a in MISSING) for a in apps)
    return (f'<div style="opacity:.28;filter:blur(3px)">{base}</div>'
            f'<div style="position:absolute;left:50%;top:150px;transform:translateX(-50%);text-align:center">'
            f'<div style="font-size:22px;font-weight:700;margin-bottom:16px;text-shadow:0 1px 3px rgba(0,0,0,.4)">{f}</div>'
            f'<div class="glass" style="border-radius:28px;padding:30px 34px 26px;display:flex;gap:26px">{inner}</div>'
            f'<div style="font-size:12.5px;color:#FFB340;margin-top:14px">1 個は見つかりません</div></div>' + NOTICE)


# 案2：全部開いた一面（分類ごとの見出しとアイコン）
def d2(state):
    rows, y = [], 44
    groups = FOLDERS + [("未分類", LOOSE)]
    for f, apps in groups:
        gone = [a for a in apps if a in MISSING] if state != "normal" else []
        extra = f'<span class="cnt" style="color:#FFB340">{len(gone)} 個は見つかりません</span>' if gone else ""
        rows.append(f'<div style="position:absolute;left:92px;top:{y}px"><span class="sec">{f}</span>'
                    f'<span class="cnt">{len(apps)} 個</span>{extra}</div>')
        cs = "".join(cell(a, 52, state != "normal" and a in MISSING) for a in apps[:8])
        rows.append(f'<div style="position:absolute;left:80px;top:{y+32}px;display:flex;gap:14px">{cs}</div>')
        y += 136
    fade = ('<div style="position:absolute;left:0;right:0;bottom:0;height:90px;'
            'background:linear-gradient(transparent,rgba(24,28,44,.55))"></div>')
    return "".join(rows) + fade + (QUIET if state == "normal" else NOTICE)


# 案3：分類の列（横に並べ、名前で探す）
def d3(state):
    cols = []
    groups = FOLDERS + [("未分類", LOOSE[:9])]
    for f, apps in groups:
        items = ""
        for a in apps:
            miss = state != "normal" and a in MISSING
            col = "color:#FFB340;" if miss else ""
            tail = ('<span style="font-size:11px;color:#FFB340;margin-left:auto;white-space:nowrap">ありません</span>'
                    if miss else "")
            items += (f'<div style="display:flex;align-items:center;gap:10px;height:44px">{icon(a, 32, miss)}'
                      f'<span style="{col}font-size:13.5px;white-space:nowrap">{escape(a)}</span>{tail}</div>')
        n = 14 if f == "未分類" else len(apps)
        more = '<div style="font-size:12px;color:rgba(255,255,255,.65);padding-top:8px">ほか 5 個</div>' if f == "未分類" else ""
        cols.append(f'<div class="glass" style="width:186px;border-radius:20px;padding:16px 16px 12px;align-self:flex-start">'
                    f'<div style="margin-bottom:8px"><span class="sec">{f}</span><span class="cnt">{n} 個</span></div>{items}{more}</div>')
    return (f'<div style="position:absolute;left:0;right:0;top:46px;display:flex;justify-content:center;gap:14px">'
            f'{"".join(cols)}</div>' + (QUIET if state == "normal" else NOTICE))


def main():
    OUT.mkdir(exist_ok=True)
    page("l1", "案1　Launchpad の形",
         "フォルダは小さなアイコン入りの札。押すとその場で開く。「未分類」のアプリは札にせず、そのまま並べる。<br>"
         "主役：アイコン。ふだんは説明なし。変化があるときだけ、下に帯が出る。",
         [("ふだん（Dock のアイコンを押した直後）", d1("normal")),
          ("フォルダを開いたところ。無くなったアプリと、更新の知らせがあるとき", d1("alert"))])
    page("l2", "案2　全部開いた一面",
         "分類ごとに見出しを立て、中身を最初から全部見せる。縦に送って探す。どのアプリも1回押せば開く。<br>"
         "主役：アイコン。いまのアプリの確かめる画面と同じ並べ方。",
         [("ふだん", d2("normal")), ("無くなったアプリと、更新の知らせがあるとき", d2("alert"))])
    page("l3", "案3　分類の列",
         "分類を列にして横に並べ、中は小さなアイコンと名前の行。名前を読んで探す人向け。<br>"
         "主役：アプリの名前。一度に見える数が一番多い。",
         [("ふだん", d3("normal")), ("無くなったアプリと、更新の知らせがあるとき", d3("alert"))])


if __name__ == "__main__":
    main()
