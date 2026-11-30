# E22-L03-ART — painted Salvage checkpoint

Status: IN_PROGRESS, 2026-11-30 timed session 18:10:30–18:20:30 UTC.
E21-R10 is DONE and pushed at 8100280f6def82eb37bf44f7c630895de930df11.

## Delivered so far

Original nine-room painted atlas, nine AtlasTexture regions (Divisions 01–08,
Championship) and transparent trophy.salvage. Brief/provenance:
../art/briefs/E22-L03-ART.md and ../art/ASSET-LEDGER.md. Generated PNGs are intact.
The trophy is complete and readable at native 180/64px sizes; normal capture
visually inspected. Atlas source itself inspected: all nine rooms distinct.

J22L03PAINT uses the native House stand-in and Salvage's actual alley, deck and
flank, with test-only 9x6m room quad centred at (0,3,-21). Production unchanged.
J22L03TROPHY uses the real Clubhouse slot resolver. Both added to the art CI shard.
PACK-A applied. Source atlas WEB_EXCLUDE until actually bound. Web budget raised
55 to 60 MB reserving 5 MB for Salvage; no Web export/size measurement claimed.

## Evidence and unresolved visual check

PASS: unit, content, J22L03PAINT and J22L03TROPHY headless and rendered;
web_textures.py --check and git diff --check. Room rendered rerun after detaching
House environment also PASS. All automated assertions pass, but visual acceptance
is NOT complete: D1 portrait and D5 landscape appear to retain the old ornate
purple-centred wall. Removing the House environment did not visibly resolve it.
Do not equate the room-distinct assertion (which also sees changing alley props)
with proof that the painted atlas is displayed. Investigate preview/world setup
and rendering; add a direct wall-visibility/pixel-difference assertion.
Final detach-only test change has rendered validation; rerun headless on resume.

Captures (local, ignored):
- artifacts/e22-l03-art/rooms/rendered/salvage_d{1..8,8c}_{portrait,landscape}.png
- artifacts/e22-l03-art/trophy/rendered/{normal,reduced}.png
No screenshots committed. Use pinned Godot/display setup in E21-R08.md.

## Exact resume / coordinator hooks

1. Fetch/merge coordinator advances, inspect current room preview, resolve why
   the displayed central wall does not match the selected new atlas region.
   Review all nine rooms in both orientations with the alley standing.
2. Rerun affected headless/rendered journeys and content after any fix; update
   this handoff and Wave15 index, then push and verify remote/clean tree.
3. Claude: bind backdrop.league.salvage.division_01..08 and championship in the
   production room scenes/stages; native signage and environment scene hooks
   are still needed. The atlas resources map into the same 9x6m wall as Neon.
   Bind trophy.salvage reward. Remove source.environment.png from WEB_EXCLUDE
   when loaded, measure Web package against provisional 60 MB budget, and follow
   UI-A8-S/UI-A9-S for existing deck/flank/celebrations/music hooks.
4. No Wave16 item art. Next effort Medium–High. Do not mark room delivery DONE
   until the visual discrepancy is resolved; no owner approval gate is implied.
