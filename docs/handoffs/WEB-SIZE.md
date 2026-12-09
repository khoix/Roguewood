# Agent task handoff — WEB-SIZE, the Web pack measured (W18-9)

## Assignment
- **Objective:** `qa.py web` reports `index.pck`'s size on its PASS line, so every CI run records it, and Royal's cost (with art pack 2) is recorded against the 60 MB budget (PACK-A). W18-4 could only show the pack was under the budget.
- **Owner:** Claude. **State:** DONE (W18-9).
- **Paths:** `tools/qa.py` (`web_journey`, `PASS_NOTE`, `_run_many`).

## What changed
- `qa.py web` ends with, for example, `PASS web in 114 s · index.pck 57.65 MB of 60 MB (57,648,988 bytes)`.
- `qa.py batch` (which CI runs) copies a child's PASS note onto its own line, so CI's log shows the size beside `python3 tools/qa.py web`.

## Measured
The Web export (`--export-release Web`, Godot 4.5.2's single-threaded template, checksum checked against `tools/godot-downloads.sha512`), at each step of Royal, with the pack's file index read back to its source files:

| Commit (main) | index.pck | Change | What changed |
|---|---|---|---|
| `4d5410c` (#108, before Royal went live) | 56.62 MB | | |
| `e4c38b6` (#109, W18-4, Royal live) | 59.89 MB | +3.24 | Royal's room (0.70), items pack 1 (0.37), four rivals (1.12), trophy and plaques, sign |
| `43c586b` (#110, W18-5 pack 2 with CI #776's fix) | 53.83 MB | −6.08 | the House and Neon themes' WAV loops left the Web export (−6.78; the game plays the Soundtrack's OGG); pack 2 (+0.46) and its three ribbons (+0.20) |
| `18b84b8` (#112, KIT-2's art, Royal's music) | 57.46 MB | +3.63 | Royal's track (+3.23), the kits' art (+0.66, less Salvage's old kit card) |
| `96009b6` (now) | **57.65 MB** | +0.18 | AV-R4's effects and sounds, the play-note fixes |

- **Royal in all:** about 7.4 MB (art 4.2 MB with the kits' share, music 3.2 MB).
- **Headroom:** 2.35 MB under the 60 MB budget.
- **Where the pack goes now:**
  - music, 20.1 MB of 57.7: seven OGG tracks at 160 kbps, 2–2.6 minutes each, 2.2–3.2 MB a track;
  - painted art: rivals, rooms, item sheets and Clubhouse art, as lossy WebP (PACK-A);
  - code and content: about 2 MB.

## Checks
| Check | Outcome |
|---|---|
| `qa.py web` (JW01, locally, with the templates installed here for the first time) | PASS in 114 s, with WEB-VER's new checks (a stale page reloads once into the new build, and keeps its data); `index.pck 57.65 MB of 60 MB` |
| The batch runner's PASS note | A child's `PASS … · note` line is carried onto the batch line. CI #804 (`079f30b`): `PASS 82 s python3 tools/qa.py web · index.pck 57.65 MB of 60 MB (57,648,988 bytes)`. |

## For the owner
- **A fifth League will not fit as Royal did.** A League has cost about 7 MB (its art and its track), and 2.35 MB is left. Options, for a later decision (not started):
  - raise the budget;
  - encode the music at 96–112 kbps (about 6–8 MB back, to be heard on a phone first);
  - fetch each League's art and track when it is first played (PACK-B, proposed in docs/ideas/PACK-1.md, awaiting a decision).
