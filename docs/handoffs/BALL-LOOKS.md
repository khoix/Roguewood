# Agent task handoff — BALL-LOOKS, the Spark, Splitter and Ghost Balls on the lane

## Assignment
- **Objective** (owner, 2026-12-24, with a screenshot of an armed Spark Ball): "Also, I see no in-game skin for the Spark ball."
- **Owner:** Claude. Reviewer: the repository owner, by PR. **State:** DONE.
- **Branch:** `claude/project-thread-bxwekk`.

## Cause
`ItemAssets.dress_ball` puts a ball's `in_play` art on the ball's own mesh, so that art must be a material. E17-D01 made its balls as scenes (`assets/items/d01/in_play.ball.*.tscn`), which suited its preview only. The cast to a material gave null, and the function returned without a word: the plain ball stayed. Gold was given a material when Salvage landed; Spark, Splitter and Ghost never were. No test asked, because Foundry's and Spectral's art tests left those three out.

## What changed
- **Three looks, in code, from the card art:** Spark (petrol enamel, copper forks, a star of ivory shards round the grip and behind) and Splitter (cream, a dark seam in brass rails, arrows away from it) in `foundry_identity.gdshader`; Ghost (dithered mist, cream ribbons edged in brass, dark hollows) in `spectral_identity.gdshader`. All still; the finger holes and roll spots are the lane's own. The look goes with the ball, on every lane.
- **The catalogue's `in_play` slots** of the three point at them. Rules and physics are untouched.
- **`tests/ball_look_test.gd`** (in `unit`): every catalogue ball changes the plain ball to a look no other ball wears. It failed for exactly these three before the change.
- **J22L06ART and J22L05ART** arm the three from the hand; new captures foundry_in_play_spark, foundry_in_play_splitter, foundry_spark_armed, spectral_in_play_ghost.

## Known limits
- **Not tested:** a real phone.
- The Ghost Ball is solid to look at while it passes through its first pin; its effect cue shows the phasing.
- E17-D01's scenes for these balls stay in the repository, unused, as Gold's does.
