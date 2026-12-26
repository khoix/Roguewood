# Agent task handoff: TOP10-LATER (W21-7), scores sent when the board is back

## Assignment
- **Objective** (owner, 2026-12-24): a score made while the score server is down is kept on the device and sent when it is back. Only for a run that began with the server (it has a token, TOP10-TOKEN), never sent twice, shown as waiting, and dropped with a word when the server will not have it.
- **Owner:** Claude. **State:** DONE.
- **Paths:** src/platform/unsent_scores.gd (new), score_service.gd, run_pass.gd; src/presentation/top_ten.gd; src/bootstrap/bootstrap.gd; src/persistence/save_store.gd. The server is unchanged.

## What the player has
- **At the run's end:** the prompt asks as always, with Save Score and "The shared board is out of reach. Your score is saved here now, and posted when the board is back." It asks even when ten on the device are ahead, since the shared board's ten are not known.
- **When the board stops answering with the prompt open,** Post Score saves the score the same way.
- **While it waits,** it is on the device's Top 10, whose line adds "One score is still to be posted."
- **When the board is back,** the Clubhouse sends it on the next page or within a minute, and the Lanes page and the Top 10 say how it went: "Your score of 70 is now number 7 on the shared Top 10.", or that ten are still ahead, or why it was not posted.

## How it works
- `UnsentScores` (save kind `unsent`) holds each score with its initials and its run's pass, whose token it renews before sending. It is written again at each renewal, so a game closed in between can still send.
- **Never twice:** the server takes a card it already has from that run as the same one (TOP10-TOKEN), so a score whose answer was lost can be sent again.
- `ScoreService.post` is now the one way to post, with the token's renewal in it. The prompt and the waiting scores share it.
- **The trophy case** (CASE-SCORE) no longer holds a score back until the board answers: it is asked about once the case is up, and saved like any other.

## Calls made
- A run the server never heard of still stays on the device for good.
- Waiting scores are not exported (their tokens belong to this device), and Reset My Data deletes them.
- "Too many posts" also waits, once a score is on the list.

## Validation evidence
| Check | Result |
|---|---|
| `unit`, `content`, `integration` | PASS; new: unsent_scores_test.gd |
| JTOP10 (`qa.py scores`) | PASS; new stage 7, headless and rendered, with a server that stops and starts: a run that ends while it is down, one whose board goes away with the prompt open, a score that arrived but whose answer was lost, and one refused. Stage 3: a waiting score on the tab, and one with ten ahead on the device |
| `web`, J06, J07, J11, JENDLESS, JWORLD, JSEED, JDATA | PASS |
| Deliberate breaks | 18, all caught but one, a second guard behind another |

## Known limits
- Not tried on a phone, or against the owner's host.
- Scores are sent from the Clubhouse only, so that the player is there to be told.
- A run put down for more than 90 days is forgotten by the server, and so is its waiting score.
