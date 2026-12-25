# Agent task handoff: TOP10-PROMPT, a run's end asks for initials

## Assignment
- **Objective** (owner, 2026-12-23): "It is in no way clear that you have to tap that to add a score, nothing stands out about that presentation. Instead of tasking the player with finding hidden buttons, just prompt them at the end of their run after the League's end screen, and after the award screen if it triggers, to input their score."
- **Owner:** Claude. **State:** DONE. The owner saw the screens before the commit and set the landscape board (below); Around The World's: "what you have for at the end of the Around the world circuit works."

## What the player has
- **After League's End, and after the awards when there are any,** "You Made The Top 10!": the score, the place it would take, three letter wheels, Post Score and Skip. It comes on the way to wherever the player was going: Retry League, New Run, the Clubhouse, or the menu's Restart.
- **Then the board** with their row lit, and Continue.
- **In landscape** (owner: "Split the top 10 into two 5 row columns. Put your score details under that, vertically centered between the top 10 and buttons. Also horizontally center all three sections."). Portrait keeps one column.
- **Around The World** asks the same after a finished circuit; its Top 10 button is gone.
- **The result's Run tile** is "Run Code": the code, to copy. It posts nothing.

## Calls made
- **Only a score that would place is asked about.** The server keeps ten; asking for initials it would throw away helps nobody. The owner was told.
- **No board, no prompt:** none on the GitHub preview, for a shared seed, a Tour leg or a run without a pin; and a board that does not answer holds the player up for three seconds at most.
- **Skip is final.** A finished run is not kept, so it cannot be posted later. (A run that wins the trophy case is kept until it has been asked about: CASE-SCORE.md.)
- The board is now asked for when a run that could be posted ends, not only when a player opens it.

## Validation evidence
| Check | Result |
|---|---|
| `unit` | PASS; `place_for` on full, short, empty and unanswered boards, ties, and rows from a newer version |
| JTOP10 (`qa.py scores`), headless and rendered | PASS: the prompt after League's End, after the awards, before Retry's new run and after a circuit; refused initials; Skip; an empty score; no server; a server that does not answer; the landscape board's columns and centring measured |
| JWORLD, JPUZZLE, JPATTERN, JSEED, JENDLESS, J06, J07, J10, J11, J22L01 | PASS |

## Known limits
- Browser QA never posts, so JW02 does not see the prompt; JTOP10 plays it in the native game.
- `web` (JW01, JW02) was left to CI.
