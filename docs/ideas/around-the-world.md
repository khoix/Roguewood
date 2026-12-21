# Around The World

Astra's proposal (branch `astra53/roguewood`, 6f5cf49), kept as written. What shipped: [handoffs/ASTRA-WORLD.md](../handoffs/ASTRA-WORLD.md).

## Classic Puzzle Challenge

Leave them standing. Knock them down. Close the board.

Add **Around The World** to the existing Puzzle Challenge type selector. Anyone can play. Take a standard House Ball and ten wooden pins onto the practice lane. Keep familiar flick, keyboard and Assist controls. No cards to collect, Charms, shop, opponent, kit bonuses, lives, timer or Career rewards. The objective is to close the board in the fewest throws.

## One circuit

| Target | First roll on a full rack | Second roll |
| --- | --- | --- |
| 1–9 | Leave exactly the target number standing, in any positions | If too many remain, finish the leave on the same rack |
| 10 | Strike | None |
| 11–19 | Leave exactly 20 minus the target standing | Clear the remaining rack |
| 20 | Strike | None |
| Outer bull | Strike on a fresh rack | None |
| Inner bull | Strike again on the next fresh rack | None |

Read the settled pin count before offering a second ball. At 1–9 an exact count advances immediately. Too many standing, even after a gutter, gives one more ball. Too few standing or a missed second ball resets the rack. At 11–19 a wrong first leave resets the rack immediately. A failed conversion requires recreating the leave. Each miss costs the throws taken and preserves every completed number. There are unlimited retries. A miss on either bull sends the player to the outer bull. The strike at 20 never counts as a bull.

At 14 leave six pins, then clear those six with one ball. At 18, two neighboring pins and a 7–10 split both qualify. The first roll determines how hard the spare will be. At 9 and 11, knock over only one pin. Verify those edge shots on the physical lane before release.

## Presentation and pacing

- Use the existing Puzzle Challenge palette, type cards, hamburger menu and typography. Keep the lane clear while aiming. Show target, throw count and the current instruction. During conversion show the remaining count and preserve the actual leave.
- Draw a traditional dartboard with 20 at the top, then 1, 18, 4 and the other numbers clockwise. Highlight the active wedge in gold and completed numbers in teal. Close the two bull rings separately. Pair color with text and a marker. Give immediate feedback on misses, advances and a broken closing streak.
- Provide a readable board view, progress and restart controls. Autosave independently from League and Tour runs. Resume the same target, throw count and pending conversion. Retain the lowest completed throw count when restarting.
- A finish shows throws, medal and personal best with replay and exit choices. A perfect circuit takes 9 + 1 + 18 + 1 + 2 = **31 throws**. Celebrate **The Perfect 31**. Provisional awards are Bronze for completion, Silver at 125 or fewer, Gold at 85, Platinum at 60 and Diamond at 45.
- Offer an optional shared Top 10 for completed circuits on the existing Node host. Rank fewer throws first, keep League scores separate, and leave offline play fully functional. All players face the same fixed sequence. (Owner, 2026-12-21: this board comes with the League Top 10 in W20-17, not with the puzzle.)

## Build and acceptance

1. Implement a deterministic state machine. Test every target, wrong counts, missed conversions, gutters, both bulls, bests and a 31-throw finish.
2. Connect the type picker and existing lane. Prevent score or progression leakage into normal modes. Exercise a real leave, a spare and a strike. Save and reload between throws.
3. Verify touch and keyboard navigation, portrait and landscape layouts, and the result and replay flow. Check shared ranking, input validation and persistence.
4. Measure the difficulty of targets 9 and 11 and revisit medal thresholds after playtesting. Keep Daily, Reverse, Blitz, Sudden Death and Double Trouble as future variants. No wildcards or multipliers in Classic.
