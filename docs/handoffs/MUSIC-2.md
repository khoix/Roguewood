# Agent task handoff — MUSIC-2, the puzzle and Nature tracks

## Assignment
- **Objective:** two new tracks from the owner (Suno): one for the puzzles, one for the Nature League.
- **Owner, 2026-12-22:** "Here they are. Similar to the others, puzzle should also preload during the game loading screen and play then."
- **Owner:** Claude. Reviewer: the repository owner, by PR.
- **State:** DONE.
- **Branch:** `claude/project-thread-s52mis`, its own PR.

## What changed
- **The tracks:** `source/puzzle.mp3` and `source/nature.mp3` as seamless loops (tools/author_soundtrack.py), 2 min 23 s and 2 min 49 s. Hashes in ASSET-LEDGER, "Puzzle Challenge and Nature League music".
- **Every puzzle plays `puzzle`:** Last Man Standing, Pattern Recognition and Around The World. `start_puzzle` names it on the content (`content.music`), the lab hands it to the theme (`LeagueTheme.track`), and `track_key()` gives the track a run plays. A puzzle still borrows the House League's room, never its music. Practice and the tutorial keep the House track.
- **Preloaded on the loading screen:** on the Web, Puzzle Challenge's loading screen fetches `puzzle` first and lifts once it plays, with MUSIC-LOAD's rules (Play Now after 5 s or when it fails; a late track fades in). A puzzle fetches only that track.
- **Nature waits for its League:** `Soundtrack.TRACKS["league.nature"]` is mapped, versioned and served beside the page, but nothing asks for it until the League exists, as with Foundry's (LEAGUE-CHECKLIST §8's music line is done for Nature).
- **Web:** both are in `WEB_ONLY`, `VERSIONS`, `WEB_EXCLUDE` and the export filter. index.pck is 41.78 MB; the ten tracks beside it are 28.91 MB.

## Tests
- music_load_test: both tracks are fetched on the Web and match their versions; a puzzle is silent until its own track arrives, then plays it; without one a theme plays its League's.
- JLOAD: the puzzle's screen waits on a held fetch, lifts with the track playing, fetches nothing else, and Retry plays it at once with no screen.
- JPUZZLE, JPATTERN, JWORLD: each kind of puzzle plays the puzzle track; Practice after a puzzle plays the House track.
- The puzzle checks were seen failing without the change; Practice's is a guard.

## Not done / for the owner
- Judged by measurement (levels and the loop's joint), not by ear.
- Retry, Next and Restart start the track from its beginning, as a League's Restart does.
- Not tried on a phone. JW01 checks the fetch in a browser for the House League, not for a puzzle.
