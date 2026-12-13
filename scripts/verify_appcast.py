#!/usr/bin/env python3
"""リリースの直前に、更新情報（appcast.xml）を確かめる。

  verify_appcast.py <dmg> <appcast.xml> <バージョン>

アプリに入れてある公開鍵（App/sparkle-public-key.txt）で dmg の署名を確かめる。
アプリが更新を受け取るときと同じ確かめ方なので、ここで合わなければ、配っても誰も更新できない。
"""
import base64
import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def fail(message):
    print(f"::error::{message}")
    sys.exit(1)


def main():
    dmg, appcast, version = sys.argv[1], sys.argv[2], sys.argv[3]
    xml = Path(appcast).read_text(encoding="utf-8")
    signature = re.search(r'sparkle:edSignature="([^"]+)"', xml)
    length = re.search(r'\blength="(\d+)"', xml)
    url = re.search(r'<enclosure[^>]*\burl="([^"]+)"', xml)
    if not (signature and length and url):
        fail("appcast に署名・長さ・場所のどれかが無い")
    repository = os.environ.get("GITHUB_REPOSITORY", "kajisho5/RE-launchpad")
    want = f"https://github.com/{repository}/releases/download/v{version}/{Path(dmg).name}"
    if url.group(1) != want:
        fail(f"appcast の場所が違う: {url.group(1)}（期待 {want}）")
    if int(length.group(1)) != os.path.getsize(dmg):
        fail("appcast の長さが dmg と合わない")
    if f"<sparkle:shortVersionString>{version}</sparkle:shortVersionString>" not in xml:
        fail("appcast のバージョンが違う")

    public = base64.b64decode((ROOT / "App" / "sparkle-public-key.txt").read_text().strip())
    if len(public) != 32:
        fail("公開鍵の長さが 32 バイトではない")
    with tempfile.TemporaryDirectory() as work:
        key = Path(work) / "pub.der"
        sig = Path(work) / "sig.bin"
        # ed25519 の公開鍵を、openssl が読める形（DER）にする
        key.write_bytes(bytes.fromhex("302a300506032b6570032100") + public)
        sig.write_bytes(base64.b64decode(signature.group(1)))
        result = subprocess.run(
            ["openssl", "pkeyutl", "-verify", "-pubin", "-keyform", "DER", "-inkey", str(key),
             "-rawin", "-in", dmg, "-sigfile", str(sig)],
            capture_output=True, text=True,
        )
    print(result.stdout.strip(), result.stderr.strip())
    if result.returncode != 0:
        fail("dmg の署名が、アプリに入れてある公開鍵で確かめられない")
    print("OK: dmg の署名を、アプリに入れてある公開鍵で確かめた")


if __name__ == "__main__":
    main()
