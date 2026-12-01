#!/usr/bin/env python3
"""E24a: writes a balance version's target curve into every League spec it names.

Usage: python3 tools/apply_balance.py [content/balance/E24a.json] [--check]
--check reports any League whose targets differ and exits 1 (qa.py content runs the
same comparison in league_spec_test). Prices live in content/catalogue.json; the
balance file records them for the history only.
"""
import json, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    path = ROOT / (args[0] if args else "content/balance/E24a.json")
    balance = json.loads(path.read_text())
    curve = balance["targets"]
    bad = []
    for league in balance["leagues"]:
        spec_path = ROOT / "content/leagues" / (league.split(".", 1)[1] + ".json")
        raw = spec_path.read_text()
        spec = json.loads(raw)
        current = [[m["target"] for m in d["matches"]] for d in spec["divisions"]]
        if current == curve:
            continue
        if "--check" in sys.argv:
            bad.append(league)
            continue
        for d, row in zip(spec["divisions"], curve):
            for m, target in zip(d["matches"], row):
                m["target"] = int(target)
        spec_path.write_text(json.dumps(spec, indent=2, ensure_ascii=False) + "\n")
        print("targets set:", league)
    if bad:
        print("targets differ from %s: %s" % (path.name, ", ".join(bad)))
        sys.exit(1)
main()
