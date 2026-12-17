#!/usr/bin/env python3
"""WEB-POST: every step a Web export needs after Godot's `--export-release Web`, in one place.

Owner, 2026-12-10: the production host builds the game with its own exporter (Godot's export,
then a swap into the served folder), so the steps listed in `qa.py web` and web-preview.yml never
ran there: the League tracks answered 404, the page had no build stamp, and the service worker was
Godot's own. Every build path now calls this one script on the fresh export folder, before it is
served:

1. WEB-SW1 (tools/web_sw.py): the service worker never fails a page load, and keeps the fetched
   League tracks in their own store.
2. WEB-VER (tools/web_version.py): the build's stamp in index.html and version.json.
3. MUSIC-LOAD (tools/web_music.py): the Web-only tracks copied beside the page as music/<file>.

Then it checks its own output and exits non-zero if anything is missing, so a host can leave the
previous build live. Anything the page or the game fetches from beside index.html that Godot's
export does not make must be produced here.

Usage: python3 tools/web_post.py <export dir> [--stamp=<build stamp>] [--label=<word>]
(`--label=Beta` on the GitHub preview, BETA-1: shown at the logo's bottom right; none in production.)
Needs python3 (standard library only) and this repository's checkout (the scripts read the
soundtrack and its tracks from it). git is optional: it names the build's commit (else
$GITHUB_SHA, else "local"). The export folder must be fresh: the stamp step refuses a page that is
already stamped.
"""
import hashlib
import json
import os
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
TOOLS = ROOT / "tools"


def steps(build: pathlib.Path, stamp: str, label: str = ""):
    yield "WEB-SW1", [sys.executable, str(TOOLS / "web_sw.py"), str(build / "index.service.worker.js")]
    yield "WEB-VER", [sys.executable, str(TOOLS / "web_version.py"), str(build)] + ([stamp] if stamp else []) + (["--label=" + label] if label else [])
    yield "MUSIC-LOAD", [sys.executable, str(TOOLS / "web_music.py"), str(build)]


def check(build: pathlib.Path) -> list:
    """What is missing from a finished export (empty when it is complete)."""
    problems = []
    page = build / "index.html"
    text = page.read_text(encoding="utf-8") if page.exists() else ""
    if not text:
        problems.append("index.html is missing")
    for placeholder in ("__RW_BUILD__", "__RW_LABEL__"):
        if placeholder in text:
            problems.append("index.html still holds the %s placeholder" % placeholder)
    version = build / "version.json"
    if not version.exists():
        problems.append("version.json is missing")
    else:
        stamp = json.loads(version.read_text(encoding="utf-8")).get("build", "")
        if not stamp or ("'%s'" % stamp) not in text:
            problems.append("version.json's build (%s) is not the page's" % stamp)
    worker = build / "index.service.worker.js"
    worker_text = worker.read_text(encoding="utf-8") if worker.exists() else ""
    for mark in ("WEB-SW1", "Roguewood-music"):
        if mark not in worker_text:
            problems.append("index.service.worker.js lacks %s" % mark)
    soundtrack = (ROOT / "src/presentation/soundtrack.gd").read_text(encoding="utf-8")
    paths = dict(re.findall(r'^\s*"([\w.]+)": "res://(assets/audio/music/[\w.]+)",', soundtrack, re.M))
    for key in re.findall(r'"([\w.]+)"', re.search(r"const WEB_ONLY := \[(.*?)\]", soundtrack).group(1)):
        source = ROOT / paths[key]
        copy = build / "music" / source.name
        if not copy.exists() or copy.stat().st_size != source.stat().st_size:
            problems.append("music/%s is missing or not the repository's" % source.name)
    # W19-13f (Astra's PACK-B pilot): the exporter makes the optional Neon pack and
    # embeds its SHA-256 in the base; refuse to publish a partial or mismatched pack.
    packs = list((build / "packs").glob("neon.*.pck"))
    if packs or os.environ.get("ROGUEWOOD_NEON_PACK") == "1":
        base = build / "index.pck"
        contents = base.read_bytes() if base.exists() else b""
        for pack in packs:
            digest = hashlib.sha256(pack.read_bytes()).hexdigest()
            if pack.name == f"neon.{digest}.pck" and digest.encode() in contents:
                break
        else:
            problems.append("Neon pack missing or out of sync with index.pck")
    return problems


def main() -> int:
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    stamp = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--stamp=")), "")
    label = next((a.split("=", 1)[1] for a in sys.argv[1:] if a.startswith("--label=")), "")
    if len(args) != 1:
        print(__doc__.strip().split("\n\n")[-2], file=sys.stderr)
        return 2
    build = pathlib.Path(args[0]).resolve()
    if not (build / "index.html").exists():
        print("web_post: %s holds no Web export (no index.html)" % build, file=sys.stderr)
        return 1
    if "__RW_BUILD__" not in (build / "index.html").read_text(encoding="utf-8"):
        print("web_post: %s was already processed (its page is stamped): export again, then run this once" % build, file=sys.stderr)
        return 1
    for name, command in steps(build, stamp, label):
        if subprocess.run(command).returncode != 0:
            print("web_post: %s failed; the export is not ready to serve" % name, file=sys.stderr)
            return 1
    problems = check(build)
    if problems:
        print("web_post: the export is not ready to serve:\n  " + "\n  ".join(problems), file=sys.stderr)
        return 1
    print("web_post: %s is ready to serve" % build)
    return 0


if __name__ == "__main__":
    sys.exit(main())
