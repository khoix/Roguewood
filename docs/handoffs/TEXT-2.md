# Agent task handoff: TEXT-2, the Larger Text setting (W21-4)

## Assignment
- **Objective** (owner, 2026-12-24): "improve accessibility for people who can't see the small text, but without ruining the game aesthetic", then "Make the new lettering and larger text part of an accessibility game setting you can toggle." The owner approved the previews on 2026-12-25 ("Yes, build it").
- **Owner:** Claude. **State:** DONE (implementation and checks). Not tried on a phone.

## What the player has
- **Game Settings, Larger Text**: one switch, in the Clubhouse's menu and in a run's. Off by default, kept between visits with the throw settings (`large_text`), and it takes effect at once, in the middle of a run too.
- **Off:** today's look exactly. The one difference is the switch's own row in Game Settings.
- **On:** no text under about 13 points on an iPhone (18 units upright, 19 sideways; today the smallest is 7.2 points upright and 5.4 sideways), and a clearer B and 7.

| Screen | With Larger Text |
|---|---|
| Cards | a taller paper plate and smaller art; name, hint and condition wrap whole; no rarity word (the hold view and the offer sheet have it) |
| Hand | upright, the four cards side by side, not overlapped |
| Header, upright | no boss badge: the rival's panel opens the rule on a tap, and the open rule closes on a tap |
| Shop | upright, two columns that scroll above the pinned actions; Inventory's Charms in rows of three |
| Hold view, offer sheet | sideways, the words beside the card |
| Sideways | a 1024 x 576 canvas instead of 1280 x 720, everything still on screen; on a 16:9 screen the score review takes the side panels' room |
| Tutorial | scrolls the shop to what each step names |

## How it works
- `UiTheme.large` (`house_ui_theme.gd`) is what screens read as they lay out: `floor_px()`, `drawn_px()` for text drawn by hand, `fit_px()` for a line with limited room, `pick(normal, big)`.
- `large_text.gd`, on the tree while the game runs, raises any label, button or rules text under the floor and keeps the size it was given, to put back when the setting goes off. **A new screen therefore gets the floor without asking**; it only has to have room. A screen that needs to lay itself out again answers `_large_text_changed()`.
- CardView sets its own sizes. The letters change inside the one shared font (`set_large`), with the same widths, from `PixelifySansClear.ttf` (`docs/art/ui/patch_letters.py`, run after any change to the font).

## Rule for new items (Nature)
Check each new card in both looks: `tools/capture_phone_tour.gd --large-text` (and `--landscape`) shows every screen with the setting on; `card_view_test` fails if a name, hint or condition does not show whole at the floor on a 150-unit card.

## Validation evidence
| Check | Result |
|---|---|
| JLARGE (new; headless and rendered): off by default; every visible text measured on 12 screens in both orientations, none under 12.8 points and none cut; off again in a run puts every size and place back; a restart keeps the setting | PASS; the smallest is 12.9 points sideways, 13.0 upright |
| `card_view_test`: every catalogue item's face with the setting on, and the face exactly as before with it off; both fonts cover every character the game uses | PASS |
| `qa.py unit`, `content` | PASS |
| Headless, setting off: J03, J05, J06, J11, JDATA, JUI53, JUI61, JUI86, JUI94, JABOUT, JLOAD, JPUZZLE, JPATTERN, JTUT, JWORLD, JENDLESS, J03C05, J03C13, J03C44 | PASS |
| Phone tour upright, off against main's | the 19 screens with no shuffled cards or offers on them are identical, apart from the Game Settings menu's new row; the rest differ by the deck and shop dealt |
| The journeys played with the setting forced on (a scratch copy, not in the repo), left-handed too | no script error; what fails is a test's own expectation of today's sizes (below) |

With the setting forced on these fail, by design: J11 (three goal columns on a wide page; two with larger text), J06 (12 units allowed between finger and Charm; the tile is larger), J03C05 (a toast 10 units over the ball's edge), JUI61 (margins of 2 to 6 units around the lane map), JTUT (the coach's card covers a row of the two-column shop; the boss step has no badge to frame).

## Limits
- **Not tried on a phone.** W21-20.
- Lettering inside pictures stays small: the captions in Talk the Talk's little diagrams (the words beside them say the same, and a tap opens the picture larger), the hall signs and the lane's own screen.
- On cards 140 units wide or less, a very long word shrinks a little below the floor rather than break: "Counterweight" shows at 17 units on the smallest upright shop card.
- Not looked for: whether the Web build can read the phone's own text size and turn the setting on by itself.

## Found on the way, in today's look, not changed
G25 to G27 in docs/AI-HANDOFF.md.
