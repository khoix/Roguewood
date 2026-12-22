# Around The World · Classic

Ported to main from branch `astra53/roguewood` (ce1a4dd, ddd8254, 2f44d25) · [Astra's proposal](../ideas/around-the-world.md)

## Play

Pick **Puzzle Challenge → Around The World**. It is a separate challenge on the practice lane, with a House Ball and ten wooden pins: no cards, Charms, shop, rival or Career rewards. Use the normal hamburger to restart or go back to Puzzle Select.

## Rules and save

- **No roll cap (owner's play notes, 2026-12-21: "No roll cap. Just reset the rack when the player goes over. That way Target 12 also gets what it needs to make it viable, which is more than 2 rolls."):** at 1–9 the player rolls on the same rack until exactly the target stands; knocking down too many resets the rack. At 11–19 the leave (20 minus the target) works the same way, and the exact leave is then cleared with **one roll**; a miss re-racks (owner, 2026-12-21: "For Around the World, for 11-19, you should only get one roll for the spare conversion. Failure means re-rack."). A saved trace replays by this rule. 10, 20 and the bulls stay strikes, one ball on a fresh rack (Claude's reading: the note is about leaves). The strike at 20 is not a bull. A miss on either bull sends the player back to the outer bull. Every throw counts.
- The rules replay one standing count per throw (`0`–`9`, `A` for ten). The file `around-world-v2.dat` in the save directory holds that trace, the rack of a carried roll and the personal best. A restart keeps the best. The file is separate from the Career and its export.
- The picker tile and the rules page show the dartboard, the best (a pill on the rules page, owner 2026-12-22) and a Resume line. The rules page shows no "no roll cap" notice (owner, 2026-12-21: "The “no roll cap” notice can be removed."); its rule list says it, and the best shows below once there is one. In portrait the space above the rules (from the board's rim) equals the space below them (to the footer's band), owner 2026-12-21; JWORLD measures it. In play the dartboard sits in the hand area and the lane-end sign names the target; the bowling score slip, strike banners and the second-roll preview stay out of this mode. The finish sheet shows throws, best, longest streak and bull tries. **Owner, 2026-12-21 ("Please make sure all such buttons in the puzzle challenges are standardized"):** the rules page's Back and Play use Puzzle Challenge's shared footer, and the finish's Play Again and Return sit on the bottom action row in equal halves, as Retry and Next after a puzzle try. **Owner, 2026-12-22 play notes:** the finish's dart stays in the bull (it no longer fades); "Puzzle Select" on the finish reads "Return"; a closed board starts over when the menu opens (`restart()` keeps the best), so the rules page after a win reads Play on a fresh board, never View Results.
- **A dart for each cleared target (owner, 2026-12-21: "Maybe animate a dart hitting the dart board, including the sound, when the player achieves the target."):** as the next aim starts, a dart flies into the number just cleared on the in-play board, wobbles and fades (about 1.7 s); the closing bull lands on the finish sheet's board. Its sound, `assets/audio/world_dart.wav`, is procedural (`python3 tools/author_world_sounds.py`): a whoosh, then the hit at 0.24 s, where the flight lands. Reduced motion shows the dart planted, with the sound.
- Medals are provisional: The Perfect 31, Diamond 45, Platinum 60, Gold 85, Silver 125, Bronze for any finish.

## Port to main (ASTRA-WORLD, 2026-12-21)

- **Taken:** `src/rules/around_world.gd`, `src/presentation/world_board.gd`, the Puzzle Challenge type tile and rules page (`puzzle_menu.gd`), its paths in `bootstrap.gd` and `throw_lab.gd`, `world_test`, JWORLD.
- **Left out (owner, 2026-12-21: "Top 10 later, with W20-17"):** the online board (`world_scores.gd`, the `/api/scores/world` table in `server/` and its Node tests). It comes with the League Top 10 and the score server in W20-17. Play is fully offline.
- **Changed in the port:** the save no longer carries `legacyThrows`. It only existed to migrate saves made on Astra's branch before the second roll at 1–9; main never had such saves. A file from that branch is ignored and the circuit starts fresh. The picker now has three type tiles (Last Man Standing, Pattern Recognition, Around The World), and `chosen` carries an empty rack for it, as on main.
- **The gutter rule:** JWORLD always plays Astra's target 8 corner case (a nine-pin leave, then a second ball along the left edge that takes out the 7 pin), with a gutter ball between them as a third roll on the same rack, so it closes the board in 33 throws. That ball stays on the lane under either gutter line; the whole-ball evidence is physics_test's `_whole_ball` (ASTRA-GUTTER).
- Version 1 (`around-world-v1.dat`, the two-roll rule of #171) gives the new file only its best.
- `world_test` covers every target, carried racks with no roll cap, going over, the one-roll spare, wrong counts, both bulls, the best, a 31-throw circuit, a restored pending spare and a corrupt save.

## Open

The medal thresholds await playtests. Leaves at 9 and 11 need measured phone play: a nine-pin leave worked at +0.30 position, +1° aim and 70% power with a straight ball; eight standing needed −0.48, +2.25° and 60%. Typical completion times are not measured yet. Daily, Reverse, Blitz, Sudden Death and Double Trouble stay future variants.
