# Wave 15 Codex — partial delivery index

Wave IN_PROGRESS, not closed. Timed sessions on 2026-11-30; latest session
17:00:13–17:10:13 UTC (ten-minute limit).

| Item | Status | Handoff |
|---|---|---|
| E21-R08 Miser Moll | DONE, pushed `10c658f` | [E21-R08.md](E21-R08.md) |
| E21-R09 Grimewell | DONE | [E21-R09.md](E21-R09.md) |
| E21-R10 Scrapjack and champion | IN_PROGRESS | [E21-R10.md](E21-R10.md) |
| E22-L03-ART rooms/Championship/trophy | NOT_STARTED | After rivals |

## Owner capture review (local ignored files)

- `artifacts/e21-r08/contact/rendered/{normal,reduced}.png`: all six Moll moods
  at 180/72px and the purse/key plaque at 180/64px.
- `artifacts/e21-r08/native/rendered/miser_moll_{intro,landscape,normal,reduced,reaction,defeated}.png`.
- `artifacts/e21-r09/contact/rendered/{normal,reduced}.png`: all six Grimewell
  moods and the dirty-pin plaque at the same sizes.
- `artifacts/e21-r09/native/rendered/grimewell_{intro,landscape,normal,reduced,reaction,defeated}.png`.
- Both native folders retain c20_frugal_house/c20_dull_pins/c20_champion captures
  and all three encounters' inherited independent scoring checks.

No screenshots committed. Rendered testing is working: see E21-R08 for the
pinned Godot binary, writable XDG setup and existing display's XAUTHORITY.
The previous session's X11 blocker is resolved without changing access control.

## Exact resume

Read E21-R10.md first: four painted assets and contact/native journeys are added,
but final native validation and non-defeat reaction coverage must be completed
before marking DONE. Fetch both branches and merge coordinator advances with a
merge commit. Then E22-L03-ART rooms and trophy (Medium–High), viewed with the
Salvage alley standing; UI-A8-S code-drawn theme is now merged. No Wave 16 work.

Additional owner review:
- artifacts/e21-r10/contact/rendered/{normal,reduced,champion_normal,champion_reduced}.png
- Native evidence/status and exact remaining work in E21-R10.md.
