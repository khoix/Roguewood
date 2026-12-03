# Agent task handoff — PERF-7, stalls just after releasing the ball

## Assignment
- **Objective** (owner, 2026-12-03, from a phone run of the Salvage League with the performance log on): "A few times, there was a long delay just after releasing the ball."
- **Owner:** Claude. Reviewer: the repository owner, by PR.
- **State:** DONE as instrumentation and a likely fix. **The cause is not confirmed** (see "Limitations").
- **Branch:** `claude/roguewood-build`, Wave 17.

## What the owner's log showed
| When | Frame | Where |
|---|---|---|
| 08:39:37 | 5,448 ms | rolling, roll 21 |
| 08:41:36 | 6,179 ms | rolling, roll 25 |
| 08:42:56 | 8,934 ms | rolling, roll 27 |
| 08:42:37 | 1,137 ms | intro, roll 27 |
| 08:38:31 | 882 ms | aim, roll 19 |

- Every stall had 1 to 2 ms of script time and under 1 ms of render time, and no named step.
- **What the log did not measure:**
  - physics steps;
  - input handling (the release itself);
  - the lane's 3D view, which renders in its own viewport (the log's "render" is the root's: the UI);
  - waiting on the GPU, including compiling a shader the first time it is drawn.

## What was tried natively
- **The real AV-S2 journey** (Ballast, True Rail, Gold Ball, Strongbox, Spread, Iron and Chain pins), rendered on Linux in the compatibility renderer, with every long frame logged with the game's state.
  - **No stall over 0.5 s just after release.** The longest frames in a roll were about 0.1 to 0.4 s, from the test's own checks and captures.
- **Every material variant drawn for the first time, logged by state.** None appeared for the first time at release: the lane, the pins, the balls and their overlays were all drawn by the first aim.
- **The engine's compile counters** report nothing in the compatibility renderer, so they cannot help here.
- So the stall is phone-specific (Safari's WebGL) or depends on a state the journey does not reach.

## What changed
- **The performance log** (src/platform/graphics.gd) now also reports for each long frame:
  - **physics:** from the first physics step's scripts to the frame's first `_process` call, which covers the steps and the engine's solve;
  - **lane render:** the lane's 3D view's render time (throw_lab.gd registers its viewport);
  - **two new named steps:** `release` (the throw's commit, in input handling, including the save) and `launch` (the ball entering the lane, in a physics step).
  - The log line reads, for example: `script 1 ms · render 0 ms · physics 5200 ms · lane render 3 ms · 40 draws`.
  - If the next stall shows none of these, what remains is waiting on the GPU, most likely a shader compile.
- **A likely cause removed:** the Salvage overlays (Ballast, True Rail, Strongbox, Title Weld), Spread's reach deck and Neon's lens overlay turned their glow on and off by enabling the material's emission.
  - Enabling emission changes the material's shader. On a phone's WebGL, a shader is compiled the first time it is drawn, and that can take seconds.
  - Their emission now stays enabled and the glow is switched by its energy (zero when off). They look the same.
  - The journeys that check the glow (JAVS1, JAVS2) now read the energy.

## Validation evidence
| Command | Outcome |
|---|---|
| Batch: `unit`, `content`, J02, J11 (both modes), JAVS1, JAVS2 | 7 of 7 PASS. |
| J11, PERF-7 check | A 270 ms stall in a physics step is logged as about 210 ms of physics (frames at a fixed rate), beside the lane render field. Made to fail on purpose once to prove it runs. |

## Limitations
- **Not reproduced.** Native Linux shows no such stall; the phone was not available. Whether the emission change fixes it is unknown.
- **Next step:** the owner plays a Salvage run on the phone with the log on and sends it.
  - If a stall shows physics time, the physics after the release is the cause.
  - If it shows lane render or nothing, it is the GPU: pre-drawing every lane material behind the match intro is the next fix.
