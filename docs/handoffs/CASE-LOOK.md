# Agent task handoff — CASE-LOOK, the Trophies page before and after the trophy case

## Assignment
- **Objective** (owner, 2026-12-25), on the page before and after the first League title: "There's really no significant difference." Three previews followed, and the owner chose "Build it" on the third. On the way:
  - "Love the new looks." "Instead of calling it 'open shelves', just call it 'trophies'."
  - "Make the trophy case background a little darker and give it some subtle lines to look like a shelf with a little depth."
  - "On the open shelves, don't provide the label for trophies you haven't won yet. And don't let the player tap on them to get more details. That adds a little value to getting the trophy case, because now you can see what you don't have."
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Branch:** `claude/project-thread-go6p5z`.

## What changed
- **Before the case:** bare, dusty, slightly crooked boards on brackets against an old brick wall, a cobweb here and there, under a rough "TROPHIES" sign and the line on how to win the case. A piece not yet won is only its silhouette: no label, no tap, no focus. A piece won before the first title keeps its picture, a paper label and its preview.
- **After it:** a walnut cabinet with a crowned top, a gold plate and brass corners. Each shelf is a darker, boarded box with side walls and a floor. A lamp hangs over every piece, bright over the ones won. Every piece has its label and opens, won or not, as before.
- **Where:** `src/clubhouse/trophy_looks.gd` (new) holds the styles and the drawing, all in code with fixed seeds, no new art. `clubhouse.gd` lays the page out (`_refresh_trophies`, `_crown`, `_draw_shelf`, `_trophy_piece`), and `_cased` says which look it is.
- **Names kept:** `Trophy_<id>`, "Art", the hidden "Name", `CrownText`, `CaseHint`, `CaseGlass`, `TrophyCase`. New: `CaseTop` and each row's `Headroom`, both only with the case won.
- **Lamps follow their pieces:** a row's shelf is drawn again whenever its pieces are laid out. Without that, turning the phone left the lamps where the pieces had been.

- **No box after a tap** (owner, 2026-12-25: "Anyway we can drop that highlight box?"): the ring round a piece is the keys' own marker, and closing a tapped trophy left it on. `Clubhouse.ringed` now shows it only while a keyboard or pad is in use, on the shelves and the Goals cards alike. J11 checks both ways.

## Verification
- `qa.py unit`, `content`; J11 headless and rendered, J11ART, JAVS5B, JAVN4BC, JAVN5BC and J22L03TROPHY rendered: PASS.
- J11 checks both looks: the sign and the hint; silhouettes with no label that do not open; a plaque won before the title that does; every piece labelled in the case; each lamp over its piece with the phone turned and turned back (this one fails with the redraw taken out).
- Looked at in captures at 780x1688, 640x1136 and 1688x780, new player, two plaques, and case won.
- **Not tested:** a real phone.

## Known
- With nothing won, no piece takes keyboard focus, so on a computer the page scrolls by wheel or drag only.
