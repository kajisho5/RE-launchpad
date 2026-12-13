#!/usr/bin/env python3
"""デザイン案（2回目：Liquid Glass／プロ向けの表）の画面見本を HTML で作る。

使い方: python3 design/glass.py → design/out/g1.html g2.html g3.html
画像にするには design/shot.js（Playwright）を使う。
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
ALL = [a for _, apps in FOLDERS for a in apps]
MISSING = {"センビキ", "ハクシュ"}
CONFLICT = "音あそび"

# アイコンの色（本番では実物のアイコンが入る）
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
    if missing:
        return (f'<span class="ic miss" style="width:{size}px;height:{size}px">'
                f'<svg viewBox="0 0 24 24"><path d="M8.5 8.5l7 7m0-7l-7 7" stroke="currentColor" '
                f'stroke-width="1.8" stroke-linecap="round"/></svg></span>')
    k = ALL.index(name)
    h, s = HUES[k % len(HUES)]
    bg = f"linear-gradient(160deg,hsl({h} {s}% 62%),hsl({h} {s}% 42%))"
    return (f'<span class="ic" style="width:{size}px;height:{size}px;background:{bg}">'
            f'<svg viewBox="0 0 24 24">{GLYPHS[(k * 3 + k // 3) % len(GLYPHS)]}</svg></span>')


FOLDER_SVG = ('<svg class="fo" viewBox="0 0 20 20"><path d="M2.5 6.2c0-1 .8-1.7 1.7-1.7h3.6l1.7 1.8h6.3c1 0 1.7.8 1.7 1.7v6.3'
              'c0 1-.8 1.7-1.7 1.7H4.2c-1 0-1.7-.8-1.7-1.7z" fill="none" stroke="currentColor" stroke-width="1.5" '
              'stroke-linejoin="round"/></svg>')

CSS = """
*{box-sizing:border-box;margin:0;padding:0}
body{font-family:"Noto Sans CJK JP","Noto Sans JP",sans-serif;color:#1d1d1f;background:#dcdad5;
 -webkit-font-smoothing:antialiased;width:1100px;padding:36px 40px 44px}
h1{font-size:26px;font-weight:700}
.note{font-size:15px;color:#55555a;margin:6px 0 26px}
.cap{font-size:15px;font-weight:500;margin:0 0 12px}
.desk{position:relative;height:740px;border-radius:14px;overflow:hidden;margin-bottom:34px;
 background:
  radial-gradient(900px 520px at 12% 8%,#f6c98f 0,transparent 60%),
  radial-gradient(760px 620px at 88% 18%,#7fb6d9 0,transparent 62%),
  radial-gradient(900px 560px at 70% 100%,#2f6f8f 0,transparent 60%),
  radial-gradient(700px 520px at 8% 100%,#d9825f 0,transparent 58%),#9fb9c4}
.win{position:absolute;left:40px;top:36px;width:940px;height:660px;border-radius:26px;overflow:hidden;
 box-shadow:0 30px 70px rgba(10,25,40,.35),0 0 0 .5px rgba(0,0,0,.28)}
.lights{display:flex;gap:8px}
.lights i{width:13px;height:13px;border-radius:50%;box-shadow:inset 0 0 0 .5px rgba(0,0,0,.18)}
.lights i:nth-child(1){background:#ff5f57}.lights i:nth-child(2){background:#febc2e}.lights i:nth-child(3){background:#28c840}
.glass{background:rgba(255,255,255,.42);-webkit-backdrop-filter:blur(28px) saturate(190%);backdrop-filter:blur(28px) saturate(190%);
 border:.5px solid rgba(255,255,255,.75);
 box-shadow:0 10px 30px rgba(10,25,40,.14),0 1px 2px rgba(10,25,40,.08),inset 0 1px 0 rgba(255,255,255,.9),inset 0 -1px 0 rgba(255,255,255,.25)}
.pill{display:inline-flex;align-items:center;justify-content:center;height:36px;padding:0 16px;border-radius:18px;font-size:13px;white-space:nowrap}
.pill.go{background:linear-gradient(180deg,#2f8cf5,#0a66d8);color:#fff;font-weight:500;padding:0 22px;
 box-shadow:0 6px 16px rgba(10,102,216,.35),inset 0 1px 0 rgba(255,255,255,.45),inset 0 0 0 .5px rgba(255,255,255,.3)}
.pill.off{background:rgba(120,120,128,.16);color:#9a9aa0;padding:0 22px}
.ic{display:inline-flex;align-items:center;justify-content:center;border-radius:23%;flex:none;
 box-shadow:0 2px 5px rgba(0,0,0,.18),inset 0 1px 0 rgba(255,255,255,.45),inset 0 0 0 .5px rgba(0,0,0,.12)}
.ic svg{width:62%;height:62%}
.ic.miss{background:rgba(200,110,0,.08);border:1.5px dashed #b86a00;color:#b86a00;box-shadow:none}
.fo{width:18px;height:18px;flex:none}
.sub{color:#6b6b70}.warn{color:#a35400}.stop{color:#b3261e}
.bar{position:absolute;left:14px;right:14px;bottom:14px;height:60px;border-radius:30px;display:flex;align-items:center;padding:0 12px 0 22px;gap:12px}
.bar .dest{display:flex;flex-direction:column;line-height:1.25}
.bar .dest small{font-size:11px;color:#6b6b70}
.bar .dest b{font-size:13px;font-weight:500;display:flex;align-items:center;gap:6px}
.bar .sum{margin-left:auto;font-size:12px;white-space:nowrap}
.bar .dest b,.bar .dest small{white-space:nowrap}
.tbtitle{font-size:15px;font-weight:700}

/* 1：開いたフォルダの一枚 */
.w1{background:rgba(250,250,249,.74);-webkit-backdrop-filter:blur(60px) saturate(160%);backdrop-filter:blur(60px) saturate(160%)}
.w1 .tb{position:absolute;left:0;right:0;top:0;height:58px;display:flex;align-items:center;padding:0 14px 0 22px;gap:18px;z-index:2}
.w1 .tb .sp{margin-left:auto}
.w1 .body{position:absolute;inset:0;padding:74px 44px 0}
.w1 .hd{display:flex;align-items:baseline;justify-content:space-between;margin-bottom:14px}
.w1 .hd h2{font-size:26px;font-weight:700;letter-spacing:-.01em}
.w1 .row{display:flex;border-top:.5px solid rgba(0,0,0,.12);height:114px;align-items:flex-start}
.w1 .lab{width:200px;padding-top:22px;flex:none}
.w1 .lab b{font-size:16px;font-weight:700;display:block}
.w1 .lab span{font-size:12px;display:block;margin-top:5px;line-height:1.5}
.w1 .apps{display:flex;gap:6px;padding-top:16px}
.w1 .app{width:124px;display:flex;flex-direction:column;align-items:center;gap:8px;font-size:12px}

/* 2：浮いたサイドバー */
.w2{background:rgba(236,238,240,.42);-webkit-backdrop-filter:blur(50px) saturate(170%);backdrop-filter:blur(50px) saturate(170%)}
.w2 .side{position:absolute;left:8px;top:8px;bottom:8px;width:252px;border-radius:19px;padding:18px 10px;z-index:2;background:rgba(255,255,255,.36)}
.w2 .side .lights{padding:0 8px 22px}
.w2 .side h3{font-size:11px;font-weight:500;color:#6b6b70;padding:0 10px 8px}
.w2 .it{display:flex;align-items:center;gap:10px;height:38px;padding:0 10px;border-radius:10px;font-size:14px}
.w2 .it.on{background:rgba(0,0,0,.09);font-weight:500}
.w2 .it em{margin-left:auto;font-style:normal;font-size:12px}
.w2 .foot{position:absolute;left:20px;right:16px;bottom:18px;font-size:12px;color:#6b6b70;line-height:1.6}
.w2 .main{background:#fbfbfa;position:absolute;left:0;right:0;top:0;bottom:0;padding:26px 36px 0 298px;-webkit-mask:linear-gradient(90deg,transparent 0,transparent 262px,#000 262px);mask:linear-gradient(90deg,transparent 0,transparent 262px,#000 262px)}
.w2 .main .hd{display:flex;align-items:baseline;justify-content:space-between;margin-bottom:22px}
.w2 .main h2{font-size:28px;font-weight:700}
.w2 .grid{display:grid;grid-template-columns:repeat(4,1fr);gap:26px 8px}
.w2 .app{display:flex;flex-direction:column;align-items:center;gap:10px;font-size:13px;text-align:center}
.w2 .app small{font-size:11px;line-height:1.4}
.w2 .alert{border-radius:14px;background:rgba(179,38,30,.08);padding:14px 18px;font-size:13px;line-height:1.7;margin-bottom:24px}
.w2 .alert b{font-weight:500}
.w2 .bar{left:282px}

/* 3：プロ向けの表 */
.w3{background:#fff}
.w3 .tb{height:54px;display:flex;align-items:center;padding:0 12px 0 22px;gap:18px;background:#f6f6f4;border-bottom:.5px solid rgba(0,0,0,.14)}
.w3 .tb .sp{margin-left:auto}
.w3 .seg{display:inline-flex;height:30px;border-radius:8px;background:rgba(0,0,0,.06);padding:2px;font-size:12px}
.w3 .seg span{display:flex;align-items:center;padding:0 12px;border-radius:6px;white-space:nowrap}
.w3 .seg span.on{background:#fff;box-shadow:0 1px 2px rgba(0,0,0,.18);font-weight:500}
.w3 table{width:100%;border-collapse:collapse;font-size:13px;table-layout:fixed}
.w3 th{text-align:left;font-weight:400;font-size:11px;color:#6b6b70;height:28px;border-bottom:.5px solid rgba(0,0,0,.14);padding:0 12px}
.w3 th:first-child,.w3 td:first-child{padding-left:22px}
.w3 td{height:30px;padding:0 12px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.w3 tr.f td{font-weight:500;background:#f6f6f4;border-top:.5px solid rgba(0,0,0,.1);border-bottom:.5px solid rgba(0,0,0,.1)}
.w3 td .c{display:flex;align-items:center;gap:8px}
.w3 tr.a td:first-child .c{padding-left:22px}
.w3 .tri{width:0;height:0;border-left:4px solid transparent;border-right:4px solid transparent;border-top:6px solid #6b6b70;flex:none}
.w3 .st{position:absolute;left:0;right:0;bottom:0;height:54px;display:flex;align-items:center;padding:0 12px 0 22px;gap:12px;
 background:#f6f6f4;border-top:.5px solid rgba(0,0,0,.14);font-size:12px}
.w3 .st .sum{margin-left:auto}
.w3 .btn{display:inline-flex;align-items:center;height:28px;padding:0 14px;border-radius:7px;font-size:13px;white-space:nowrap;
 background:#fff;box-shadow:0 0 0 .5px rgba(0,0,0,.2),0 1px 1.5px rgba(0,0,0,.12)}
.w3 .btn.go{background:linear-gradient(180deg,#2f8cf5,#0a66d8);color:#fff;font-weight:500;box-shadow:0 1px 2px rgba(10,102,216,.4)}
.w3 .btn.off{background:rgba(0,0,0,.05);color:#a0a0a5;box-shadow:none}
"""


def nmiss(apps, bad):
    return sum(1 for a in apps if bad and a in MISSING)


def bar(bad, cls="bar glass"):
    go = ('<span class="sum stop">同じ名前のフォルダがあるので止めています</span><span class="pill off">フォルダを作る</span>'
          if bad else
          '<span class="sum sub">フォルダ 4 つ、エイリアス 13 個を作ります</span><span class="pill go">フォルダを作る</span>')
    return (f'<div class="{cls}"><div class="dest"><small>書き出し先</small><b>{FOLDER_SVG}ホーム › アプリの分類</b></div>'
            f'<span class="pill glass">変える</span>{go}</div>')


def d1(bad):
    rows = ""
    for name, apps in FOLDERS:
        conflict = bad and name == CONFLICT
        m = nmiss(apps, bad)
        if conflict:
            lab = f'<b class="stop">{name}</b><span class="stop">同じ名前のフォルダあり<br>上書きしません</span>'
        elif m:
            lab = f'<b>{name}</b><span class="warn">{m} 個は見つかりません<br>エイリアスを作りません</span>'
        else:
            lab = f'<b>{name}</b><span class="sub">{len(apps)} 個</span>'
        cells = "".join(
            f'<div class="app{" warn" if bad and a in MISSING else ""}">{icon(a, 52, bad and a in MISSING)}{escape(a)}</div>'
            for a in apps)
        rows += f'<div class="row"><div class="lab">{lab}</div><div class="apps">{cells}</div></div>'
    return (f'<div class="win w1"><div class="tb"><div class="lights"><i></i><i></i><i></i></div>'
            f'<span class="tbtitle">RE-launchpad</span><span class="sp pill glass">別の記録を開く</span></div>'
            f'<div class="body"><div class="hd"><h2>昔の分類が見つかりました</h2>'
            f'<span class="sub" style="font-size:13px">フォルダ 4 つ、アプリ 13 個</span></div>{rows}</div>{bar(bad)}</div>')


def d2(bad):
    sel = 2 if bad else 0
    items = ""
    for i, (name, apps) in enumerate(FOLDERS):
        conflict = bad and name == CONFLICT
        m = nmiss(apps, bad)
        if conflict:
            em = '<em class="stop">同じ名前あり</em>'
        elif m:
            em = f'<em class="warn">{len(apps)}（{m} 個なし）</em>'
        else:
            em = f'<em class="sub">{len(apps)}</em>'
        items += (f'<div class="it{" on" if i == sel else ""}{" stop" if conflict else ""}">{FOLDER_SVG}'
                  f'<span style="color:#1d1d1f">{name}</span>{em}</div>')
    name, apps = FOLDERS[sel]
    alert = ('<div class="alert"><b class="stop">書き出し先に、もう「音あそび」というフォルダがあります。</b><br>'
             '上書きはしません。書き出し先を変えると進めます。</div>') if bad else ""
    cells = ""
    for a in apps:
        m = bad and a in MISSING
        extra = '<small class="warn">この Mac に見つかりません<br>エイリアスは作りません</small>' if m else ""
        cells += f'<div class="app">{icon(a, 68, m)}<span class="{"warn" if m else ""}">{escape(a)}</span>{extra}</div>'
    go = ('<span class="sum stop">同じ名前のフォルダがあります</span><span class="pill off">フォルダを作る</span>'
          if bad else '<span class="sum sub">フォルダ 4 つ、エイリアス 13 個</span><span class="pill go">フォルダを作る</span>')
    b = (f'<div class="bar glass"><div class="dest"><small>書き出し先</small><b>{FOLDER_SVG}ホーム › アプリの分類</b></div>'
         f'<span class="pill glass">変える</span>{go}</div>')
    return (f'<div class="win w2"><div class="side glass"><div class="lights"><i></i><i></i><i></i></div>'
            f'<h3>昔の Launchpad のフォルダ</h3>{items}'
            f'<div class="foot">フォルダに入れていなかった<br>アプリ 27 個は書き出しません</div></div>'
            f'<div class="main"><div class="hd"><h2>{name}</h2><span class="sub" style="font-size:13px">アプリ {len(apps)} 個</span></div>'
            f'{alert}<div class="grid">{cells}</div></div>{b}</div>')


def d3(bad):
    rows = ""
    for name, apps in FOLDERS:
        conflict = bad and name == CONFLICT
        m = nmiss(apps, bad)
        if conflict:
            st = '<span class="stop">同じ名前あり。上書きしません</span>'
        elif m:
            st = f'<span class="warn">{len(apps) - m} 個作る、{m} 個は見つからない</span>'
        else:
            st = f'<span class="sub">エイリアス {len(apps)} 個</span>'
        rows += (f'<tr class="f"><td><div class="c"><i class="tri"></i>{FOLDER_SVG}{name}</div></td>'
                 f'<td class="sub">ホーム › アプリの分類 › {name}</td><td>{st}</td></tr>')
        for a in apps:
            mm = bad and a in MISSING
            loc = '<span class="warn">この Mac に見つかりません</span>' if mm else f'アプリケーション › {escape(a)}'
            res = '<span class="warn">作りません</span>' if mm else ('<span class="sub">—</span>' if conflict else '<span class="sub">エイリアスを作る</span>')
            rows += (f'<tr class="a"><td><div class="c">{icon(a, 18, mm)}<span class="{"sub" if mm else ""}">{escape(a)}</span></div></td>'
                     f'<td class="sub">{loc}</td><td>{res}</td></tr>')
    go = ('<span class="sum stop">同じ名前のフォルダがあるので止めています</span><span class="btn off">フォルダを作る</span>'
          if bad else '<span class="sum sub">フォルダ 4 つ、エイリアス 13 個を作ります</span><span class="btn go">フォルダを作る</span>')
    return (f'<div class="win w3" style="border-radius:14px"><div class="tb"><div class="lights"><i></i><i></i><i></i></div>'
            f'<span class="tbtitle">RE-launchpad</span>'
            f'<span class="sp seg"><span class="on">すべて</span><span>問題のあるものだけ</span></span></div>'
            f'<table><colgroup><col style="width:34%"><col style="width:38%"><col></colgroup>'
            f'<tr><th>名前</th><th>場所</th><th>書き出し</th></tr>{rows}</table>'
            f'<div class="st"><span class="sub">書き出し先</span>{FOLDER_SVG}<b style="font-weight:500;font-size:13px">ホーム › アプリの分類</b>'
            f'<span class="btn">変える…</span>{go}</div></div>')


def page(fn, title, note):
    body = f"<h1>{title}</h1><p class='note'>{note}</p>"
    for bad, cap in ((False, "正常なとき"), (True, "消えたアプリと、同じ名前のフォルダがあるとき")):
        body += f'<p class="cap">{cap}</p><div class="desk">{fn(bad)}</div>'
    return f'<!doctype html><html lang="ja"><meta charset="utf-8"><style>{CSS}</style><body>{body}</body></html>'


def main():
    OUT.mkdir(exist_ok=True)
    pages = {
        "g1": (d1, "案1　Liquid Glass・一枚", "全部のフォルダを開いた形で並べる。操作はガラスの帯に浮かせる。"),
        "g2": (d2, "案2　Liquid Glass・サイドバー", "macOS 26 の標準の形。左のガラスの板でフォルダを選び、右に大きなアイコン。"),
        "g3": (d3, "案3　プロ向けの表", "ガラスなし。Finder のリスト表示のように、名前・場所・書き出し結果を1行ずつ。"),
    }
    for k, (fn, title, note) in pages.items():
        (OUT / f"{k}.html").write_text(page(fn, title, note), encoding="utf-8")


if __name__ == "__main__":
    main()
