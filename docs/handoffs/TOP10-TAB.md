# Agent task handoff: TOP10-TAB, the Top 10 as a Clubhouse tab

## Assignment
- **Objective** (owner, 2026-12-23): "I would like to see what having the Top 10 as a tab on the clubhouse page would look like. Right of Board." Then, on the captures: "Let's commit this."
- **Owner:** Claude. **State:** DONE.
- **Paths:** src/clubhouse/clubhouse.gd (`TABS`, `tab_name`, `adopt_scores`); src/presentation/top_ten.gd (`in_club`); src/bootstrap/bootstrap.gd; src/platform/clip.gd, web_qa.gd.

## What the player has
- **Five tabs:** Board, Top 10, Binder, Trophies, Goals. Top 10 holds the three boards behind their own tabs, the chosen run's slip, and Paste Code, Copy Code and Try Seed.
- **In landscape** the ten are two columns of five, as on a posted score's board. Portrait keeps one column.
- **The menu's Top 10 entry is gone.**
- **Where there is no board** (the GitHub preview) the tab is Run Codes, as the menu's entry was.
- The run's end prompt and the result's Run Code are the same sheets as before.

## Calls made
- **The menu's entry went.** It was the recommended option on the card that came with the captures; the owner answered in words that did not name it, and was told.
- **The board is asked for each time the tab is opened,** never while another tab shows.

## A trap it met
On the Web the page itself listens for taps on Copy Code and Paste Code (clip.gd), and knows only their rectangles. A page, unlike a sheet, can have the menu open over it: `Clip.covered` takes the rectangles away while it does. There are now two `Clip`s, so what the browser holds is shared (static) and serves the one whose buttons show.

## Validation evidence
| Check | Result |
|---|---|
| JTOP10 (`qa.py scores`), headless and rendered | PASS; new: the tab's place and name, the menu without it, both orientations, the two columns, the clipboard's rectangles under the menu, leaving the tab |
| J11, JPUZZLE, `unit` | PASS |
| `web` (JW01, JW02) | PASS, before the capitals and header fixes were merged in; new in JW02: the tab, and no clipboard rectangles while the menu is open |
