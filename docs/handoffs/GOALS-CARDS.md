# Agent task handoff — GOALS-CARDS, the Goals page as ribbon cards

## Assignment
- **Objective** (owner, 2026-12-24): "Also, the goal page is very much just a bunch of text. We need to adjust it to align with the style. Show me some previews for that." Of three previews (Ribbon Cards, Ribbon Wall, Lanes) the owner chose: "I like 1#, Ribbon Cards, but with the tapped popup from Ribbon Wall."
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Branch:** `claude/project-thread-uoxpcf`.

## What changed
- **The page** (`src/clubhouse/goals_page.gd`, new): a tray of the three goals that can be followed (empty slots say Pick a Goal), then each League's goals under its plate. A card has the goal's ribbon on its League's felt, what it asks, its progress (a pin for each time it asks, up to five; a bar above that), In One Run or Career, pictures of the items it wins, and a star to follow it. Followed cards have a gold edge; won ones a warm plate and a tick. One column upright, three on a phone's side; the columns follow the page's width.
- **The popup** (`clubhouse.gd`, `_open_goal`): a tap on a card or a tray slot opens the Clubhouse's preview card with the full-size ribbon, the progress, the items by name, and Follow or Stop Following. A won goal says on which run.
- **A fourth goal** is refused on the card whose star was pressed (or in the popup). The old message sat at the top of the page, out of sight once scrolled.
- **Small pictures** (`tools/author_goal_art.py`, `assets/clubhouse/goals/`): the page shows about sixty pictures at once, and their full sheets would take some 250 MB of GPU memory. It draws trimmed copies of the shipped art instead, about 11 MB in all; nothing is repainted. A goal without one falls back to the full art.
- **`league` on each objective** in `content/career/unlocks.json` (and the fixtures that copy it): the League the goal came with. It only groups the page; a goal still counts wherever it can be met.

## Adding a goal (Nature, Wave 21)
Give it its `league`, land its ribbon, run `python3 tools/author_goal_art.py`, import, set `mipmaps/generate=true` on the new files and run `python3 tools/web_textures.py`. `clubhouse_test.gd` names any picture that is missing.

## Verification
- `qa.py unit`, `content`, `integration`; J11 headless and rendered, J11ART, JAVS5B rendered, JAVN4BC, JAVN5BC: PASS.
- J11 drives it by touch: a card's tap opens its goal and follows nothing, a star's tap follows and opens nothing, a fourth is refused in both places, a tray slot opens its goal, Close returns to the card, and a turned phone gets three columns and a popup that fits. New captures: clubhouse_goal_preview, clubhouse_goals_landscape, clubhouse_goal_preview_landscape.

## Known limits
- **Not tested:** a real phone.
- A goal met in one run reads 0 here between runs, as before: its count starts again with each run.

## Follow-up: GOALS-HIDE, the Lanes page agrees with the tray (2026-12-24)
- **Asked** (owner): "Should these two following dashboards have the same goals tracked?" With nothing followed, Lanes filled its Following list with the next three open goals while the Goals page said 0 of 3. Of two previews (the list hidden, or labelled Next Goals) the owner chose to hide it.
- **Changed:** `CareerProfile.followed` gives only the followed goals still open, and `bootstrap.gd` `_refresh_career_line` shows those; with none, the caption and the bars are hidden and the plate holds the four figures. `CareerProfile.goals`, which falls back to the first open goals, still writes the run summary's text.
- **Checks:** J10 (a fresh Career has no list), J11 (a followed goal has its bar and count), `clubhouse_test.gd` (none followed, one followed, a followed goal completed).
