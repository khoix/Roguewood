#!/usr/bin/env python3
"""WEB-VER: stamp a Web export with its build, so a stale page reloads into the current one.

Owner's play note, 2026-12-09: the game restarted mid-run and came back as a build from before
2026-12-05 (no League carousel, no Royal League), served from the phone's own stored copy.

This writes the build's stamp (the commit and the export time) in two places, after export:
- `index.html`: the preset's head include holds the placeholder `__RW_BUILD__` in its `rw-version`
  script, which becomes the stamp; the page then knows which build it is (`window.rwBuild`).
- `version.json`: `{"build": stamp}`. The page fetches it from the network at each launch; when it
  differs from the page's own stamp, the page is older than the deploy: it clears the stored copies
  and reloads once (export_presets.cfg, `rw-version`).

Usage: python3 tools/web_version.py [build/web] [stamp]
Run by tools/web_post.py (every Web build path calls it after `--export-release Web`).
"""
import datetime
import json
import os
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
PLACEHOLDER = "__RW_BUILD__"


def default_stamp() -> str:
    sha = os.environ.get("GITHUB_SHA", "")[:7]
    if not sha:
        try:
            sha = subprocess.run(["git", "rev-parse", "--short=7", "HEAD"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip()
        except (OSError, subprocess.CalledProcessError):
            sha = "local"
    return "%s-%s" % (sha, datetime.datetime.now(datetime.timezone.utc).strftime("%Y%m%d%H%M%S"))


def stamp(build: pathlib.Path, value: str) -> None:
    page = build / "index.html"
    text = page.read_text(encoding="utf-8")
    if text.count(PLACEHOLDER) != 1:
        raise RuntimeError("index.html holds %d %s placeholders, not 1: check the Web preset's rw-version script" % (text.count(PLACEHOLDER), PLACEHOLDER))
    page.write_text(text.replace(PLACEHOLDER, value), encoding="utf-8")
    (build / "version.json").write_text(json.dumps({"build": value}) + "\n", encoding="utf-8")
    print("WEB-VER: stamped", page, value)


def main() -> int:
    build = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "build/web"
    stamp(build, sys.argv[2] if len(sys.argv) > 2 else default_stamp())
    return 0


if __name__ == "__main__":
    sys.exit(main())
