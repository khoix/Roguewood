# Agent task handoff — AV-FO3 (Foundry items' effects and sounds)

## Assignment
- **Objective:** Wave 20, W20-16 (LEAGUE-CHECKLIST §11), as AV-SP3 was for Spectral: activations and sounds for Foundry's 36 items, with Reduced Motion; `effects_audio` set; journeys in the real game.
- **Owner:** Claude. **Reviewer:** the repository owner, by PR.
- **State:** DONE (2026-12-23). How the sounds and cues feel on a phone is the owner's check of the whole League (W20-18). JAVFO3A–D run again with pack 2's art in W20-15 (G9).
- **Branch:** `claude/roguewood-wave20`.

## What changed
- **`src/presentation/foundry_events.gd` (new):** a read-only projection of the Foundry items' resolver events. Three lists place all 36 items, each once: 22 scored (`IDS`), 10 on the lane (`PHYSICAL`), 4 when played or in the shop (`ELSEWHERE`).
  - A payment cues its own item, by effect index or Charm slot. A repeat of a pin is cued by what repeated it, not again by the pin.
  - A cost is cued as `lost`: Molten Core's ×0.5, the Safety Valve's, Overtime Shift's and the Shrapnel Coat's −1 Mult, Momentum's −20 Value, Redline's ×0.5.
  - Hot Iron's overheat is an explained zero ("OVERHEAT").
  - The Rivet's pull, the Safety Valve's floor ("BANKS 200") and the Boiler Pin's store ("+40 STORED") have their own captions.
  - Each cue carries its counted spots for the score rack's rings: the pins a blast felled, the pins the ball hit itself, the heavy or light pins on the rack, the Rivet's pair.
  - `blast_owner` names whose a blast is: the Spark Ball, the Shrapnel Coat, the Fuse Pin, the Powder Keg or Chain Reaction.
- **`src/presentation/foundry_lane.gd` (new):** the cues while the ball rolls, each once a roll or once a blast: the thrown weight, the split, the Flux Coat's hold, each blast, the Detonator's first relayed pin. It draws on the lane:
  - each blast's ring at its real radius, the Detonator's sparks, the split ball's trails, the Flux Coat's skid;
  - a hard hat on each braced pin from the card's play until the ball reaches it, the Powder Keg's lit fuse, the Rivet's strap.
  - Cues that show together take the nearest free place under the header, so a chain of blasts can be read.
- **`src/presentation/foundry_glyph.gd` (new):** the motifs and captions (docs/art/ASSET-LEDGER.md, "W20-16"). Costs in cold steel. Captions have a dark edge, to read over pale pins.
- **`src/presentation/foundry_shop.gd` (new):** the Smelter ("Common Flat Bonus in, uncommon Workshop out") and the Pattern Shop ("Another Ruby Pin from the same mould: $4"), read from what happened, one at a time, after the Royal and Spectral rows. A restored shop sets its baseline first, so nothing replays.
- **`src/presentation/ability_director.gd`:** Foundry's cues replace the generic ones for these items. A cost makes no sound, as Crown's explained zero already did. Hairline Crack's draw is cued as "CRACKED" (it was cued as a Glass Pin's break).
- **`src/presentation/tactical_art.gd`:** the Powder Keg, Quench, the Hard Hat and Blowdown carry their captions as they are played.
- **`src/simulation/lane_world.gd`:** three facts for the cues, never in a report: `held` (where the Flux Coat held), a blast's `radius`, `braced(position)`. The physics digest is unchanged.
- **`tools/author_foundry_audio.py` (new):** 36 original foley sounds, the activation styles, the catalogue's `activation` and `sound` slots and `effects_audio` true.

## Calls made
- **Costs are shown without a sound.** A sound means something paid.
- **The Detonator Pin sounds once a roll,** at the first pin it topples; every pin it topples has its spark.
- **The split line is not previewed while aiming:** the ball splits at the lane's own arrows, which already mark it.
- **Looks that need art wait for W20-15:** Hot Iron's glow, the Wrecking Ball and the Cannonball in play.

## Validation evidence
| Check | Result |
|---|---|
| `import`, `unit`, `content`, `integration`, `physics` | PASS; physics digest `75d1a3c0…` unchanged. `foundry_events_test` (new) resolves every scored item in a frame where it pays and checks its cue, caption and counted spots, six costs, thirteen quiet frames, the overheat, a repeat cued once, whose each blast is, and where cues stand on the lane. Three new physics checks for `held`. |
| JAVFO3A–D headless and rendered (new; on J03C44–C47's runs) | PASS. Every Foundry cue on the score is checked against its event, every lane cue against the roll's report (its blasts in order, its split, the thrown mass, the pin the Detonator toppled). Every cue plays its sound or was skipped; a cost never does. The Smelter and the Pattern Shop cue once each. One roll is played in landscape. |
| Coverage | All 36 items cue in the four runs. |
| J03C41, J03C43–C47, JAVSP3A, JAVR4A, J22L06 | PASS |
| Mutation | Twenty-four caught, all restored: the Rivet's pair dropped, a chained blast given to the ball, costs not marked, the overheat not cued, cues allowed to overlap, the keg before the Fuse Pin, a repeat cued by the pin, a zero cued, the Shrapnel Coat's cost unlisted (`unit`); a hold noted without a coat or on a lane that would not ride (`physics`); the hats only while rolling, the Smelter's cue replayed, the keg's blast uncued, Quench without a caption, a cost that sounds, a ring with no radius, Reduced Motion ignored on the lane, the projection left out, the Detonator cueing the ball's own hits, a wrong thrown mass, Hairline Crack cued as a Glass Pin, holds missed after the first of a roll or the first roll (JAVFO3A–D). Four survived at first; each got its check. |

- **Captures viewed:** every cue in portrait; a blast and the Pattern Shop's cue in landscape; the hard hats and the fuse at a phone's size.
- **Not verified here:** how the sounds and cues feel on a phone (W20-18); Claude cannot listen, so the sounds are checked by level only (RMS −28.4 to −18.9 dBFS, mean −23.3; Spectral's mean −23.1).
- **Known limits:** 27 items have no icon in their cue until W20-15. From the far camera (Reduced Motion) the hats, fuse and strap are a few pixels tall. A restart mid-roll re-simulates the launch and cues it again.

CI: JAVFO3A–D in "Foundry items' effects and sounds (AV-FO3)" (art shard).
