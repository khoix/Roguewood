"""JTOP10 (W20-17): the boards and run codes, played against a private score server.

Starts server/serve.mjs on a throwaway file, fills it, plays tests/top_scores_journey.gd,
restarts the server and checks what it kept; then plays the stages with no server, with one
that does not answer, and with a trophy case to install. Run by `python3 tools/qa.py scores [--rendered]`; needs
Node 22.13+. It never reaches a public board.
"""

import argparse
from concurrent.futures import ThreadPoolExecutor
from contextlib import contextmanager
import json
from pathlib import Path
import subprocess
import tempfile
import time
from urllib.request import Request, urlopen

import qa

PERFECT = "1234567890908070605040302010000"
# Every League, the longest name and the largest seed among them. The leader's run has a
# title kit, its unlocks (Neon's title) and Royal open early.
RUNS = [("ABC", "neon", "afterglow", 123, 199, "3000000", "b", "abcdef1")] + [
    (initials, league, league, seed, points, "0", "3f", "native") for initials, league, seed, points in [
        ("MID", "spectral", 2147483646, 160), ("ASH", "house", 57063, 140), ("LIZ", "royal", 8921, 120),
        ("SUE", "salvage", 11, 100), ("MAX", "foundry", 10101, 80), ("LEO", "salvage", 91928, 60),
        ("KIM", "neon", 250, 40), ("SAL", "royal", 72861, 20), ("PAT", "spectral", 10, 1)]]

# Endless Tours by leg, then by points (in halves): more points never pass a further leg.
TOURS = [("ZOE", "afterglow", 21, 192, [10, 5, 6]), ("MID", "afterglow", 3, 27, [1, 2, 0]),
         ("RSK", "afterglow", 2, 10, [2, 0, 0]), ("LOW", "house", 1, 4, [1, 0, 0])]


@contextmanager
def server(database, port=0):
    command = ["node", "server/serve.mjs", "--api-only", "--testing", "--port", str(port), "--db", str(database)]
    with subprocess.Popen(command, cwd=qa.ROOT, stdout=subprocess.PIPE, text=True) as process:
        try:
            address = process.stdout.readline().strip()
            if not address.startswith("http://127.0.0.1:"):
                raise RuntimeError(f"The score server did not start: {address}")
            yield address + "/api/scores"
        finally:
            process.terminate()
            process.wait(timeout=10)


def send(url, body):
    request = Request(url, json.dumps(body).encode(), {"Content-Type": "application/json"})
    with urlopen(request, timeout=5) as reply:
        return json.load(reply)


def fill(endpoint):
    def post(url, entry):
        """A run's token (TOP10-TOKEN), then its score."""
        board = url[len(endpoint) + 1:] or "league"
        told = {"league": ("version", "league", "kit", "seed", "pool", "opens", "build"), "endless": ("seed", "kit"), "world": ()}[board]
        device = {"ua": "test_scores.py", "screen": [390, 844], "touch": 1, "driven": True}
        token = send(endpoint + "/run", {"board": board, "start": {key: entry[key] for key in told}, "device": device})["token"]
        return send(url, entry | {"token": token})["rank"]

    for rank, (initials, league, kit, seed, points, pool, opens, build) in enumerate(RUNS, start=1):
        assert post(endpoint, dict(version="RW2", league=league, kit="kit." + kit, seed=seed, build=build, initials=initials,
                                   score=points, pool=pool, opens=opens, matches=[[points, 200, 2]])) == rank
    for rank, extra in enumerate([2, 9, 40], start=1):
        assert post(endpoint + "/world", dict(initials="ZOE", trace="0" * extra + PERFECT)) == rank
    for rank, (initials, kit, leg, half, routes) in enumerate(TOURS, start=1):
        assert post(endpoint + "/endless", dict(initials=initials, seed=900 + rank, kit="kit." + kit, leg=leg, half_points=half, routes=routes)) == rank


def journey(stage, marker, output, saves, rendered, extra=()):
    flags = [] if rendered else ["--headless"]
    qa.run([qa.engine(), *flags, "--audio-driver", "Dummy", "--fixed-fps", "60", "--path", str(qa.ROOT),
            "--script", "res://tests/top_scores_journey.gd", "--", "--content=house", "--text-case-guard", "--qa-render-on-demand",
            f"--stage={stage}", f"--artifact-dir={output}", f"--save-dir={saves}", *extra], marker, output / f"stage{stage}.log", timeout=300)


def case_journey(path, output, rendered):
    """CASE-SCORE: the score of a run that won the trophy case, on a board of its own; the
    game is closed during an install (stage 4) and opened again on the same saves (stage 5)."""
    with server(Path(path) / "case.sqlite") as endpoint:
        fill(endpoint)
        for stage in (4, 5):
            journey(stage, f"ROGUEWOOD_JTOP10_STAGE{stage}_OK", output, f"{path}/saves4", rendered, [f"--score-url={endpoint}"])
        board = json.load(urlopen(endpoint, timeout=5))["scores"]
        assert len(board) == 10 and sum(row["initials"] == "OWN" for row in board) == 1, board


def token_journey(path, output, rendered):
    """TOP10-TOKEN: only the runs the server knows of are on its board."""
    with server(Path(path) / "tokens.sqlite") as endpoint:
        journey(6, "ROGUEWOOD_JTOP10_STAGE6_OK", output, f"{path}/saves6", rendered, [f"--score-url={endpoint}"])
        board = json.load(urlopen(endpoint, timeout=5))["scores"]
        assert [row["initials"] for row in board] == ["TOK"], board


def later_journey(path, output, rendered):
    """TOP10-LATER: the server stops and starts as the journey asks, by a file each way."""
    folder = Path(path) / "later"
    folder.mkdir()
    asked, now = folder / "asked", folder / "now"
    asked.write_text("up")
    port, played = 0, None
    with ThreadPoolExecutor(1) as pool:
        while played is None or not played.done():
            if asked.read_text() == "up":
                with server(folder / "scores.sqlite", port) as endpoint:
                    port = int(endpoint.split(":")[2].split("/")[0])
                    now.write_text("up")
                    played = played or pool.submit(journey, 7, "ROGUEWOOD_JTOP10_STAGE7_OK", output, f"{path}/saves7", rendered,
                                                   [f"--score-url={endpoint}", f"--server-dir={folder}"])
                    while asked.read_text() != "down" and not played.done():
                        time.sleep(0.05)
                    board = json.load(urlopen(endpoint, timeout=5))["scores"]
                now.write_text("down")
            time.sleep(0.05)
    played.result()
    assert sorted(row["initials"] for row in board) == ["BAK", "TWO"], board


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--rendered", action="store_true")
    args = parser.parse_args()
    output = qa.ROOT / "artifacts/top-scores" / ("rendered" if args.rendered else "headless")
    output.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as path:
        database = Path(path) / "scores.sqlite"
        with server(database) as endpoint:
            fill(endpoint)
            journey(1, "ROGUEWOOD_JTOP10_STAGE1_OK", output, f"{path}/saves", args.rendered, [f"--score-url={endpoint}"])
        with server(database) as endpoint:
            board = json.load(urlopen(endpoint, timeout=5))["scores"]
            assert len(board) == 10 and [(row["league"], row["seed"]) for row in board if row["initials"] == "ACE"] == [("house", 1)], board
            circuits = json.load(urlopen(endpoint + "/world", timeout=5))["scores"]
            assert [(row["initials"], row["throws"]) for row in circuits] == [("ACE", 31), ("ZOE", 33), ("ZOE", 40), ("ZOE", 71)], circuits
            tours = json.load(urlopen(endpoint + "/endless", timeout=5))["scores"]
            assert [(row["initials"], row["leg"], row["half_points"]) for row in tours] == [("ZOE", 21, 192), ("MID", 3, 27), ("RSK", 2, 10), ("ACE", 1, 6), ("LOW", 1, 4)], tours
        # The stages without that board are apart from each other, so they play together.
        with ThreadPoolExecutor() as pool:
            for played in [pool.submit(journey, 2, "ROGUEWOOD_JTOP10_STAGE2_OK", output, f"{path}/saves2", args.rendered),
                           pool.submit(journey, 3, "ROGUEWOOD_JTOP10_STAGE3_OK", output, f"{path}/saves3", args.rendered, ["--score-url=http://127.0.0.1:9/api/scores"]),
                           pool.submit(case_journey, path, output, args.rendered),
                           pool.submit(token_journey, path, output, args.rendered),
                           pool.submit(later_journey, path, output, args.rendered)]:
                played.result()
    print("PASS JTOP10 · boards, posts, shared seeds and codes without a server")


if __name__ == "__main__":
    main()
