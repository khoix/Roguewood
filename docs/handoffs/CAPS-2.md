# Agent task handoff: CAPS-2 and HEADER-1, initial capitals and centered headers

## Assignment
- **Capitals** (owner, 2026-12-23): "Looks like we started back not using initial capitalization again. Please make sure that does not happen again going forward and correct it wherever it has happened again."
- **Headers** (owner, 2026-12-23): "Some headers, like “Court Order” aren’t properly centered. Usually ones with an icon left of them. Look for other instances of this and correct them."
- **One PR** with TOP10-TAB (owner, 2026-12-23: "Roll the last three asks into one PR. The initial caps, header centering, and Top 10 change."; handoffs/TOP10-TAB.md).
- **Owner:** Claude. **State:** DONE.
- **Paths:** src/rules/text_case.gd; src/presentation/text_case_guard.gd; tests/text_case_test.gd; the texts in content/ and src/; src/presentation/endless_board.gd (`header`), house_ui_theme.gd (`centre_words`).

## Why the capitals slipped
The guard took a leading digit as a start, so "2 frames left" passed. It never looked after a colon (UI-28's rule had no check), after a semicolon, at a tooltip or at drawn text. And it only ever saw what a journey put on screen.

## The rule now
AGENTS.md, "Capitals rule". Two checks on the one rule file: `text_case_test` reads all content and source text; `--text-case-guard` reads every native journey's screen.

## Calls made
- **A number's word is capitalized** ("2 Frames Left", "4-Pin"), but not a unit, "1 of 2", or money ("+$1 if standing").
- **A semicolon's second half is a new sentence** ("Items pay no money this match. Match pay and interest still come.").
- **Headings and buttons are in title case,** the owner's UI-13 note, which newer ones had lost ("Manage pins", "Routes taken", "The lane: House Oil", trophies and glossary words). Both checks now fail on a button, or a label named as a title or heading, of up to five words that is not. Toggles, options and item cards are left alone.
- **Developer text is left alone:** validation errors, batch design records, fixtures' notes, copied logs.

## Headers
`EndlessBoard.header()` centers the icon and title as one; tags (Grade, Floor, the target) sit at the right end. JENDLESS fails when a header is off center or wider than its row.

## Known limits
- `qa.py shell` plays in the real save folder, so it passes only the first time on a machine (the tutorial is then seen). J01 is the same test with its own saves.
- The source check reads literals. A text built letter by letter, or one passed in from the browser, is only seen on screen.
