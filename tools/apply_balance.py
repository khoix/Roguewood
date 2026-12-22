#!/usr/bin/env python3
"""E24a: writes a balance version's target curve, and (W20-13) High Stakes' targets
for each League and their pay, into every League spec it names.

Usage: python3 tools/apply_balance.py [content/balance/E24a.json] [--check]
--check reports any League that differs and exits 1 (qa.py content runs the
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
        for d, row in zip(spec["divisions"], curve):
            for m, target in zip(d["matches"], row):
                m["target"] = int(target)
                m.pop("high_stakes", None)
        for row in balance["high_stakes"]: # W20-13
            spec["divisions"][row["division"] - 1]["matches"][1]["high_stakes"] = {"target": row["targets"][league], "pay": row["pay"]}
        if spec == json.loads(raw):
            continue
        if "--check" in sys.argv:
            bad.append(league)
            continue
        spec_path.write_text(json.dumps(spec, indent=2, ensure_ascii=False) + "\n")
        print("balance set:", league)
    if bad:
        print("differs from %s: %s" % (path.name, ", ".join(bad)))
        sys.exit(1)
main()
