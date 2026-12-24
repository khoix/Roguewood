# Agent task handoff: TOP10-TAB, the Top 10 as a Clubhouse tab

## Assignment
- **Objective** (owner, 2026-12-23): "I would like to see what having the Top 10 as a tab on the clubhouse page would look like. Right of Board." Then, on the captures: "Let's commit this."
- **Owner:** Claude. **State:** DONE.
- **Paths:** src/clubhouse/clubhouse.gd (`TABS`, `tab_name`, `adopt_scores`); src/presentation/top_ten.gd (`in_club`); src/bootstrap/bootstrap.gd; src/platform/clip.gd, web_qa.gd.

## What the player has
- **Five tabs:** Board (Lanes since LANES-TAB, below), Top 10, Binder, Trophies, Goals. Top 10 holds the three boards behind their own tabs, the chosen run's slip, and Paste Code, Copy Code and Try Seed.
- **In landscape** the ten are two columns of five, as on a posted score's board. Portrait keeps one column.
- **The menu's Top 10 entry is gone.**
- **Where there is no board** (the GitHub preview) the tab was Run Codes; since TOP10-NOTES (below) there is none.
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

## TOP10-NOTES, the owner's play notes (2026-12-24)
- **"Remove the “paste” button and make an overlay prompt option in the hamburger menu named “Try Seed”. Make sure the remaining buttons span the width evenly."** Paste Code is in the Clubhouse menu's Try Seed, a prompt with Paste Code, Try Seed and Back (to the menu). The tab keeps Copy Code and Try Seed for the run chosen on the board, half the width each.
- **"Remove the “places open” notes. Shift content beneath up." and "Remove “Furthest leg…” note."** The line under the board takes room only when there is something to say: the board is out of reach, a run is from another version, a copy was refused.

Calls made:
- "Highest scores, all time." and "Fewest throws, all time." went too: they are the same line on the other two boards.
- "Checking the board…" went, or the board would jump on every tab. Until the board answers, its places have numbers and no "Open".
- Copy Code answers on the button itself ("Copied" for two seconds), so nothing moves.
- With no score server the tab had nothing left, so there is none; Try Seed is in the menu everywhere.
- Try Seed is in the Clubhouse's menu only, as the entry before it was, not in a run's.

| Check | Result |
|---|---|
| JTOP10, headless and rendered | PASS; new: no note and no gap, the buttons' widths, Try Seed from the menu and back, no tab without a server |
| `web` (JW01, JW02) | PASS; new: Try Seed through the browser's clipboard, its prompt when refused, the older way to copy, and Copy Code not listening under it |
| J11, JPUZZLE, `unit` | PASS |

## LANES-TAB, Board is now Lanes (2026-12-24)
- **"Let’s change the “Boards” tab name in the clubhouse to “Lanes”."** The first tab reads Lanes on every screen. It read Board on a phone and League Board on a wide screen.
- **What named the old tab follows it:** the League and Kit entries in Talk the Talk, and the line over the Mastery goals, now say "the Lanes tab".
- In code and in these notes the page is still the League Board (`"board"`); nothing saved changes.

| Check | Result |
|---|---|
| J11, headless and rendered; JTOP10 rendered | PASS; new: the tab reads Lanes, in portrait and in landscape |
| `unit`, `content`, J11ART rendered | PASS |
