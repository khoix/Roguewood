#!/usr/bin/env python3
"""MUSIC-LOAD (W18-10): copy the soundtrack's Web-only tracks beside the exported page.

Owner, 2026-12-09: "Initial preload could just grab the clubhouse music, then maybe a thematic
preload screen for each league to get that music." The Web export leaves these tracks out of
index.pck (tools/web_textures.py WEB_EXCLUDE); the game fetches each from `music/<file>?v=<version>`
when a run needs it (src/platform/music_fetch.gd), and the service worker keeps it (tools/web_sw.py).

Each track's version in src/presentation/soundtrack.gd (VERSIONS, the file's SHA-256 cut to 12)
must match the file, or a player could keep an old copy: this script fails if one does not.

Usage: python3 tools/web_music.py [build/web]
Run by tools/web_post.py (every Web build path calls it after `--export-release Web`).
"""
import hashlib
import pathlib
import re
import shutil
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOUNDTRACK = ROOT / "src/presentation/soundtrack.gd"


def tracks():
    """(key, res path, version) for each Web-only track, read from soundtrack.gd."""
    text = SOUNDTRACK.read_text(encoding="utf-8")
    paths = dict(re.findall(r'^\s*"([\w.]+)": "(res://assets/audio/music/[\w.]+)",', text, re.M))
    web_only = re.findall(r'"([\w.]+)"', re.search(r"const WEB_ONLY := \[(.*?)\]", text).group(1))
    versions = dict(re.findall(r'"([\w.]+)": "([0-9a-f]{12})"', re.search(r"const VERSIONS := \{(.*?)\}", text, re.S).group(1)))
    return [(key, paths[key], versions.get(key, "")) for key in web_only]


def main() -> int:
    target = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "build/web"
    out = target / "music"
    out.mkdir(parents=True, exist_ok=True)
    wrong = []
    total = 0
    for key, res, version in tracks():
        source = ROOT / res.replace("res://", "")
        digest = hashlib.sha256(source.read_bytes()).hexdigest()[:12]
        if digest != version:
            wrong.append(f"{key}: soundtrack.gd says {version or 'nothing'}, the file is {digest}")
        shutil.copyfile(source, out / source.name)
        total += source.stat().st_size
    if wrong:
        print("web_music: update Soundtrack.VERSIONS:\n  " + "\n  ".join(wrong), file=sys.stderr)
        return 1
    print(f"web_music: {len(tracks())} tracks beside the page ({total / 1e6:.2f} MB) in {out}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
