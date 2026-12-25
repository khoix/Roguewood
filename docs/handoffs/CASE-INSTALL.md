# Agent task handoff — CASE-INSTALL, the trophy case is put up by the player

## Assignment
- **Objective** (owner, 2026-12-25): "When the player wins the trophy case, does anything happen to introduce them to their new case? Do they have to install it? Do we switch them to the page to show them what they've won? Is there an animation installing it? Anything?" Nothing did. A 13-second clip followed ("Mock it up, please."), and the owner chose "Build it" on it.
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Branch:** `claude/project-thread-go6p5z`, from main `200971c`.

## What the player has
- The awards of the run that wins the first League title end on the **Trophies** page, not on Lanes. The dusty shelves are still up, under "Your Trophy Case Has Arrived" and a glowing **Install Trophy Case** button.
- The tap plays the install, about nine seconds: a gust takes the dust, the boards and the sign fall, the cabinet drops in behind the hovering trophies, the glass slides across, the lamps come on one by one, the title that won the case lights last, and then the names of everything still to win appear.
- **Tap to Skip** (or any key) jumps to the finished page. So do another tab and a turned phone.
- Left alone, the button waits on the page. Until it is pressed, the page keeps the bare shelves' rules (no label, no tap on a piece not yet won).
- **A player who won the case before this version** finds the button there once too. This is Claude's choice, told to the owner in the PR.
- **Reduced Motion:** the bare page fades into the cabinet and the lamps come up together, in about four seconds. Nothing falls, flies or shakes. **Reduced Flash:** no lamp flickers, and the title has a soft glow in place of the burst.

## How it works
- `career.club.case_installed` (career_profile.gd; optional within schema 2, as `tracked` is) is written and saved at the tap, before the scene, so closing the game partway leaves the case installed.
- `src/clubhouse/case_install.gd` plays over the real page. The bare page is moved behind the pages, the Clubhouse lays the cabinet out in its place, and copies of the trophies travel between the two. Everything is a function of `now`. `finish()` is safe at any moment and leaves the page exactly as a fresh visit lays it out.
- `Clubhouse.case_waiting()`, `offer_case()`, `install_case()`, `end_install()`; `show_tab` and `_refresh_trophies` end a scene in play. Anything new that lays that page out again must call `end_install()` first.
- `trophy_looks.gd`: the rough shelf in parts (brackets, board, dust, webs), and a power for each lamp.
- `bootstrap.exit_to_clubhouse` opens the page when the run's awards hold the case (`throw_lab.trophy_case_pending`).
- Sounds are the game's own, at the effects level.

- A score that makes the Top 10 is asked for once the case is up: CASE-SCORE.md.

## Verification
- `qa.py unit`, `content`. J11 headless and rendered plays the whole scene from a real first title, then cuts it short by tap, key, tab and a turned phone, plays the calm version, and after each compares the page with a fresh one. J11ART, JAVS5B, JAVN4BC, JAVN5BC, J22L03TROPHY and JLARGE rendered; J06, J09, J10, JDATA and J22L01 to J22L06 headless: PASS.
- Looked at in captures at 780x1688, 1688x780 and 1280x720, with Reduced Motion, Reduced Flash and Larger Text, and with two titles.
- The scene's own work is under 1 ms a frame on average and 4 ms at most here without a screen, after 13 ms at the tap.
- **Not tested:** a real phone, and the sound mix by ear.

## Known
- With Larger Text on, upright, "Tap to Skip" covers part of a plaque's label until the names appear.
