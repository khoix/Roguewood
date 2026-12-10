# MUSIC-LOAD (W18-10): League tracks fetched on the Web; the League's loading screen

**Status:** DONE 2026-12-09 (Claude). Not yet tried on a phone.

## Owner's requests (2026-12-09)
- "I wasn't saying it to shorten the wait to play, I was saying it to decrease the size. Initial preload could just grab the clubhouse music, then maybe a thematic preload screen for each league to get that music."
- "And the league preload screen could be used to give the stage time to render as well before showing it."
- "Run it now in this wave."
- "Don't tell the player what you're preloading. But feel free to include thematic, quirky quotes or statements."

## What changed
| Piece | Where |
|---|---|
| Web pack keeps only `clubhouse.ogg`; the other six tracks are excluded | `tools/web_textures.py` WEB_EXCLUDE, `export_presets.cfg` |
| The six tracks copied beside the page as `music/<file>`; each version (SHA-256, 12 hex) checked | `tools/web_music.py` (run by `qa.py web` and `web-preview.yml`) |
| Fetched tracks: `fetched`, `resident`, `remote`, `from_bytes`, `web_path`, `VERSIONS`, `as_web` (tests) | `src/presentation/soundtrack.gd` |
| The fetch queue: urgent first, interrupting a background track; 4 MB read chunks | `src/platform/music_fetch.gd` |
| A theme is silent until its track arrives (no fallback loop); `track_arrived()` | `src/presentation/league_theme.gd` |
| The screen: room, trophy, the League's colours, ball and pin, quips (`LINES`), Play Now | `src/presentation/league_loading.gd` |
| Run start: fetch, show, lift, Play Now, late fade-in; `loading_log` | `src/bootstrap/bootstrap.gd` (`_start_run_music`, `_run_loading`, `_reveal`) |
| Music store in the worker (`Roguewood-music`, across deploys); the first worker claims the page | `tools/web_sw.py` |
| Browser status: `loading`, `music` | `src/platform/web_qa.gd` |
| Pack budget 60 → 45 MB | `tools/qa.py` |

**When the screen lifts:** three frames of the stage have been drawn behind it, the League's track is in, and 0.6 s of game time have passed. With the stage drawn, **Play Now** appears when the track has failed or after 5 s; the run then starts silent and the music fades in (2 s) when it arrives. A failed track is tried again at the next run start.

**Where it shows:** on the Web, for House, Neon, Salvage and Royal runs (Start Run, Continue, Retry). Not in the tutorial or practice: they fetch the House track and play it when it arrives. Natively only with `loading_always` (JLOAD), so the other journeys keep their timing.

## Measurements
- `index.pck` **40.13 MB** (40,128,376 bytes; was 57,648,988). The tracks beside it: 17.05 MB.
- JW01, headless SwiftShader: first House run, the screen lifted after 3.60 s with 53 frames drawn (the first fetch arrives over the network in the browser's stream chunks, read one per frame). Continue with the stored track: 0.66 s, 9 frames.

## Tests
- `tests/music_load_test.gd` (unit): versions match the files; a non-Ogg body is refused; a theme is silent until fetched, then plays the track; the queue order.
- JLOAD (`tests/league_loading_journey.gd`, headless and rendered): the screen waits 1.5 s on a held fetch, lifts with the track playing, input held until then; the background tracks; offline, Play Now waits for the player, starts silent, the late track fades in; rendered captures of all four Leagues' screens.
- JW01 (`qa.py web`): the screen, the real fetch, the reveal after drawn frames with the track playing, the Championship and Awards tracks, the worker's store; Continue's screen with the stored track.
- **Mutation:** lifting without the track (state check removed) fails JLOAD (four checks).

## Not done / for the owner
- Not tried on a phone. The proof is the next phone log: no long frame at the first aim.
- Boss lanes are not pre-warmed (PERF-8's first-boss shader compiles remain).
- A League's first visit downloads its track (about 3 MB) at the network's pace.
- League art loading on the same screen (PACK-B) is not started.

## W18-10a, LOAD-FIX (2026-12-10)
Owner's play notes: "League loading screen just sits at halfway and never moves. Also, give 10 seconds for each quote."
- `tools/web_sw.py` `musicTrack(event)`: the track goes to the game at once; its stored copy is written beside it (`event.waitUntil`). Before, the worker awaited `cache.put(clone)` first, which Safari can stall (a split stream held until its other branch is read).
- `bootstrap.gd` `_run_loading`: the track's half of the ball's roll is the larger of the bytes read (when the size is known) and a creep, `0.9 × (1 − e^(−t/6))`.
- `league_loading.gd`: `LINE_TIME` 10 s.
- Not reproduced on a phone here; the next phone check is the proof.

## W18-10b, WEB-POST (2026-12-10)
khoix.net answered 404 for `music/*.ogg`: the production host builds with its own exporter, which never ran the post-export steps. `tools/web_post.py <export dir>` now runs WEB-SW1, WEB-VER and MUSIC-LOAD and checks the result; `qa.py web` and web-preview.yml call it, and the host's exporter is to call it on its scratch folder before swapping it in. Files fetched beside `index.html` that Godot does not export: `version.json` and `music/*` only (the page's other fetches, `index.html` and `index.js`, are Godot's).

## W18-10c, WEB-UTF8 (2026-12-10)

The owner's host ran `web_post.py` from its exporter; its first build failed in `web_sw.py` because Python's default text encoding follows the locale (Latin-1 there) and Godot's worker holds UTF-8 bytes. The exporter now sets `PYTHONUTF8=1`, and every `read_text()`/`write_text()` in `tools/web_*.py` names `encoding="utf-8"`, so the scripts no longer depend on the caller. Reproduced and checked on a fresh export under an ASCII locale: before, UnicodeDecodeError (byte 0xe2); after, ready to serve. Production now serves the tracks (200, audio/ogg, matching hash) and a matching `version.json`.
