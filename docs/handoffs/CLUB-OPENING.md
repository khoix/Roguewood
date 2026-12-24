# Agent task handoff: CLUB-OPENING and TRACK-OPENINGS, tracks that keep their openings

## Assignment
- **Objective** (owner, 2026-12-24): "the very beginning of the clubhouse.MP3 is cut off. Not sure if there’s a way to fix that without impacting the loop effect."
- **Owner:** Claude. **State:** DONE.
- **Paths:** tools/author_soundtrack.py (`WHOLE_OPENING`), assets/audio/music/clubhouse.ogg, tests/league_house_test.gd.

## Cause
MUSIC-1's converter crossfades each track's last 2 s into its first 2 s and puts that crossfade at the end of the file. The loop is unbroken, but the first play starts 2 s into the song. On the Clubhouse's track that is the opening phrase.

## What changed
- **The start:** the track opens as the owner's MP3 does, with its first note at 0.055 s.
- **The loop:** the file ends at 133.053 s, fading over its last 0.06 s, just before the song's last chord (133.483 s). The opening's first note comes in that chord's place, a beat (0.375 s at 160 BPM) before it would land. The old crossfade laid the opening over the chord off the beat.
- **The owner on the loop point**, 2026-12-24: the first version let the chord ring for a bar; "the new loop point for the clubhouse MP3 should be around the 10 second mark in that clubhouse-new-loop-point audio file." Of two clips, at 10.5 s and 10.1 s: "The 10.1s is perfect."
- **Why not a loop offset:** keeping the crossfade and looping to 2 s would leave the old loop as it was, but only natively. In Godot 4.5.2's Web build a sample's loop begin is never used (`library_godot_audio.js`: `_restart` starts again from where `play()` did), so a browser would play the opening twice.

## Validation evidence
| Check | Result |
|---|---|
| `unit` | PASS, seen failing first: the track's first note at the start, and again after a quiet loop end |
| `content`, J01, J11, JLOAD | PASS |

## Not done / for the owner
- House, Neon, Royal, Spectral, Foundry, Nature, Championship and Awards still start 2 s in: the owner heard clips of all eleven and chose three (below).
- **Not tested:** on a phone. The owner approved the loop point from a preview clip.

## TRACK-OPENINGS: Salvage, the puzzles and the Endless Tour
- **Owner, 2026-12-24**, after a start clip and a loop clip of each of the other eleven tracks: "Let’s just fix Salvage, Puzzle, and Endless. Leave the rest as they are." No cut point was given, so the clips' loop points stand.
- **The start:** each opens 0.03 s before its first note. The MP3s have 0.11 to 0.2 s of silence there, which would be a gap in the loop.
- **The loop:** the beat was followed through each song, and the opening's first note comes back on a beat near the end: 161.864 s (Salvage), 147.09 s (puzzles) and 141.634 s (Endless) in the MP3s.
- **On the Web** the new `Soundtrack.VERSIONS` make a browser fetch the new files.
- **Checks:** `unit` PASS, its opening and loop checks seen failing first for all three; content, integration, JLOAD, JENDLESS, JPUZZLE, JPATTERN, JWORLD and J22L03 PASS. Not tested on a phone.
