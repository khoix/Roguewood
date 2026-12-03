# AV-S2 — Salvage opening-pool item art

Status: IN_PROGRESS. Session started 2026-12-01 23:53:45 UTC, ten-minute limit
through 2026-12-02 00:03:45 UTC. Coordinator 61739d5 already merged by f6abff7.

## Before authoring

IDs: ball.gold, pin.iron, ball_mod.ballast, ball_mod.true_rail, pin_mod.spread,
pin_mod.strongbox (E17-D19, Gold Ball from D01; E18-C24).
Required slots: icon, card, rarity_treatment, activation, sound, reduced_motion;
ball/pin also in_play. Applicable modification overlays are scoped to art.
This checkpoint begins five new painted identities; inspect/reuse Gold Ball's
existing D01 art and provenance. Do not replace sound/effects or completion flags
until each is implemented and verified. Catalogue edits only asset slots/flags.

Provenance: original OpenAI-generated painted pixel art, matching the existing
AV-S1 steel/rivets/rust/sodium palette. No external donor art or recordings.
Retain the generated PNG intact with hash; use AtlasTexture regions, no pixel
cleanup/resampling. Existing Gold Ball provenance remains D01's source record.
OpenAI service terms apply; no exclusive copyright claim.

Identity plan: Iron Pin, charcoal steel/rivet bowling pin; Ballast, bolted weight
collar; True Rail, straight rail guide hardware; Spread, paired pin collars joined
by one copper brace; Strongbox, small heavy locked box with a pin mounting strap.
Each silhouette readable at 44/72px and native card size.

Journeys/captures: JAVS2C canonical cards and icon sizes; JAVS2 extends J03C24
native Spread purchase and chosen-neighbour link (5 -> 9), Iron first-hit clang,
Gold's capped payout and Frugal suppression, Ballast on Grit/True Rail on Warped
Boards, Rust suppression. Add Strongbox standing/not-standing native evidence,
Shop/Binder, normal/reduced/settings/silence checks. Unit/content, affected
headless/rendered journeys, web_textures.py and isolated Web (60MB budget).
Only identity evidence is claimed in this first timed checkpoint.
Add JAVS2 identity-stage native evidence on J03C24: capture Spread's real offer
before buying it and the boss hand inventories; assert Gold's resolved card and
retain all independent scoring/physics/link checks. These captures do not claim
spatial overlays or activations are complete.

Session 12 before-work scope (2026-12-02 04:44:03–04:54:03 UTC):
Gold Ball and Iron Pin live in_play materials only. Original shader adaptation
of retained D01 Gold panel motif and AV-S2 Iron steel/rivet/copper identity;
no new raster generation, no donor textures. Preserve finger holes, turning
roll spots, mesh dimensions and physics. Only these two catalogue in_play
slots change; completion flags stay false. Extend JAVS2 with real held Gold,
real Iron and diagnostic close views; assert inventory and physical properties
are unchanged. Run unit/content, JAVS2 headless/rendered, texture check and
isolated Web. Defer all four modification treatments and paid effects/audio.

Session 13 before-work scope (2026-12-02 10:09:04–10:19:04 UTC):
pin_mod.spread chosen-neighbour treatment only. Read RunInventory.mod_links and
validate against link_choices; original copper connector and steel endpoint
collars following the painted identity. No new raster/audio sources or catalogue
completion flags. Pins-map overlay plus production pin-deck connection; static
under reduced motion, dim under Rust, hidden with ability effects off. JAVS2
will drive the real Pins sheet, retain the actual 5 -> 9 purchase and inspect
native/diagnostic links, including Rust and effects settings. Unit/content and
JAVS2 headless/rendered, texture policy and isolated Web before checkpoint.

Session 14 before-work scope (2026-12-02 10:34:53–10:46:53 UTC):
ball_mod.ballast, ball_mod.true_rail, pin_mod.strongbox in_play attachments through
existing ModificationArt adapter. Original steel/copper geometry following the
painted identities: bolted weight collar, guide bands, strapped locked box.
True Rail adds a bounded trace of actual rolling positions only, no predicted
trajectory. Read effective rules for Rust/repair and ability-effects settings.
No new raster or audio; only these three optional in_play slots, flags unchanged.
JAVS2 native held/rolling/Strongbox and Rust/effects-off evidence plus diagnostics;
unit/content, headless/rendered, texture policy, isolated Web under60MB.

Session 15 before-work scope (2026-12-02 15:12:51–15:22:51 UTC):
ball.gold, pin.iron, pin_mod.spread, pin_mod.strongbox scoring activation and
reduced_motion slots only. Original copper/steel glyphs around existing painted
icons; no new raster/audio. Project actual resolver events by effect index and
pre-bank loadout, including Spread's recipient and payout suppression. Distinct
Gold capped coins, Iron first-hit mark, Spread paid slot, Strongbox standing
payout. Native paid captures/quiet assertions in JAVS2; unit projection cases;
unit/content/headless/rendered/Web. Ballast/True Rail activation/audio and flags
remain pending. Restore rendered display using current Xauthority.


Session 16 before-work plan (2026-12-02 17:53:22 UTC; stop 18:01:22):
ball_mod.ballast and ball_mod.true_rail activation/reduced_motion slots. Reuse
existing AV-S2 painted icons, authored copper weight/guide annotations, no new
external sources/audio. Dispatch once per actual committed launch only when
the matching applied lane rule exists; Rust/absent rule stays quiet. Native
JAVS2 throws validate details, one cue per launch and reduced setting; capture
s2_ballast_activation and s2_true_rail_activation. Unit/content, both journey
modes, texture policy and isolated Web; flags remain false.


Session 17 before-work plan (2026-12-02 20:23:34 UTC; stop 20:33:34):
Six sound slots: ball.gold, pin.iron, ball_mod.ballast, ball_mod.true_rail,
pin_mod.spread, pin_mod.strongbox. Original deterministic procedural foley,
using the existing author_foley.py generator plus AV-S2-specific pitches/layers:
Gold short coin pair, Iron low dense ring, Ballast low weight double knock,
True Rail short slide/catch, Spread paired linked clinks, Strongbox latch/clunk.
No external recordings. Manifest records PCM hashes/peak/RMS and recipes.
JAVS2: native audio dispatch for all six; add a real two-gutter opener frame for
Strongbox and its paid capture, retain strike absence/Frugal/Rust checks; skipped
and muted observed-event probes with unmuted controls. Dummy audio evidence is
not subjective listening. Unit/content/JAVS2 both modes, texture policy, isolated
Web under 60 MB. Catalogue only six sounds; flags unchanged.


Session 18 before-work plan (2026-12-02 21:48:04 UTC; stop 21:58:04):
IDs ball.gold, pin.iron, ball_mod.ballast, ball_mod.true_rail, pin_mod.spread,
pin_mod.strongbox. No new asset slots/sources: verify existing painted card
resources through native Binder and Pro Shop previews in portrait/landscape.
JAVS2B opens actual Clubhouse filters/cards; JAVS2S earns the real Shop, then
uses explicitly logged stock fixtures without purchases or price/unlock edits.
Capture s2_{binder,shop}_{id}_{portrait,landscape}; assert resolved art, selected
identity, price and bounds, Back navigation and unchanged inventory/wallet.
Register both in qa.py and CI art shard; unit/content, both modes, texture policy,
isolated Web. No completion flags, source art, production code or mechanics edits.

Session 18 additional bounded case: JAVS2 will throw two real gutters against
Miser Moll before its winning frame. Confirm Strongbox pin 10 stands, wallet
and income remain unchanged, the log explains the kept payout, and no Strongbox
cue/audio dispatch occurs. Capture s2_moll_strongbox_denied. No rule edits.


Session 19 before-work plan (2026-12-03 01:27:24–01:37:24 UTC): JAVS2N
native Mute/Skip/effects controls, normal/reduced/flash cue evidence for all six
AV-S2 IDs. Existing six slots and provenance unchanged. Logged target-free
practice/C24 inventory plus Spread 5->9; real gutter/strike frames with independent
resolution. Normal portrait, reduced landscape, flash portrait captures. No
production/mechanics/catalogue edits. Unit/content, journey headless/rendered,
texture policy and isolated Web; exact remaining gaps in handoff.

Observed landscape capture overlap: fixed y=62 launch cue intrudes on taller
HUD. Scope extends to own salvage_s2_presentation.gd cue placement: derive y
from actual HUD lower edge; native assertion checks clearance. No UI layout,
physics, slots or flags changed.

### Session 20: two-minute slot audit (2026-12-03)
Before work: audit ball.gold, pin.iron, ball_mod.ballast, ball_mod.true_rail,
pin_mod.spread and pin_mod.strongbox; icon/card/in_play/rarity_treatment/activation/
sound/reduced_motion where applicable. Reuse the ledger's existing sources; no
new art or provenance. Static catalogue/resource audit only; no new captures.
Native remaining evidence stays Strongbox under Rust and Spread relink/repair.

Session 21 before-work plan (2026-12-03 06:24:35–06:34:35 UTC):
Strongbox and Spread remaining native evidence. Reuse all existing authored
sources/slots. Extend JAVS2 with actual two-gutter standing Strongbox under Rust;
no success cue/audio/payout. Log a temporary alternate-neighbour fixture (5->2)
and Repair Bench mended-spot fixture at 5; inspect the production Pins map/deck
and exact dim/active/restored state, then restore original inventory. No Wave17
item art. Capture s2_rust_strongbox_denied and s2_spread_{alternate,repaired,
restored}_{map,deck}. Validate unit/content, JAVS2 headless/rendered, texture
policy and isolated Web. Audit completeness only after remaining evidence passes.

Session 21 continued by owner request at 11:25:04 UTC, stop 11:35:04.
Initial added negative frame passed art assertions but consumed one of the
champion's two frames, leaving its normal target unreachable. As J03C26 does,
log a journey-only target of current score +1 after the diagnostic gutters.
No production balance assertion or mechanics change. All required six-slot
resources and optional in_play material/attachments will be audited before flags.
Spread in_play is optional under AuthoredBatches.SLOTS.default; its dynamic
map/deck connector is covered by the native journey, not a placeholder resource.
