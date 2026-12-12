# Building a League: the full checklist

The detail behind docs/ROADMAP.md, "Building a League, step by step" (its numbers match; section 0 comes before step 1). Owner, 2026-12-12: the coordinator follows it for every League from Spectral on and checks pushed items against it. Taken from how Royal was built (Waves 16–18, E17-L04 → E22-L04 → KIT-2 → AV-R4 → MUSIC-LOAD) and how Salvage and Neon were built before it.
- **[Owner]** marks a decision the owner makes. Claude proposes it and asks before writing anything that depends on it.
- **"Missed before"** marks a piece an earlier League forgot until late.

## 0. Before the spec [Owner]
- [ ] **The League's look**, in one line (Royal: plum and gilt court; Spectral: a haunted winter manor at midnight).
- [ ] **Who makes the art:** Nano (Claude prompts and integrates) or Codex (from a brief).
- [ ] **The lanes:** two lane conditions plus House Oil.
- [ ] **The three mastery goals**, and whether each is one run or Career.
- [ ] **The kit count:** two per League from Spectral on.
- [ ] **The music track** in `assets/audio/music/source/`. Missed before: Royal played the House track until W18-8.
- [ ] **What opens it** (`opens` on the earlier League, or a rule like ROYAL-ACCESS's "any two of the first three titles"), and **what its title opens**.
- [ ] **New ideas, not reused patterns** (owner, 2026-12-12, W19-9a). Shop upgrades and Charms should be new and fit the theme, not a reskin of an earlier League's (Royal Warrant's forced offer, Salvage's copy).
- [ ] **Catalogue totals:** the release counts (100 Charms, 24 tacticals). Say what the League's items do to the remaining Leagues' share.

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
- [ ] **Rivals** in `content/leagues/rivals.json`, with their **line library** in `content/rival_lines.json` (introduction, signature, defeat).
- [ ] **The item plan:**
  - about 27–30 items across pins, balls, Charms, tacticals and shop upgrades;
  - initial, boss, champion, title and mastery unlocks against the availability targets;
  - which primitives each item needs.
- [ ] **Definitions batch** (E17-Dnn): lanes, kits and any definitions the spec needs.
- [ ] **Registered as pending:** `ContentSet.PENDING`, and a "coming soon" card on the carousel.
- [ ] **Handoff** with the spec, the open owner questions and the pieces E18 must build.

## 2. Rules and lanes (E18-Cnn; High)
- [ ] **Three boss rules** in the frame calculation (frame_rules / frame_builder / rival_rules). Each has its own score-log line and status line, and rule badge text.
- [ ] **Two lane conditions** in physics (`lane_spec.gd`), with the physics digest unchanged.
  - Each is code-drawn as a lane finish (`lane_visual.lane_condition.*.tres`, lane.gdshader) and shown in the **Lane view**.
  - Tune by measurement, not by the spec's number (Spectral's Mirror Line moved from 30 ft to 42 ft).
- [ ] **Fixture League** (`--content=<id>_cNN`, content/fixtures/), its fixture theme mapping (`FIXTURE_THEMES`), `mechanics_cNN_test`, mutation checks, and a journey (J03Cnn).

## 3. Art prompts, pack 1 (Medium; early, so the owner can generate while the code goes on)
- [ ] **Four rivals** as six-pose portrait sheets; the champion is an edit of a rival.
- [ ] **Four plaques**, the **nine rooms** (eight Divisions and the Championship), and the **trophy**.
- [ ] **The unlock spine's items.**
- [ ] Reference images cut from the previous League's originals, sent to the owner and not committed.
- [ ] Prompts file: `docs/art/briefs/<LEAGUE>-NANO-prompts.md`, with a "Received" review when the images arrive.

## 4. Item primitives (E18-Cnn; High)
- [ ] Every rule piece the item plan needs, built on the fixture League before any item uses it, with mechanics tests and mutation checks.
- [ ] Physics-heavy pieces (phasing, mass, ghosts) get their own session.

## 5–7. Items, in batches (DC-x1…x4; Medium–High each; one item group, one PR)
Each batch needs:
- [ ] a catalogue batch (`content/catalogue/batches/E17-Dnn.json`) and its `authored_batches.gd` entry;
- [ ] mechanics tests, mutation checks, and a real-game journey (J03Cnn);
- [ ] the items held pending at shop weight 0 until the League goes live;
- [ ] card hints (`card_view.gd`), tactical labels (`tactical_art.gd`), and any pick UI on the **Pins view** (owner rule: never a list of pin buttons);
- [ ] **count updates** in the shared tests (authored, career, clubhouse, slice, mechanics_c11).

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
- [ ] Fixture registries mirrored; `qa.py content` passes.
- [ ] **League Board:** its position, its lock text naming its own gate (KIT-FIX), and its access rule.
- [ ] Bootstrap's League list and `LOADING_SETS`; `UiTheme.use_kit` League list (frames: its own, or House's).

**The theme manifest** (`assets/leagues/<id>/manifest.json`)
- [ ] Nine stages: environment scene, signage and backdrop for each.
- [ ] Lane finishes.
- [ ] Flank backdrop, normal and reduced (`assets/ui/backdrops/<id>_*.tscn`).
- [ ] Pin deck shader.
- [ ] Trophy.
- [ ] **Celebrations:** 18 (5 strikes, 5 spares, 2 per rival; the UI-A9 contract, 252 × 90), with the reduced-motion final tableau and three stings.
- [ ] `celebrations_complete`, `delivery_status`.

**Code-drawn theme pieces** (each League adds its own branch)
- [ ] The alley's palette and shape (`alley_interior.gd`).
- [ ] The Division sign style (`league_sign.gd`/`.gdshader`, UI-54).
- [ ] The carousel title card's colours (`league_carousel.gd`, UI-75).
- [ ] The loading screen's lines and look (`league_loading.gd`, MUSIC-LOAD).
- [ ] The League manifest path (`league_theme.gd`).

**Music**
- [ ] OGG from the source MP3; `soundtrack.gd` mapping.
- [ ] `WEB_ONLY` plus its hash; fetched on the Web (`web_music.py`), not in the pack.

**Pack-1 art integrated**
- [ ] Rivals, plaques, rooms, trophy and spine items.
- [ ] Sources kept lossless in `sources/` (`.gdignore`, export filter).
- [ ] `web_textures.py` compression.
- [ ] **ASSET-LEDGER** entries (source Nano).
- [ ] "Art to come" marks where art is still missing.

**Balance**
- [ ] `qa.py balance` against the E24a budgets (novice, average and accurate players, 60 seeds each).
- [ ] `slice_strategies.gd` gets the League's builds and a model of its lane conditions.
- [ ] Fix walls such as Royal's Mult Cap; owner sign-off on changes.

**Tests**
- [ ] `league_<id>_test` (set, targets, lanes, rivals, kits, items, rewards, registry, goals, specialists, theme).
- [ ] **J22L0n**: the full League end to end (board, attempt, all eight Divisions with banks checked independently, save and resume, title, rewards in attempt 2).
- [ ] **J22L0nART**: stages in both orientations, finishes, pins and balls in play, item art, celebrations, rivals, plaques, trophy.
- [ ] J10, J11, J11ART, JLOAD and the earlier Leagues' J22L0x.
- [ ] Registered in `qa.py` JOURNEYS, `tools/ci_suites.yml` and the AGENTS.md journey list.

**Web**
- [ ] `qa.py web` (JW01).
- [ ] `index.pck` under budget (45 MB); record the size (WEB-SIZE).

## 9. Kits from the League's own items (as KIT-2; High)
- [ ] Claude probes loadouts; **[Owner]** picks them.
- [ ] Kit catalogue entries and kit art (card and icon; `assets/items/kits/`).
- [ ] `qa.py kits`: every kit in every live League (KIT-1's carry rules), plus a `qa.py balance` re-run.

## 10. Art pack 2 (as AV-R3; Medium)
- [ ] The remaining items, the mastery **ribbons**, and the kits' cards.
- [ ] Integrated as delivered, with the art journey, ASSET-LEDGER and award icons in Latest Unlocks (UI-95).

## 11. Effects and sound for every item (as AV-R4; Medium–High)
- [ ] An events projection (`<id>_events.gd`) wired into `ability_director.gd`.
- [ ] Glyph motifs (`<id>_glyph.gd`), shop cues (`<id>_shop.gd`) and tactical markers.
- [ ] Authored foley and activation sounds (`tools/author_<id>_audio.py`, `assets/audio/<id>_sources.json`).
- [ ] Reduced-motion versions; the `effects_audio` flags on.
- [ ] **Effects journeys** per batch (JAVxnA–D), registered in CI.

## 11b. The owner's phone check (the end of step 11)
- [ ] The whole League end to end on a phone; the kit list, wording, art, effects and music.
- [ ] A fresh Performance log from the site played (khoix.net and github.io keep separate logs).
- [ ] Fixes land as lettered items.

## Every step
- [ ] **One item, one PR:** CI passes, then the PR is opened; the owner merges before the next item starts.
- [ ] `docs/handoffs/<id>.md`, the checklist line in AI-HANDOFF (CI number, PR, merge), and the ROADMAP row.
- [ ] `qa.py batch` on what the step touches; `qa.py import` after new scripts; mutation checks for new rules.
- [ ] Screenshots sent to the owner, never committed.
- [ ] Say what was not tried (phone, Web size if unmeasured).
