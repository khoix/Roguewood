# Agent task handoff — KIT-1 (kits carry across Leagues)

## Assignment
- **Objective:** Wave 18, W18-7 (Claude). A kit, once earned, can be chosen in any live League. This covers:
  - the picker;
  - the Career rule for when a kit carries;
  - a balance check of every kit and League pairing;
  - a journey across a real restart.
- **Owner decisions (2026-12-08):**
  - **Locked kits from other Leagues:** "Hidden". A League's picker lists its own kits, with a locked title kit naming how to earn it, as before. Another League's kits appear only once they carry.
  - **Starter kits** (House, Neon, Salvage, Royal): carry "after 10 runs of D4 or more in its league, or a title in its league".
  - **Title kits** (Tournament, Afterglow, Scrapyard, Court): carry once their title gate is held, as they open at home.
- **Owner:** Claude. **Reviewer:** the repository owner, by PR.
- **State:** DONE (2026-12-08).
- **Branch:** `claude/roguewood-build`.

## What changed
- **`src/career/kit_carry.gd` (new):**
  - `carries(kit, league_id, career, graph)`: whether a kit carries.
  - `title_won(league_id, career, graph)`: a championship win, or one of the League's title gates held. Journeys and fixtures often grant only the gate.
  - `open_at_home(kit, career)`.
  - `picker(set_id, own_kits, career, graph)`: the League's own kits first, then the other live Leagues' kits that carry, in board order, with each kit's home League. A set outside `ContentSet.LEAGUES` (the slice, the lab, the tutorial, fixtures) lists only its own kits.
- **`src/persistence/career_profile.gd`:**
  - `records[league].deep_runs` counts normal attempts that played a frame in Division 4 or later (`DEEP_DIVISION`). Each attempt counts once, through a `deep` flag on the attempt's tally; practice runs never count.
  - Older records start from zero. They hold only `best_division`, so the deep runs before KIT-1 cannot be recovered.
- **`src/rules/content_set.gd`:**
  - `LEAGUES` lists the live Leagues.
  - `league_kits(set_id)` reads a League's kits without loading the set.
  - `find_kit(kit_id, set_id)` finds a kit by id in the set's League or any live League.
- **`src/bootstrap/bootstrap.gd`:**
  - `_refresh_kits` lists `KitCarry.picker`'s rows. A carried kit reads "Afterglow Kit · Neon League". The choice follows the kit's id when the League changes.
  - `_chosen_kit` takes the picker's row only when the rows were listed for the current set. Without that, the tutorial and How to Play's practice lane picked up the House picker's choice (J11 caught it).
- **Saved attempts:**
  - The snapshot records `kit_id` (additive; `attempt_snapshot.gd`, `throw_lab._checkpoint`).
  - A resumed attempt restores its kit by id, from any League.
  - Before KIT-1 a resumed run fell back to its League's first kit, so the kit's rail piece could be wrong after a restart. That was already true of the Tournament and Court Kits; KIT-1 makes it more common.
- **`tools/slice_strategies.gd`:** `--kit=<id>` plays every attempt with that kit, and the summary names it.
- **`tools/qa.py kits`:**
  - Plays every live League's kit (8) in every live League (4) with the three E24a profiles, 60 runs each.
  - It checks the same budgets as `balance` and writes `artifacts/kit1/pairings.txt`.
  - It reports and flags; it does not fail, and it is not in CI.

## Balance: kit and League pairings
`python3 tools/qa.py kits`: 96 simulations, 60 fixed-seed runs each, 2741 s on four cores; `artifacts/kit1/pairings.txt`. Each run starts with a fresh Career, as `balance` does. **176 of 192 checks pass; 16 are flagged.** The simulation varies by about ±6 points between runs (KIT-2).

Accurate players' title rate in % (budget 6–45):

| Kit | House | Neon | Salvage | Royal |
|---|---|---|---|---|
| House | 22 | 32 | 25 | **2** |
| Tournament | 25 | 40 | 37 | 8 |
| Neon | 15 | 18 | 18 | **3** |
| Afterglow | 22 | 40 | 15 | 10 |
| Salvage | 27 | 45 | 30 | 20 |
| Scrapyard | 28 | **52** | 45 | 18 |
| Royal | 20 | 32 | 40 | 22 |
| Court | 38 | **48** | **47** | 28 |

Accurate players clearing Division 2 without buying, in % (budget at most 15):

| Kit | House | Neon | Salvage | Royal |
|---|---|---|---|---|
| House | 10 | 7 | 0 | 7 |
| Tournament | 10 | 7 | 0 | 7 |
| Neon | 0 | 0 | 0 | 0 |
| Afterglow | 13 | 10 | 2 | 12 |
| Salvage | **22** | 15 | 7 | **20** |
| Scrapyard | **23** | **17** | 10 | **22** |
| Royal | 10 | 7 | 0 | 7 |
| Court | **38** | **38** | **18** | **43** |

Novice players clearing Division 1 range from 45% (the Neon Kit, at the floor in three Leagues) to 86%.

- **The Court Kit is the outlier everywhere, at home included.** It clears Division 2 without buying 18–43% of the time, and wins 47–48% of titles in Neon and Salvage. In Neon, average players take 38% of titles (budget 20). KIT-2 measured title kits only against the Tournament Kit, so its 43% at home is newly measured, not new.
- **The Scrapyard Kit is next.** It wins 52% of titles in Neon, and clears Division 2 without buying 17–23% of the time outside Salvage. Average players take 23% of titles in Salvage.
- **The Salvage Kit is the strongest starter outside its League.** It clears Division 2 without buying 20–22% of the time in House and Royal; at home it does so 7% of the time.
- **Weak pairings are the player's choice.** The House and Neon Kits win 2–3% of Royal titles. Nothing forces them, and each League's own kit stays in budget (House 22, Neon 18, Salvage 30, Royal 22).
- **Owner (2026-12-09): "Let's accept the Court kit as a reward for now."** Title kits are rewards and are not held to the starter budgets; no loadout changed. Recorded for later: "we might make Royal one of the last leagues you unlock so its kit doesn't throw off the balance of all leagues after it."

## Royal's access (W18-7a, 2026-12-09)
- **Owner:** "instead of requiring House title to unlock a 4th league (currently), it should be any 2 of the first 3 titles."
- **The registry:** a League may name `access_count`, the number of its access gates it needs (all of them when it names none; a whole number from 1 to its gates, or the graph refuses it). Royal's access is `gate.house_champion`, `gate.neon_champion` and `gate.salvage_champion`, with `access_count` 2, in content/career/unlocks.json, the fixture registries and the spec (content/leagues/royal.json).
- **`src/career/unlock_graph.gd`:** `access_needed`, `access_met`, `league_open` (used by reachability and the lock text) and `opened_by` (the Leagues a run's gates opened). The cycle check still follows every access gate, even where only some are needed.
- **What the player sees:**
  - the League Board: "Locked: Needs 2 of: House League champion, Neon League champion, Salvage League champion", then "Locked: Needs 1 more of: …" naming the titles not yet won;
  - the Clubhouse records: "Locked: 2 of these: Win the House League; Win the Neon League; Win the Salvage League";
  - a title's sheet: "a step toward the Royal League";
  - the award page names the Royal League for the run whose title is the second; the House title's `opens` is gone (Spectral and Foundry, not yet in the game, keep theirs);
  - the Custodian's first-clear line: the title "opens the Tournament Kit and counts toward the Royal League".
- **Balance:** unchanged. A Career now needs two titles before Royal, so the Court Kit arrives later than before.

## Validation evidence
| Command | Outcome |
|---|---|
| `qa.py unit` | PASS. kit_carry_test covers four things. **Deep runs:** Division 3 does not count; a run counts once however many frames it plays in Division 4 or later; practice runs never count; the next attempt counts again; an older record without `deep_runs` starts from zero. **`carries`:** nine deep runs are not enough and ten are; deep runs count in the kit's own League only and never carry a title kit; a title (a championship win, or the title gate with the graph) carries both of the League's kits. **The picker against the production graph:** a fresh Career lists only the House kits; with the Neon title and ten deep Royal runs, House lists its own two kits, then Neon, Afterglow and Royal, while Salvage's kits and the Court Kit stay hidden; Neon lists its own kits once; the slice lists only its own kits. **`find_kit`.** |
| JKIT1 (new, two stages, headless) | PASS. **Stage 1:** a fresh House picker shows only the House kits. With the Neon title gate and nine deep Salvage runs (logged fixtures), it adds "Neon Kit · Neon League" and "Afterglow Kit · Neon League" and hides the rest. The Afterglow Kit is chosen with the keys. The House run starts with a Tempo Pin at 1, two Laser and two Oilskin Balls and $10, in House's frames. A frame is played, and the save holds `kit_id` `kit.afterglow`. **Stage 2 (restart):** Continue resumes with the Afterglow Kit and a second frame is played. A tenth deep Salvage run then adds "Salvage Kit · Salvage League", but not the Scrapyard Kit. |
| **Mutations** | Ten runs lowered to nine: kit_carry_test fails three checks and JKIT1 fails stage 1. Without the resume fix: JKIT1 stage 2 fails ("not the House League's first kit (kit.house)"). |
| J22L04 | PASS, updated: the House title that opens Royal now carries the House and Tournament Kits, after Royal's own two. |
| J22L01, J22L02, J22L03, J10, J11, J07, JDATA, J06 | PASS. J11 passes after the `_chosen_kit` fix. |

## Limitations
- **The deep runs and titles are seeded in JKIT1.** A carried kit after a real Neon title is not played end to end; J22L02 wins that title, and the gate is all KIT-1 reads.
- **Deep runs before KIT-1 are not counted.** A Career that already reached Division 4 often starts from zero.
- **No message says a kit now carries.** A newly carried kit simply appears in other Leagues' pickers. The title's award screen names only the title kit opening at home.
- **Not tried on a phone.**
