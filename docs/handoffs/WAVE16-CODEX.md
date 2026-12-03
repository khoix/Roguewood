# Wave 16 Codex — delivery index

Codex Wave 16 claims DONE, 2026-12-03; coordinator integration/closure remains. Branch `codex/roguewood-build`.
Coordinator `61739d5` already merged by `f6abff7`; fetched again this session.
No main push, PR, rebase or force-push. This index supersedes earlier resume notes.

| Item | State | Handoff |
|---|---|---|
| AV-S1: Chain Pin, Polished Pin, Copper Coating, Rebuilt Ball, Title Weld, Carbon Copy | DONE at 4ff9e46 | [AV-S1.md](AV-S1.md) |
| AV-S2: Gold Ball, Iron Pin, Ballast, True Rail, Spread, Strongbox | DONE; twelve art/effects flags enabled | [AV-S2.md](AV-S2.md), Session 21 |

Both batches deliver painted card/icon identities, rarity treatments, applicable
spatial presentation, resolver/launch-driven activations, reduced variants and
sounds. AV-S1 includes Carbon Copy's actual neighbour link and Rebuilt's count;
AV-S2 includes Spread's chosen-neighbour map/deck link, repair/Rust states,
Ballast's weight and True Rail's actual path. No mechanics/prices/unlocks changed.

Session 21 validation: expanded JAVS2 PASS headless 92s/rendered 140s;
final after-flag unit 94s, content 24s, JAVS2N settings 95s, JAVS2B Binder 34s,
JAVS2S Shop 21s. All five after-flag checks passed. All 38 category-required
AV-S2 resources load in Godot 4.5.2; 41 populated asset paths plus dependencies
exist. Spread's optional in_play slot uses the existing inventory-driven connector
instead of a catalogue attachment, as allowed by AuthoredBatches.SLOTS.default.
Final isolated Web PASS in 132s: index.pck 56,112,380 bytes (56.11 MB), below the 60 MB budget.
Texture policy changed zero imports. Catalogue audit proves exactly twelve
artwork/effects_audio booleans changed; integrated flags remain coordinator-owned.

## Owner capture index

Captures are ignored local artifacts, reproducible through registered art-shard
journeys. Paths below are relative to the repository.

| Review | Captures |
|---|---|
| AV-S1 identities | `artifacts/av-s1/contact/rendered/identities_{0,1}.png` |
| AV-S1 boss/reduced presentation | `artifacts/av-s1/native/rendered/s1_{moll,grimewell,rust}_{portrait,landscape}_{normal,reduced}.png`; `s1_paid_polished_dull.png`, `s1_paid_title_rust.png` |
| AV-S1 actual Copy and controls | `artifacts/av-s1/copy/rendered/s1_copy_{multiplier,payout,zero,missing}.png`; `artifacts/av-s1/negative/rendered/s1_native_{muted,skipped,unmuted,reduced,effects_off}.png` |
| AV-S1 Shop/Binder | `artifacts/av-s1/shop/rendered/s1_shop_{id}_{portrait,landscape}.png`; `artifacts/av-s1/binder/rendered/s1_binder_{id}.png` |
| AV-S2 identities | `artifacts/av-s2/contact/rendered/identities_{0,1}.png` |
| AV-S2 body/attachments | `artifacts/av-s2/native/rendered/s2_{moll,grimewell,rust}_{gold,iron,ballast,rail,strongbox}_detail.png`; `s2_ballast_roll.png`, `s2_true_rail_roll.png` |
| AV-S2 Spread link | Same native folder: `s2_{moll,grimewell,rust}_spread_{map,deck,off}.png`; **`s2_spread_{alternate,repaired,restored}_{map,deck}.png`** |
| AV-S2 Strongbox negative/positive | Same native folder: **`s2_rust_strongbox_denied.png`**, `s2_moll_strongbox_denied.png`, `s2_paid_pin_mod_strongbox.png` |
| AV-S2 normal/reduced/flash and controls | `artifacts/av-s2/settings/rendered/s2_settings_paid_{unmuted,reduced,flash}_{id}.png`; `s2_settings_{muted,skipped,unmuted,reduced,flash,effects_off}_{standing,strike}.png` |
| AV-S2 Shop/Binder portrait/landscape | `artifacts/av-s2/shop/rendered/s2_shop_{id}_{portrait,landscape}.png`; `artifacts/av-s2/binder/rendered/s2_binder_{id}_{portrait,landscape}.png` |

AV-S2 `{id}` uses ball_gold, pin_iron, ball_mod_ballast, ball_mod_true_rail,
pin_mod_spread, pin_mod_strongbox. All seven new Session 21 captures inspected;
normal/reduced/flash contacts reviewed across Sessions 19–21. Native Dummy audio
checks dispatch and suppression, not subjective listening or physical-phone feel.

The new Rust gutter diagnostic consumes a scoring frame, so its logged fixture
sets the champion target to current score +1 afterward. It is presentation
coverage, not a balance claim. Spread alternate-neighbour and mended-spot setup
are logged diagnostic fixtures; original 5->9 purchase remains real shop input.

Coordinator follow-up: compact Gold payout, True Rail line-hold and Spread's
incorrect Charm subtitle are UI text issues recorded in AV-S2.md. No art hooks
remain requested. Integrate Codex delivery and run the wave-closing CI; central
AI-HANDOFF/ROADMAP and merge state belong to the coordinator.

Stop here after AV-S2. Do not start Wave 17 without its claims. Proposed effort
for the next assigned Salvage item-art batch: Medium–High; reuse this validated
look and native evidence pattern. Timer continuation 11:25:04–11:35:04 UTC.
