# Wave 15 Codex — painted-art delivery index

Codex's Wave 15 painted-art claims are DONE. The coordinator's wave remains open;
production League integration is separate. Latest timed session 2026-11-30,
22:12:39–22:22:39 UTC (ten-minute limit). Coordinator df665a1 merged at 62e0494.

| Item | Status | Handoff |
|---|---|---|
| E21-R08 Miser Moll | DONE, pushed `10c658f` | [E21-R08.md](E21-R08.md) |
| E21-R09 Grimewell | DONE | [E21-R09.md](E21-R09.md) |
| E21-R10 Scrapjack and champion | DONE, pushed `8100280` | [E21-R10.md](E21-R10.md) |
| E22-L03-ART rooms/Championship/trophy | DONE (painted scope) | [E22-L03-ART.md](E22-L03-ART.md) |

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

Codex's claims are complete. Claude integrates this branch, suppresses the legacy
E11 mural that obscures League room pictures, and binds the Salvage room/signage,
trophy and existing code-drawn theme hooks. Exact checklist and reproduction:
[E22-L03-ART.md](E22-L03-ART.md). No Wave 16 work is authorized here. If live
integration exposes a painted-art issue, resume its correction at Medium–High.

Latest validation: unit/content and J22L03PAINT/J22L03TROPHY headless/rendered PASS;
all eighteen room views and both trophy contacts inspected. PACK-A check PASS.
No Web-export size or physical-device result claimed.

Additional owner review:
- artifacts/e21-r10/contact/rendered/{normal,reduced,champion_normal,champion_reduced}.png
- Native evidence/status and exact remaining work in E21-R10.md.

- artifacts/e22-l03-art/rooms/rendered/salvage_d{1..8,8c}_{portrait,landscape}.png (all eighteen reviewed with the legacy mural hidden in the test fixture).
- artifacts/e22-l03-art/trophy/rendered/{normal,reduced}.png.

- artifacts/e22-l03-art/rooms/rendered/legacy_mural_overlap.png: diagnostic of the production overlap Claude must fix.
