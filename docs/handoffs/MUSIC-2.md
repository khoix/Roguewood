# Agent task handoff — MUSIC-2 and MUSIC-3, the puzzle, Nature and Endless tracks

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
- **Web:** both are in `WEB_ONLY`, `VERSIONS`, `WEB_EXCLUDE` and the export filter. index.pck is 41.78 MB; the eleven tracks beside it are about 31.6 MB.

## MUSIC-3, the Endless Tour's track
- **Owner, 2026-12-22:** "Unlike any of the other music, only play this during the endless selection screen, and at half volume during the loading screens between legs, then fading it out and letting the league music play as it's playing now."
- **The selection screen:** the Tour's board from the Clubhouse (kits, or Resume and Abandon) and the first route board after it, at full volume. A locked Tour's details keep the Clubhouse's music.
- **Loading screens:** half volume on every leg's, the first and a resumed one included. The League's track is held silent under it, then starts from its beginning as the screen lifts, rising over 1.5 s while Endless fades out.
- **Stops within a leg** (owner, 2026-12-22: "play endless at half volume during route choice and during the pit stop"): half volume at the Pit Stop, its rack page included, and at the route choice after a Checkpoint. MUSIC-4 (owner, 2026-12-22: "I want endless.mp3 also playing in the shop"): and in the shop after it, at the same half, so it runs unbroken from the route choice through the next leg's loading screen. A League run's shop keeps its League's track. The League's track fades down (0.4 s) and rises again from where it is (1.5 s) in the next match. Continue, which skips the Pit Stop, keeps the League's track.
- **The owner on the loop points** of all three tracks, 2026-12-22: "those tracks sound fine."
- **On the Web:** fetched in the background once an open Tour's card is on show, first when its board opens. Until it arrives the Clubhouse's music plays on. If it is not here, a leg's screen plays the League's track as before.
- **Natively** a leg has no loading screen, so Endless goes straight from the board into the same hand-over.
- **Where:** `bootstrap.gd` (`_endless_target`, `_mix_endless`, `_tour_stop`, `_yield_league`, `_hand_over_to_league`), `presentation_audio.gd` (`raise_music`, `fade_to`; the newest fade replaces an older one).

## TOUR-SETTINGS, settings changed in a Tour last
Found while building MUSIC-3; the owner asked for the fix (2026-12-22). `_begin_attempt` gave each Tour leg a copy of the settings, so a change made on the run's Sound & Effects or Throw Settings page was lost at the next leg, on resuming, and in the Clubhouse, and was never saved. The copy guarded two test-fixture switches (`practice`, `equipment`), which are session-only and which a Tour sets itself. A leg now shares the player's settings, as a League run does. JENDLESS changes Music, Mute and Reduced Flash at the Pit Stop and finds them after a resume and in leg 2.

## Tests
- music_load_test: both tracks are fetched on the Web and match their versions; a puzzle is silent until its own track arrives, then plays it; without one a theme plays its League's.
- JLOAD: the puzzle's screen waits on a held fetch, lifts with the track playing, fetches nothing else, and Retry plays it at once with no screen.
- JPUZZLE, JPATTERN, JWORLD: each kind of puzzle plays the puzzle track; Practice after a puzzle plays the House track.
- JLOAD, the Tour: a locked Tour, the wait for the track, both boards without a break, legs 1 and 2 (half on the screen, the League's silent, the hand-over, then the League's alone), leaving a leg and leaving the board. JENDLESS: the same natively, with no loading screen, and the stops: the Pit Stop (also resumed, with its rack open and with the Music slider at half), Continue past it, the route choice and the shop after it.
- The puzzle and Endless checks were seen failing without the change; Practice's is a guard.

## Not done / for the owner
- Retry, Next and Restart start the track from its beginning, as a League's Restart does.
- Not tried on a phone. JW01 checks the fetch in a browser for the House League, not for a puzzle.
