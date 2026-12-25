# Building a League: the full checklist

The detail behind docs/ROADMAP.md, "Building a League, step by step" (its numbers match; section 0 comes before step 1). Owner, 2026-12-12: the coordinator follows it for every League from Spectral on and checks pushed items against it. Taken from how Royal was built (Waves 16–18, E17-L04 → E22-L04 → KIT-2 → AV-R4 → MUSIC-LOAD) and how Salvage and Neon were built before it.
- **[Owner]** marks a decision the owner makes. Claude proposes it and asks before writing anything that depends on it.
- **"Missed before"** marks a piece an earlier League forgot until late.

## 0. Before the spec [Owner]
- [ ] **The League's look**, in one line (Royal: plum and gilt court; Spectral: a haunted winter manor at midnight).
- [ ] **Who makes the art:** Nano (Claude prompts and integrates) or Codex (from a brief).
- [ ] **The lanes:** two lane conditions plus House Oil, each by a mechanism no League has, chosen for the League's identity: some Leagues fight straight throws, some fight hooks (owner, 2026-12-17: "The identity of future leagues should remain flexible—some fighting straight, some fighting hooks."). Say which each one fights.
- [ ] **The three mastery goals**, and whether each is one run or Career.
- [ ] **The kit count:** two per League from Spectral on.
- [ ] **The champion:** which rival, and its compatible two-rule set (Foundry's was asked before its wave, W19-13g).
- [ ] **The music track** in `assets/audio/music/source/`. Missed before: Royal played the House track until W18-8. Spectral wired it in its spec step (E17-L05); it can land there or at go-live (step 8, "Music").
- [ ] **What opens it** (`access` and `access_count` in `content/leagues/<id>.json`; the earlier title's `opens` must agree), and **what its title opens**. Owner, 2026-12-22 (LEAGUE-ACCESS; it replaced the 2026-12-12 rule of two, three and four): "One title (or two D8s) unlocks Royal. Two titles unlock Spectral. 3 for Foundry. 4 for Nature when it lands." So Royal any one of the first three titles or Division 8 reached in two of those Leagues (`access_reach`), Spectral any two of the first four, Foundry any three of the first five, Nature any four of the first six.
- [ ] **New ideas, not reused patterns** (owner, 2026-12-12, W19-9a). Shop upgrades and Charms should be new and fit the theme, not a reskin of an earlier League's (Royal Warrant's forced offer, Salvage's copy).
- [ ] **Catalogue totals:** the release counts are minimums, not limits (owner, 2026-12-12): 101 Charms and 25 tacticals since W19-9a. Say what the League's items do to the remaining Leagues' share, and update `Authored.TARGETS` (`src/content/authored_batches.gd`) and docs/ROADMAP.md's table when a count moves.

## 1. The spec (E17-L0n; High)
- [ ] `content/leagues/<id>.json`:
  - eight Divisions plus the Championship;
  - targets;
  - the three rivals, recurring;
  - a champion with a compatible two-rule set;
  - lanes per Division;
  - specialists;
  - kits;
  - rewards;
  - `access`.
- [ ] **Rivals** in `content/leagues/rivals.json`, with their **line library** in `content/rival_lines.json` (entrance, confident, impressed, threatened, defeated and victorious, five or more lines each; the champion has its own entry).
- [ ] **The item plan:**
  - about 27–30 items across pins, balls, Charms, tacticals and shop upgrades;
  - initial, boss, champion, title and mastery unlocks against the availability targets;
  - which primitives each item needs.
- [ ] **Definitions batch** (E17-Dnn): lanes, kits and any definitions the spec needs.
- [ ] **Registered as pending:** `ContentSet.PENDING` (`src/rules/content_set.gd`), the "coming soon" entry (`PENDING_LEAGUES`, `src/bootstrap/bootstrap.gd`) and its carousel colours (`src/clubhouse/league_carousel.gd`).
- [ ] **Three committed builds** the item plan supports, named for the balance check (owner, 2026-12-15; Wave 19's G15 and G20: builds that could not win).
- [ ] **Mastery counts set against the League's schedule**, and each per-run goal proven reachable (`mechanics_c39_test._reachable`; Wave 19's G16).
- [ ] **Handoff** with the spec, the open owner questions and the pieces E18 must build.

## 2. Rules and lanes (E18-Cnn; High)
- [ ] **Three boss rules** in the frame calculation (frame_rules / frame_builder / rival_rules). Each has its own score-log line and status line, and rule badge text.
- [ ] **Two lane conditions** in physics (`lane_spec.gd`), with the physics digest unchanged.
  - Each is code-drawn as a lane finish (`assets/leagues/<id>/lane_visual.lane_condition.*.tres` and `assets/leagues/<id>/lane.gdshader`, listed in `CODE_FINISHES` in `src/presentation/league_theme.gd` until the theme lands) and shown in the **Lane view** (`src/presentation/lane_view.gd`, `lane_view_test`).
  - Tune by measurement, not by the spec's number (Spectral's Mirror Line moved from 30 ft to 42 ft). Measure with the straight and the curved House ball, and model each in `tools/slice_strategies.gd`, so the balance check shows what it costs straight and curved builds and confirms the one it is meant to fight.
  - Each finish reads from the bowler's view, checked in its captures, not only in the Lane view (Wave 19's G13: the Mirror Line's mark was two faint specks).
- [ ] **Fixture League** (`--content=<id>_cNN`: `content/fixtures/<id>_cNN_league.json` and `_unlocks.json`, registered in `ContentSet`), `mechanics_cNN_test`, mutation checks, and a journey (J03Cnn). Its theme mapping (`FIXTURE_THEMES`) waits for the League's manifest (step 8).

## 3. Art prompts, pack 1 (Medium; early, so the owner can generate while the code goes on)
- [ ] **Four rivals** as six-pose portrait sheets; the champion is an edit of a rival.
- [ ] **Four plaques**, the **nine rooms** (eight Divisions and the Championship), and the **trophy**.
- [ ] **The unlock spine's items.**
- [ ] Reference images cut from the previous League's originals, sent to the owner and not committed.
- [ ] Prompts file: `docs/art/briefs/<LEAGUE>-NANO-prompts.md`, with a "Received" review when the images arrive. The review looks at every pose and item at full size: edges that cut a figure off, keyed-out holes (magenta), duplicated parts (Wave 19's G10).
- [ ] **Corrective prompts** (owner, 2026-12-12): every defect the review finds that Claude cannot correct when cutting gets a corrective prompt (an edit of the received image where possible) under "Corrective prompts" in the same file, before the art is cut.
- [ ] **Sending prompts to the owner** (owner, 2026-12-12): every request to run Nano prompts sends the prompts' .md file and a preview of every image to attach, full size and named by prompt.

## 4. Item primitives (E18-Cnn; High)
- [ ] Every rule piece the item plan needs, built on the fixture League before any item uses it, with mechanics tests and mutation checks. New item fields go in `content/schemas/catalogue.schema.json` and `src/contracts/contracts.gd`, with their score-log words (`src/rules/score_log.gd`).
- [ ] Physics-heavy pieces (phasing, mass, ghosts) get their own session.

## 5–7. Items, in batches (DC-x1…x4; Medium–High each; one item group, one PR)
Each batch needs:
- [ ] a catalogue batch (`content/catalogue/batches/E17-Dnn.json`) and its `authored_batches.gd` entry;
- [ ] mechanics tests, mutation checks, and a real-game journey (J03Cnn);
- [ ] the items held pending at shop weight 0 until the League goes live;
- [ ] card hints (`src/presentation/card_view.gd`): each item's hint names its signature effect, not just its first (missed before: the Frost Pin and the Phantom Pin show only their +Value); tactical labels (`tactical_art.gd`) and status lines; any pick UI on the **Pins view** (owner rule: never a list of pin buttons);
- [ ] **count updates** in the shared tests (authored, career, clubhouse, slice, mechanics_c11), and the earlier batches' tests when an item is replaced (W19-9a: mechanics_c38, J03C38);
- [ ] a mastery goal's metric in `src/persistence/career_profile.gd` and its scopes in `src/career/unlock_graph.gd` (batch 4);
- [ ] each shop upgrade worth its price, measured in the simulator (Wave 19's G17: Remove a Card never was).

The batches, in order:
1. **The unlock spine:** each rival's first-clear item, the champion's and the title's.
2. **The opening pool.**
3. **The rest of the initial items:** shop upgrades and tacticals.
4. **The mastery goals' metrics** (Career tallies) and **the mastery items.**

## 8. The League goes live (E22-L0n; High), the biggest step
**Content and rules**
- [ ] Out of `PENDING`; `ContentSet` entry and `LEAGUES`.
- [ ] Every item's unlock and shop weight.
- [ ] Gates: each first clear, the title, and the goals.
- [ ] `content/career/unlocks.json`.
- [ ] **Run codes** (W20-17): the League, both kits and every new item gate added to the **ends** of `LEAGUES`, `KITS` and `GATES` in `src/rules/run_code.gd` (run_code_test names what is missing), and the League to `leagues` (and `gateCount`) in `server/scores.mjs` (`qa.py scores`). The production score server is updated with that release.
- [ ] Fixture registries mirrored (every `content/fixtures/*_unlocks.json`); `qa.py content` passes.
- [ ] **League Board:** its position, its lock text naming its own gate (KIT-FIX), and its access rule (`src/clubhouse/clubhouse_model.gd`; ROYAL-ACCESS's `access_count`, LEAGUE-ACCESS's `access_reach`).
- [ ] Bootstrap's League list (out of `PENDING_LEAGUES`) and `LOADING_SETS` (`src/bootstrap/bootstrap.gd`); `HouseUiTheme.KITS` in `src/presentation/house_ui_theme.gd` (frames: its own, or House's, as Salvage and Royal use).

**The theme manifest** (`assets/leagues/<id>/manifest.json`)
- [ ] Nine stages: environment scene, signage and backdrop for each.
- [ ] Lane finishes.
- [ ] Flank backdrop, normal and reduced (`assets/ui/backdrops/<id>_*.tscn`).
- [ ] Pin deck shader.
- [ ] Trophy.
- [ ] **Celebrations:** 18 for three rivals and a champion, 20 for four (5 strikes, 5 spares, 2 per rival and champion; the UI-A9 contract, 252 × 90, `src/presentation/alley_screen.gd`), an item of their own before go-live (Wave 19's G5), scenes in `assets/ui/alley_screen/<id>/` with its `<id>_kit.gd`, the reduced-motion final tableau, and three stings (`tools/author_<id>_celebration_stings.py`). Drawn in code, so they need not wait for the art; missed before: no Wave 19 item named Spectral's until the owner asked.
- [ ] `celebrations_complete`, `delivery_status`.

**Code-drawn theme pieces** (each League adds its own branch)
- [ ] The alley's palette and shape (`alley_interior.gd`).
- [ ] The Division sign style (`assets/leagues/league_sign.gd`/`.gdshader`, UI-54).
- [ ] The carousel title card's colours (`src/clubhouse/league_carousel.gd`, UI-75; set when the League is registered as pending).
- [ ] The loading screen's lines and look (`league_loading.gd`, MUSIC-LOAD).
- [ ] The League manifest path (`MANIFESTS` in `src/presentation/league_theme.gd`), and `FIXTURE_THEMES` for its fixture League (Royal added `league.royal_c29` at go-live).
- [ ] The flank backdrop's scene script (`assets/ui/backdrops/<theme>.gd`, beside `<id>_normal.tscn` and `<id>_reduced.tscn`).

**Music**
- [ ] OGG from the source MP3; `soundtrack.gd` mapping.
- [ ] `WEB_ONLY` plus its hash; fetched on the Web (`web_music.py`), not in the pack.

**Pack-1 art integrated**
- [ ] Rivals (`assets/rivals/manifest.json`, provenance in `assets/rivals/sources/*.txt`), plaques and trophy (provenance in `assets/clubhouse/sources/*.txt`), rooms and spine items; cut by `tools/author_<id>_art.py`.
- [ ] Sources kept lossless in `sources/` (`.gdignore`, export filter).
- [ ] `web_textures.py` compression.
- [ ] **ASSET-LEDGER** entries (source Nano).
- [ ] "Art to come" marks where art is still missing.

**Balance**
- [ ] `qa.py balance` against the E24a budgets (novice, average and accurate players, 60 seeds each).
- [ ] `tools/slice_strategies.gd` gets the League's builds and a model of its lane conditions.
- [ ] The committed builds' budget: at least three of the League's builds in the accurate player's 0.06–0.45 title band (E24a.json `budgets.builds`; W19-12b).
- [ ] Fix walls such as Royal's Mult Cap; owner sign-off on changes.

**Tests**
- [ ] `league_<id>_test` (set, targets, lanes, rivals, kits, items, rewards, registry, goals, specialists, theme).
- [ ] **J22L0n**: the full League end to end (board, attempt, all eight Divisions with banks checked independently, save and resume, title, rewards in attempt 2).
- [ ] **J22L0nART**: stages in both orientations, finishes, pins and balls in play, item art, celebrations, rivals, plaques, trophy.
- [ ] J10, J11, J11ART, JLOAD (`music_load_test`), `league_spec_test`, and the earlier Leagues' J22L0x. Counts to move: goals (J10), the Binder's totals and Charms (J11), README's collection line and League table. A journey that rerolls until its items come sets `lab.shop.open_leagues`, so a new League's items don't crowd them out (W21-15).
- [ ] Registered in `qa.py` JOURNEYS, `tools/ci_suites.yml` and the AGENTS.md journey list. Missed before: AGENTS.md still stops at J22L03 (Royal's J22L04 was never added).

**Web**
- [ ] `qa.py web` (JW01); a League that adds fetched files also updates `tools/web_sw.py`, `src/platform/web_qa.gd` and `tests/web/web_journey.mjs` (MUSIC-LOAD did for the tracks).
- [ ] `index.pck` under the soft limit, 55 MB since Nature (W21-15; 50 MB before, owner, 2026-12-14; Wave 19's G12); record the size (WEB-SIZE).

## 9. Kits from the League's own items (as KIT-2; High)
- [ ] Claude probes loadouts; **[Owner]** picks them.
- [ ] Kit catalogue entries and kit art (card, icon and reduced motion; `assets/items/kits/`, cut by `tools/author_kit_art.py`). The spec's interim kits (shipped items only) are reworked from the League's own items here.
- [ ] `qa.py kits`: every kit in every live League (KIT-1's carry rules), plus a `qa.py balance` re-run.

## 10. Art pack 2 (as AV-R3; Medium)
- [ ] The remaining items, the mastery **ribbons**, and the kits' cards.
- [ ] Integrated as delivered, with the art journey, ASSET-LEDGER and award icons in Latest Unlocks (UI-95).

## 11. Effects and sound for every item (as AV-R4; Medium–High)
- [ ] An events projection (`<id>_events.gd`) wired into `ability_director.gd`.
- [ ] Glyph motifs (`<id>_glyph.gd`), shop cues (`<id>_shop.gd`) and tactical markers.
- [ ] Authored foley and activation sounds (`tools/author_<id>_audio.py`, `assets/audio/<id>_sources.json`).
- [ ] Reduced-motion versions of the cues (still under Reduced Motion or flash); the `effects_audio` flags on. The items' `reduced_motion` asset slot comes with their art (packs 1 and 2), not with this step.
- [ ] **Effects journeys** per batch (JAVxnA–D; Spectral's JAVSP3A–E, one more for W19-9a's items), registered in CI; an item no journey makes pay is covered by a projection unit test (`<id>_events_test`).

## 11b. The owner's phone check (the end of step 11)
- [ ] The whole League end to end on a phone; the kit list, wording, art, effects and music.
- [ ] A fresh Performance log from the site played (khoix.net and github.io keep separate logs).
- [ ] Fixes land as lettered items.

## Every step
- [ ] **The gaps list** (owner, 2026-12-12): any difference found between what a wave did or plans and this checklist goes on the wave's gaps list in docs/AI-HANDOFF.md, with the item that closes it, until it is closed.
- [ ] **One item, one PR:** CI passes, then the PR is opened; the owner merges before the next item starts.
- [ ] `docs/handoffs/<id>.md`, the checklist line in AI-HANDOFF (CI number, PR, merge), and the ROADMAP row.
- [ ] `qa.py batch` on what the step touches; `qa.py import` after new scripts; mutation checks for new rules.
- [ ] Screenshots sent to the owner, never committed.
- [ ] Say what was not tried (phone, Web size if unmeasured).
