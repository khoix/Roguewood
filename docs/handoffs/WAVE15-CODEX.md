# Wave 15 Codex — partial delivery index

Wave IN_PROGRESS, not closed. Timed sessions on 2026-11-30; latest session
18:10:30–18:20:30 UTC (ten-minute limit).

| Item | Status | Handoff |
|---|---|---|
| E21-R08 Miser Moll | DONE, pushed `10c658f` | [E21-R08.md](E21-R08.md) |
| E21-R09 Grimewell | DONE | [E21-R09.md](E21-R09.md) |
| E21-R10 Scrapjack and champion | DONE, pushed `8100280` | [E21-R10.md](E21-R10.md) |
| E22-L03-ART rooms/Championship/trophy | IN_PROGRESS | [E22-L03-ART.md](E22-L03-ART.md) |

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

Read E22-L03-ART.md first. Resolve the room-preview visual discrepancy and review
all nine stages, then finish painted-art delivery and hand the production hooks
to Claude. Fetch/merge coordinator advances with a merge commit. E21-R10 is DONE;
its native reaction/intro/defeat review and validation passed. No Wave 16 work.
Next effort: Medium–High for E22-L03-ART.

Additional owner review:
- artifacts/e21-r10/contact/rendered/{normal,reduced,champion_normal,champion_reduced}.png
- Native evidence/status and exact remaining work in E21-R10.md.

- artifacts/e22-l03-art/rooms/rendered/salvage_d{1..8,8c}_{portrait,landscape}.png (preview investigation pending).
- artifacts/e22-l03-art/trophy/rendered/{normal,reduced}.png.
