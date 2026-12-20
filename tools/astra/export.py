"""Build the isolated Astra preview from a clean checkout using the pinned Godot template."""
import json
import os
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "build/astra"
PREFIX = "Roguewood-Astra-assets-"


def patch(path, old, new):
    text = path.read_text()
    if old not in text:
        raise RuntimeError(f"Unexpected export in {path}: missing {old!r}")
    path.write_text(text.replace(old, new))


def build():
    os.chdir(ROOT)
    if OUT.exists():
        raise RuntimeError("Use a clean build/astra directory")
    godot = os.environ["GODOT_BIN"]
    # The embedded platform scripts and the HTML shell share settings keys.
    # Restore the sources even on failed local exports.
    sources = [ROOT / "src/platform" / file for file in ("graphics.gd", "build_info.gd")]
    original = {p: p.read_bytes() for p in sources}
    try:
        for source in sources:
            patch(source, "'rw.", "'astra.rw.")
        subprocess.run([godot, "--headless", "--editor", "--import"], check=True)
        OUT.mkdir(parents=True)
        subprocess.run([godot, "--headless", "--export-release", "Web", OUT / "index.html"], check=True)
    finally:
        for path, data in original.items():
            path.write_bytes(data)
    subprocess.run([sys.executable, "tools/web_post.py", OUT, "--label=Astra Preview"], check=True)
    # Both Pages projects share an origin. Keep the engine's mount path intact
    # and namespace the backing database, including during save restoration.
    patch(OUT / "index.js", "IDBFS.getDB(mount.mountpoint,", 'IDBFS.getDB("astra:"+mount.mountpoint,')
    page = OUT / "index.html"
    patch(page, "'rw.", "'astra.rw.")
    # Main clears every cache containing "-sw-cache-" during stale-build recovery.
    patch(page, "k.indexOf('-sw-cache-')>=0", f"k.startsWith('{PREFIX}')")
    worker = OUT / "index.service.worker.js"
    patch(worker, "'Roguewood-sw-cache-'", f"'{PREFIX}'")
    patch(worker, "'Roguewood-music'", "'Roguewood-Astra-music'")
    manifest = OUT / "index.manifest.json"
    data = json.loads(manifest.read_text())
    data.update(name="Roguewood Astra Preview", scope="./")
    manifest.write_text(json.dumps(data))
    (OUT / "source.txt").write_text(subprocess.check_output(["git", "rev-parse", "HEAD"], text=True))


if __name__ == "__main__":
    build()
