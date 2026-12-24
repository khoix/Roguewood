# Agent task handoff: CLUB-OPENING, the Clubhouse track keeps its opening

## Assignment
- **Objective** (owner, 2026-12-24): "the very beginning of the clubhouse.MP3 is cut off. Not sure if there’s a way to fix that without impacting the loop effect."
- **Owner:** Claude. **State:** DONE.
- **Paths:** tools/author_soundtrack.py (`WHOLE_OPENING`), assets/audio/music/clubhouse.ogg, tests/league_house_test.gd.

## Cause
MUSIC-1's converter crossfades each track's last 2 s into its first 2 s and puts that crossfade at the end of the file. The loop is unbroken, but the first play starts 2 s into the song. On the Clubhouse's track that is the opening phrase.

## What changed
- **The start:** the track opens as the owner's MP3 does, with its first note at 0.055 s.
- **The loop:** the song's last chord lands at 133.483 s and rings. The file ends at 134.928 s, the ring fading over its last 0.3 s, so the opening's first note comes one bar (1.5 s at 160 BPM) after the chord. The old crossfade laid the opening over that chord off the beat.
- **Why not a loop offset:** keeping the crossfade and looping to 2 s would leave the old loop as it was, but only natively. In Godot 4.5.2's Web build a sample's loop begin is never used (`library_godot_audio.js`: `_restart` starts again from where `play()` did), so a browser would play the opening twice.

## Validation evidence
| Check | Result |
|---|---|
| `unit` | PASS, seen failing first: the track's first note at the start, and again after a quiet loop end |
| `content`, J01, J11, JLOAD | PASS |

## Not done / for the owner
- The other tracks have the same 2 s missing from their first play. They are unchanged.
- **Not tested:** on a phone. The owner is to judge the new loop point by ear.
