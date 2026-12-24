# BINDER-GROUPS, the Binder loads its cards in groups (2026-12-24)

Owner, 2026-12-24: "For the Binder page, loading all cards is introducing latency. Need to load about 27 at a time (a multiple of however many fit in a row), then let the player scroll to the bottom to trigger loading the next group." Then, with a picture of the page's foot: "Also, remove this text at the bottom."

## What changed (`src/clubhouse/clubhouse.gd`)
- **Groups.** The Binder opens with about 27 cards in full rows: nine rows of three on a phone, four rows of seven at 1280x720. UI-90 had already deferred the pictures; the 242 cards themselves were the cost, about 3.5 ms each.
- **The next group** starts when the last card is within half a screen of the page's foot, and is built a row a frame. A window tall enough to show the whole first group gets the next one without a scroll.
- **Where it starts.** Opening the Binder or choosing a category starts at the top with the first group. A turned phone keeps as many cards as were scrolled to.
- `entry_button(id)` builds the page as far as that card, so journeys that ask for a card by name work as before.
- **The note under the cards is gone.** The page ends at its last card.
- **Kits:** a kit has no effect text, and its sheet showed a lone dash there. The line is left out.

## Measured (headless, cloud machine, phone layout, fresh Career)
| | Before | After |
|---|---|---|
| Cards built on opening | 242 | 27 |
| Building the page, opened again | 862 ms | 104 to 108 ms |
| Building the page, first time | 858 ms | 260 ms |

Not measured on a phone. The Trophies page, not changed here, takes about 800 ms on the same machine.

| Check | Result |
|---|---|
| J11 | New: 27 cards, nothing more on a small scroll, a row a frame at the foot, 54, then all 242; full rows at 1280x720; first group again on return; no note; no dash on a kit |
| J11, J11ART, headless and rendered | PASS |
| `unit`; the Salvage, Spectral, Foundry, Neon and Charm Binder journeys (JAVS1B to JAVS5B, JAVSP2B, JAVFO2B, JAVN1, JAVN5, JAVC03A to JAVC04C) | PASS |
| Captures at 720x1280 and 1280x720: top, middle, end, Kits, a kit's sheet | Looked at; full rows, centred, no note |
