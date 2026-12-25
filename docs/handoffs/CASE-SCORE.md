# Agent task handoff — CASE-SCORE, the score is asked for after the trophy case is up

## Assignment
- **Objective** (owner, 2026-12-25): "Make sure they don't lose the opportunity to input their score when they install the trophy case. It should happen after the install."
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Branch:** `claude/project-thread-go6p5z`, from main `b4d937a` (after CASE-INSTALL, PR #216).

## What the player has
The run that wins the trophy case used to ask for initials after its awards and before the Clubhouse, so the prompt was not lost, but it came between the awards and the new case. Now, for that run only:
- **Installed:** "You Made The Top 10!" opens over the finished case, as the install ends or is skipped.
- **Left for later:** on leaving the Trophies page without installing, it opens over the page the player went to. The case still waits.
- **Off to practice, the tutorial or a seed from the menu:** back in the Clubhouse.
- **Game closed** during the awards, on the waiting page, or partway through the install: at the next start, once the title screen is gone.
- **The board does not answer:** nothing opens, and the next page or start asks again.

Asked once: posting or Skip settles it, and Skip stays final. A score that would not make the ten is still not asked about. Every other run asks where it did before.

## How it works
- `bootstrap.exit_to_clubhouse` writes the run's entry to a save of its own, `score` (save_store.gd, version 1), when the awards hold the case. If it cannot be written, or there is no score server, the old order stands.
- `Clubhouse.settled` fires when a page opens and when the install ends. `_ask_owed_score` answers it, and the title's end. `_may_ask_owed` keeps it from opening over the menu, a sheet, the title, the install or the waiting case; it is checked again when the board has answered, as the player may have moved on.
- `TopTen.offer` returns whether the score is settled, and `posted` clears the save as soon as the server has it, so closing the game on the posted board does not ask twice.
- Reset Player Data clears an owed score. Export leaves it out, and an import leaves it alone.

## Verification
- JTOP10 (`qa.py scores`), headless and rendered, stages 4 and 5 with a server: the whole install, one skipped, the page left, practice started, and the game closed partway and opened again from its title, where the score is posted and kept once. Stages 2 and 3: nothing kept without a server; kept while a server does not answer. Before the change stage 4 failed on the prompt coming before the Clubhouse.
- `unit`, `content`, J11 headless and rendered, J06, J09, J10, J22L01, JDATA (the reset), JSEED, JWORLD: PASS.
- **Not tested:** a real phone.
