#!/usr/bin/env python3
"""画面の言葉の抜けを調べる。コードで使っているキーが、日本語・英語の両方にあるか。書式（%lld・%@）がそろっているか。"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def load(lang):
    text = (ROOT / "App" / f"{lang}.lproj" / "Localizable.strings").read_text(encoding="utf-8")
    return dict(re.findall(r'^"([^"]+)"\s*=\s*"((?:[^"\\]|\\.)*)";$', text, flags=re.M))


def main():
    used = set()
    for source in (ROOT / "Sources" / "RELaunchpad").glob("*.swift"):
        used |= set(re.findall(r'\bL\(\s*"([^"]+)"', source.read_text(encoding="utf-8")))
    # L(条件 ? "a" : "b") の形で使っているキー
    for source in (ROOT / "Sources" / "RELaunchpad").glob("*.swift"):
        for a, b in re.findall(r'L\([^"\n]*\? "([^"]+)" : "([^"]+)"\)', source.read_text(encoding="utf-8")):
            used |= {a, b}
    ja, en = load("ja"), load("en")
    problems = []
    for key in sorted(used):
        for lang, table in (("ja", ja), ("en", en)):
            if key not in table:
                problems.append(f"{lang}: 「{key}」が無い")
    for key in sorted(set(ja) | set(en)):
        if key not in used:
            problems.append(f"使っていないキー: {key}")
        if key in ja and key in en:
            spec = lambda s: re.findall(r"%(?:lld|@)", s)
            if spec(ja[key]) != spec(en[key]):
                problems.append(f"書式が違う: {key}")
    if problems:
        print("\n".join(problems))
        sys.exit(1)
    print(f"OK: {len(used)} 個のキーが日本語・英語の両方にある")


if __name__ == "__main__":
    main()
