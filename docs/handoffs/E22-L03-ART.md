# E22-L03-ART — Salvage painted rooms and trophy

Status: DONE (Codex's painted-art scope), 2026-11-30. Production League binding
remains Claude's E22-L03 work; this does not mark the League live or Wave 15 closed.
Session timer: 22:12:39 UTC, hard stop 22:22:39 UTC. Coordinator df665a1 merged
with merge commit 62e0494 before validation. Art sources landed in 6ec34cb;
E21-R10 was completed at 8100280f6def82eb37bf44f7c630895de930df11.

## Delivery

- assets/leagues/salvage/source.environment.png: original nine-room painted atlas.
- backdrop.league.salvage.division_01 through division_08 and championship:
  nine AtlasTextures in that directory, reading-order regions from the atlas.
- assets/clubhouse/trophy.salvage.png: transparent gear/pin/wrench League trophy,
  resolved by the existing Clubhouse filename convention.

The 1254-square atlas has nine 418-square cells, each inset 3px to a 412-square
region. Display exactly as House/Neon: a 9x6m quad at (0,3,-21), nearest sampling.
Architecture progresses from office/workshops through engines/control room to
restored-metal galleries and a crowned Championship wall. Dark lower centres
keep the pin rack readable. No baked text, foreground lane, floor, canopy or
freestanding columns. Native signage belongs in the production scene.
Brief/prompt/provenance: ../art/briefs/E22-L03-ART.md and ../art/ASSET-LEDGER.md.
The generated PNGs are intact; no source pixels were changed this session.

## Resolved preview discrepancy; production action for Claude

The previous checkpoint's purple centre was NOT a wrong atlas import. The E11
fallback mural is still attached by src/presentation/live_dressing.gd:
_mural() creates a 4.5x2.7m quad using assets/art_direction/lane.png, and
dress_static() places it at Lane.world(0,20.5,2.0), in front of the League's
9x6m wall at z=-21. Detaching the House environment cannot remove that lane child.
Continuous rendering reproduced it, excluding capture-only scheduling as the cause.

J22L03PAINT now hides exactly that legacy visual in its stand-in fixture. The
real Salvage alley remains standing. All eighteen captures check that hiding the
painted wall changes visible pixels; an additional paired capture restores the
legacy mural and asserts the overlap is visible. No production code was changed.

**Claude action:** suppress the fallback mural when a League environment is
present (including after each new roll), retaining an unthemed fallback if needed.
This affects House/Neon too. Update the fixture's exact-one-mural expectation
when the production fix lands, and rerun JUIA8 plus the painted room journey.
Reproduction: compare rooms/rendered/legacy_mural_overlap.png with
rooms/rendered/salvage_d1_landscape.png (paths rooted below).

## Validation and visual review

Pinned Godot 4.5.2, Compatibility renderer, existing DISPLAY=:0 and discovered
XAUTHORITY /dev/shm/codex-orbit-desktop/runtime-rzvbzH/Xauthority. Writable XDG
paths and binary setup are documented in E21-R08.md; access controls unchanged.

PASS on merged branch: unit, content, J22L03PAINT headless/rendered,
J22L03TROPHY headless/rendered; web_textures.py (zero imports changed), its
--check, and git diff --check. Final room fixture rerun headless/rendered after
adding the paired overlap diagnostic. CI entries remain in the art shard.

Visually inspected all nine rooms at 540x960 and 1280x720 with the Salvage alley,
and both trophy contacts at 180/64px. Rooms close the T, distinct wall details
remain visible between the columns, and the rack stays separate from the room
picture. The HUD naturally covers the upper wall; source atlas review also
confirms the full room designs. Trophy silhouette/crown/base stay complete.
The static trophy is identical in its normal/reduced contacts; room journey
retains ambient, reduced-motion, collision and pin-deck clearance checks.

Local ignored captures (never committed):
- artifacts/e22-l03-art/rooms/rendered/salvage_d{1..8,8c}_{portrait,landscape}.png
- artifacts/e22-l03-art/rooms/rendered/legacy_mural_overlap.png
- artifacts/e22-l03-art/trophy/rendered/{normal,reduced}.png
The HUD is a House stand-in, so its League/rival text is not Salvage evidence.
No physical-phone trial, live-League traversal or Web export claimed.

## Integration checklist / exact next step

Codex's Wave 15 painted claims are complete. Coordinator next:
1. Integrate this branch, fix the legacy-mural overlap above, and add production
   environment scenes/native signage plus manifest stage bindings for the nine
   backdrop.league.salvage IDs. Division 8 plus championship=true uses the ninth
   resource. The preview's shader demonstrates the existing atlas-region contract.
2. Bind trophy.salvage as the League reward; all four Salvage portraits/plaques
   are already delivered under E21-R08/R09/R10.
3. Follow UI-A8-S/UI-A9-S for deck, flank, celebrations, stings and music hooks.
   These entries and all code-drawn art remain Claude's.
4. Remove source.environment.png from WEB_EXCLUDE when actually loaded; remove
   the other staged Salvage exclusions as their integration handoffs require.
   PACK-A is applied. The earlier checkpoint raised the Web budget 55→60 MB,
   reserving 5 MB for this League. Measure the actual exported package when bound;
   the reserve is not an exported-size result.
5. Rerun the affected live journeys headless/rendered and the Web check after
   binding. Any resulting painted-art corrections can resume at Medium–High
   effort. No next Wave 15 Codex item remains; do not begin unclaimed Wave 16 art.
