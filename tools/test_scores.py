"""Play a League, share the result, then check a second client after a restart.

Run with python3 tools/test_scores.py, or add --rendered under xvfb-run. Uses
the pinned Godot and Node 22.13+ and never connects to the public scoreboard.
"""

import argparse
from contextlib import contextmanager
import json
from pathlib import Path
import subprocess
import tempfile
from urllib.request import Request, urlopen

import qa


@contextmanager
def server(database):
    command = ["node", "server/serve.mjs", "--api-only", "--port", "0", "--db", str(database)]
    with subprocess.Popen(command, cwd=qa.ROOT, stdout=subprocess.PIPE, text=True) as process:
        try:
            address = process.stdout.readline().strip()
            if not address.startswith("http://127.0.0.1:"):
                raise RuntimeError(f"Local score server failed to start: {address}")
            yield address + "/api/scores"
        finally:
            process.terminate()
            process.wait(timeout=10)


def populate(endpoint):
    # Include the longest League name and the largest seed on a visible row.
    fixtures = [
        ("ABC", "neon", 123, 199), ("MID", "spectral", 2147483646, 160),
        ("ASH", "house", 57063, 140), ("LIZ", "royal", 8921, 120),
        ("SUE", "salvage", 11, 100), ("MAX", "house", 10101, 80),
        ("LEO", "salvage", 91928, 60), ("KIM", "neon", 250, 40),
        ("SAL", "royal", 72861, 20), ("PAT", "spectral", 10, 1),
    ]
    for rank, (initials, league, seed, points) in enumerate(fixtures, start=1):
        entry = dict(version="RW1", league=league, kit="kit." + league, seed=seed, build="native",
                     initials=initials, score=points, pool="0000000000", matches=[[points, 200, 2]])
        request = Request(endpoint, json.dumps(entry).encode(), {"Content-Type": "application/json"})
        with urlopen(request, timeout=5) as reply:
            assert json.load(reply)["rank"] == rank


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rendered", action="store_true")
    args = parser.parse_args()
    output = qa.ROOT / "artifacts/top-scores" / ("rendered" if args.rendered else "headless")
    flags = [] if args.rendered else ["--headless"]
    with tempfile.TemporaryDirectory() as path:
        database = Path(path) / "scores.sqlite"
        with server(database) as endpoint:
            populate(endpoint)
            qa.run([qa.engine(), *flags, "--audio-driver", "Dummy", "--fixed-fps", "60", "--path", str(qa.ROOT),
                    "--script", "res://tests/top_scores_journey.gd", "--", "--content=house", "--text-case-guard", "--qa-render-on-demand",
                    f"--artifact-dir={output}", f"--save-dir={path}/saves", f"--score-url={endpoint}"],
                   "ROGUEWOOD_JTOP10_OK", output / "journey.log", timeout=180)
        with server(database) as endpoint, urlopen(endpoint, timeout=5) as reply:
            board = json.load(reply)["scores"]
            assert len(board) == 10 and all(row["seed"] > 0 for row in board)
            assert [(row["league"], row["seed"]) for row in board if row["initials"] == "ACE"] == [("house", 1)]
    print("PASS JTOP10 · saved run, shared seed, submission and server restart")


if __name__ == "__main__":
    main()
