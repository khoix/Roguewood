# E11 source and asset ledger

| Asset | Source | Rights/provenance | State | Runtime use |
|---|---|---|---|---|
| ART-BIBLE.md | Original Codex-authored project specification | Written for this repository; no external text/assets copied | Proposed | Specification only |
| palette.json | Original project palette/token data | Written for this repository | Proposed | Not wired to gameplay |
| assets/art_direction/candidate-01.png | Built-in image generation from original project brief | AI-generated; no external reference image or branded artwork supplied; do not claim legal clearance or exclusive authorship | Inspected direction candidate; geometry/layout defects in VISUAL-REVIEW.md | Reference only, not a screenshot or sprite sheet |
| Typography | No external font imported | Font redistribution rights not yet selected/verified | Provisional engine fallback | Existing engine UI only |

No production ball/pin/card asset completeness flags are advanced by this ledger. Generated lettering is not production typography. Reference images must be decomposed into authored runtime assets and live UI before engine acceptance. Existing engine/source licenses remain unchanged. No downloaded texture, font, icon pack or third-party brand asset was introduced by E11.

Exact original and edit prompts are in candidate-01-prompt.txt and candidate-01-edit-prompt.txt. Retained PNG is the second built-in generation, unchanged at1024×1536. No external image was used for initial generation; edit input was the first generated candidate. This file is source concept art, not a rendered game capture.

Source transport: the binary upload could not complete through the connector. The unchanged PNG is stored losslessly as numbered base64 parts in assets/art_direction/candidate-01-source/. Run `python3 assets/art_direction/restore_concept.py` to reconstruct it; the script verifies SHA256 before writing. The reconstructed PNG is ignored to avoid duplication.

## Wave 1 / E19-A01 source and runtime resources

| Assets | Source / rights basis | State / use |
|---|---|---|
| `assets/items/balls/a01-source.png` | Original built-in generation from `briefs/E19-A01-source-prompt.txt`, no external image/brand reference. Generated output; no claim of exclusive copyright or independent legal clearance. Unchanged RGBA 1280×1280 source. SHA256 `d9e0b9184fef96226157eca6e74efc32a772593b4870cd1d82833d8d32172c7a`. | Four distinct ball illustrations; source art, not a screenshot. |
| `assets/items/balls/{house,hook,hammer,echo}-card.tres` | Original Codex-authored AtlasTexture regions of the source above; no added third-party material. | Card/icon/static reduced-motion slots. Native 48px contact sheet inspected; in-engine inspection wired. |
| `assets/items/balls/identity.gdshader` and four `*-material.tres` | Original repository-authored shader/material definitions, no external code or textures. | Object-local marbling/crescent/crossed bands/rings; no TIME or random animation. Refined engraved edging, riveted bands and stable local material grain; verified in-play. |
| Four `assets/items/balls/*-frame.tres` | Original repository-authored frames using E11 palette. | Common single border / Uncommon paired side border; text seals rendered by live UI. |

A01 completion: all four production `artwork` flags are true after native card,
shop, armed/committed material, reduced-effects and House binder verification.
Coordinator contract c611dea supplies stable IDs; the title fallback was removed.
No effects/audio completion is claimed. Phone testing remains E26. No third-party
texture, font, sound or logo was added.

## Wave 1 / E19-A02 source and runtime resources

| Assets | Source / rights basis | State / use |
|---|---|---|
| `assets/items/pins/a02-source.png` | Original built-in generation from `briefs/E19-A02-source-prompt.txt`; no external image or brand reference. Unchanged RGBA 1254×1254 output. SHA256 `2c0d0b0bb4e5bc596185d263a8b99364fa985f1aabe9f5f31926c71d95bb6967`. Generated output; no claim of exclusive copyright or independent legal clearance. | Four distinct pin illustrations; source art, never a game capture. |
| `assets/items/pins/{wood,ruby,gold,anchor}-card.tres` | Original AtlasTexture views of the source above. Object-centered 620px regions, transparent margins retained. | Card/icon/static reduced-motion slots; 192px cards and 48px icons inspected. |
| `assets/items/pins/identity.gdshader`, four material resources, `src/presentation/pin_identity.gd` | Original repository-authored shader and visual collar geometry, no external code/textures. | Wood bands/grain; Ruby faceted diamond inlays; Gold medallion and coin rings; Anchor chevrons/crossed braces/riveted foot collar. Object-local, no TIME or flash. Actual physical bodies retain their own collision/mass. |
| Four pin frame resources | Original repository-authored E11 palette frame definitions, matching A01. | Common single border / Uncommon paired sides, with explicit rarity text in item views. |

A02's four artwork flags are true after native purchase, placement, actual-body
material, mixed-rack impact, reduced-effects and binder checks. No effects/audio
flag is changed. The full unit suite has a separate historical E13 assertion
conflict (see A02 handoff); it is not reported as passing. No third-party asset
was introduced. Physical-phone readability remains E26.

## Wave 1 / E19-A03

- `assets/items/sources/e19-a03.png`: original built-in generation, followed by
  a spacing-only edit of that output; exact prompts in briefs/E19-A03-source-prompt.txt.
  Unchanged RGBA source; SHA256 `90ed4c2a2d1edd84e10088c3411965632b7549d210e610451816a57cda24fd50`.
  No external reference, brand asset or exclusive-rights claim.
- Grower/Rubber card AtlasTexture views and Flat Bonus/Finisher charm views reuse
  that source for icons and static reduced slots. Charm in-play slots appear in
  the read-only equipped strip; pin in-play slots use original local shaders and
  Rubber's three authored visual rib meshes. Frames are original E11-family styles.
- Native shop purchase/placement, mixed physical rack, equipped strip, binder and
  reduced captures inspected. Four artwork flags true; effects/audio false.
  Shared E13 unit assertion remains a separately logged integration limitation.

## Wave 1 / E19-A04

Original unchanged RGBA 1254×1254 source `assets/items/sources/e19-a04.png`,
built-in generation without external references; exact prompt retained in
briefs/E19-A04-source-prompt.txt. SHA256
`c023a60703e6345ad69a6ff307f18207b7c0996bb6b0c8a5ca1066da115395e4`.
No exclusive-rights or legal-clearance claim. Four original AtlasTexture identities
(split coin, lone-pin arch, hooked nib, clubhouse) serve card/icon/in-play/static
reduced slots. Source pixels remain unchanged; row split y=600 retains complete
loops. Frames use authored Common and Rare structures plus explicit rarity text.
Native actual purchase/equipped/binder and 48px contact reviewed. Four artwork
flags true; ability/audio work stays in E20. No third-party asset introduced.

## Wave 1 / E19-A05

`assets/items/sources/e19-a05.png`: unchanged original built-in generated source,
no references; exact prompt in briefs/E19-A05-source-prompt.txt. SHA256
`147ff9dc5c40ac24ebc4a98720e5c33bb22a8f6a7549779d835e9a7a61bc561e`.
Four distinct original pendant designs (coin cart, three-pin turkey fan, coin
hourglass, final-sector watch) use authored AtlasTexture views for card/icon/
in-play/static reduced slots and Common-family Uncommon/Rare frames. All four
native purchases, equipped identities and binder cards verified; 192px/48px
contact and reduced view inspected. Artwork true, effects/audio false. No
third-party material, exclusive-rights or clearance claim. Phone remains E26.

## Wave 1 / E19-A06

`assets/items/sources/e19-a06.png`: original unchanged built-in generation,
no references. Exact prompt retained; SHA256
`d1f853e5652e1eccb28e0bb05dee997cedd5d02047ad39c618829030eb5ef6b8`.
Authored AtlasTexture bounds retain full ticket edges and badge loops. Encore's
layered tickets, Standing Order's sealed clipboard, Dead Straight's hexagonal
survey seal and Clean Sweep's round broom seal are distinct constructions.
Original Common/Uncommon frames and explicit type/rarity text. Card/icon/in-play/
static reduced slots use the same identities. Charms verified in actual shop and
binder; rule badges verified by stable rule ID through both complete slice
encounters. Artwork true, effects/audio separate. No external material or
exclusive-rights/clearance claim; phone readability stays E26.

| E19-A07 kit.house | Original generated pixel illustration; no external reference | `assets/items/sources/e19-a07.png`; unchanged transparent source, AtlasTexture views | `docs/art/briefs/E19-A07-prompt.txt` | SHA-256 `62c3b4e3f5439fe9ec4d37ae425e3b7231f208a860cf03eb095a4ca40499f6a5` | Native binder/equipment/reduced and 192/48px contact inspected |

| E21-R01 rival.surveyor | Original generated six-state atlas, no external reference | `assets/rivals/surveyor.png`; runtime regions, source unchanged | `docs/art/briefs/E21-R01-prompt.txt` | SHA-256 `a367e49bd6772a5a3cfde7508269251001ec08bc5466a2e675cb26b852ea9d64` | 180/72px contact and native intro/reaction |
| E21-R01 Dead Straight | Original procedural ruler/wood snap and lock glyph | `assets/audio/dead_straight.wav`, `assets/effects/dead_straight.tres` | `tools/author_foley.py dead_straight wood 1270 0.23`; no samples | Peak ≤0.48; four-voice bounded mix | Native mute/zero-volume/effect controls; desktop only |

| E21-R02 rival.custodian | Original project-owned E12 reference, new six-state generated atlas with correction pass | `assets/rivals/custodian.png`; unchanged source | `docs/art/briefs/E21-R02-prompt.txt` | SHA-256 `89ba126e185923c47a873ec01a7cff12bbe349cdc31da414aadfe135b449f8d4` | 180/72px and real intro/reaction/result, portrait/landscape inspected |
| E21-R02 Clean Sweep | Original brushed cloth PCM and diagonal sweep glyph | `assets/audio/clean_sweep.wav`, `assets/effects/clean_sweep.tres` | `tools/author_foley.py clean_sweep cloth 600 0.4`; no samples | Peak ≤0.48 | Actual open-frame rule-bank cue, shared sound controls |

| E20-V01 ball.echo | Original echo vector recipe + metal PCM; existing final identity illustration | `assets/effects/ball_echo.tres`, `assets/audio/ball_echo.wav` | `tools/author_effect_batch.py E20-V01`; config in batches.json | Audio SHA-256 `0ec84db3ad8d95d768ce8bd91bd544635097b2b89ed4e17d212de3cbed4a4fbf` | Native activation, reduced, skip/mute; 64px contact |

| E20-V01 charm.encore | Original tickets vector recipe + paper PCM; existing final identity illustration | `assets/effects/charm_encore.tres`, `assets/audio/charm_encore.wav` | `tools/author_effect_batch.py E20-V01`; config in batches.json | Audio SHA-256 `158120b13ad40555628404fbf45b0867b2bc70b0783cc2ae4e34a9dc865a762d` | Native activation, reduced, skip/mute; 64px contact |

| E20-V02 pin.grower | Original growth vector recipe + wood PCM; existing final identity illustration | `assets/effects/pin_grower.tres`, `assets/audio/pin_grower.wav` | `tools/author_effect_batch.py E20-V02`; config in batches.json | Audio SHA-256 `330249cfeea3424f5f59601639e4c77256517f6f8d24998e5a897ec2f3c6e951` | Native activation, reduced, skip/mute; 64px contact |

| E20-V02 charm.patient_investor | Original hourglass vector recipe + metal PCM; existing final identity illustration | `assets/effects/charm_patient_investor.tres`, `assets/audio/charm_patient_investor.wav` | `tools/author_effect_batch.py E20-V02`; config in batches.json | Audio SHA-256 `88eeef2a57340708098a63f9c9d6837015e272526234c57ef67cb7cd69f8d214` | Native activation, reduced, skip/mute; 64px contact |

| E20-V03 pin.gold | Original coin vector recipe + metal PCM; existing final identity illustration | `assets/effects/pin_gold.tres`, `assets/audio/pin_gold.wav` | `tools/author_effect_batch.py E20-V03`; config in batches.json | Audio SHA-256 `76737c0c6adddd60e56add52b7013e34faeb4900b34f03f7235a47cb71847ee1` | Native activation, reduced, skip/mute; 64px contact |

| E20-V03 charm.gold_rush | Original coins vector recipe + metal PCM; existing final identity illustration | `assets/effects/charm_gold_rush.tres`, `assets/audio/charm_gold_rush.wav` | `tools/author_effect_batch.py E20-V03`; config in batches.json | Audio SHA-256 `f1c21c8af03b397cd571ec4ed66b4300d32c0d40ff7e7bb8cf862e365bad1d3f` | Native activation, reduced, skip/mute; 64px contact |

| E20-V04 pin.anchor | Original brace vector recipe + metal PCM; existing final identity illustration | `assets/effects/pin_anchor.tres`, `assets/audio/pin_anchor.wav` | `tools/author_effect_batch.py E20-V04`; config in batches.json | Audio SHA-256 `6dc1d07e685aaf72572f8eca71c7afc60e25db8930fd440416621b54e00e3cad` | Native activation, reduced, skip/mute; 64px contact |

| E20-V04 charm.standing_order | Original tabs vector recipe + paper PCM; existing final identity illustration | `assets/effects/charm_standing_order.tres`, `assets/audio/charm_standing_order.wav` | `tools/author_effect_batch.py E20-V04`; config in batches.json | Audio SHA-256 `a524004542c871fc5464fe93066fa906140d421f815749f44807915049fde300` | Native activation, reduced, skip/mute; 64px contact |

| E20-V04 charm.lone_survivor | Original isolate vector recipe + metal PCM; existing final identity illustration | `assets/effects/charm_lone_survivor.tres`, `assets/audio/charm_lone_survivor.wav` | `tools/author_effect_batch.py E20-V04`; config in batches.json | Audio SHA-256 `83628b3329bd4225dbe21012cee2221b57d5949c8bf3bcea78e0e3fbeb8b084d` | Native activation, reduced, skip/mute; 64px contact |

| E20-V05 charm.finisher | Original flag vector recipe + cloth PCM; existing final identity illustration | `assets/effects/charm_finisher.tres`, `assets/audio/charm_finisher.wav` | `tools/author_effect_batch.py E20-V05`; config in batches.json | Audio SHA-256 `9fda344cd6ccd5392e9f3772df08c59b002cb2373dd10fe782c769f7b5c259de` | Native activation, reduced, skip/mute; 64px contact |

| E20-V05 charm.turkey_club | Original feathers vector recipe + wood PCM; existing final identity illustration | `assets/effects/charm_turkey_club.tres`, `assets/audio/charm_turkey_club.wav` | `tools/author_effect_batch.py E20-V05`; config in batches.json | Audio SHA-256 `e838f0a579f0c18ca25a3f567b4afba15418e6820f1118d510138bbfca90497a` | Native activation, reduced, skip/mute; 64px contact |

| E20-V05 charm.last_chance | Original clock vector recipe + metal PCM; existing final identity illustration | `assets/effects/charm_last_chance.tres`, `assets/audio/charm_last_chance.wav` | `tools/author_effect_batch.py E20-V05`; config in batches.json | Audio SHA-256 `c2913a99e0ec7bee4b9bc9368972bfcdd24edebad1992d973250d09ec17d2187` | Native activation, reduced, skip/mute; 64px contact |

| E20-V06 charm.flat_bonus | Original pips vector recipe + wood PCM; existing final identity illustration | `assets/effects/charm_flat_bonus.tres`, `assets/audio/charm_flat_bonus.wav` | `tools/author_effect_batch.py E20-V06`; config in batches.json | Audio SHA-256 `11075a72dc4047e03a0628f4350743219b0b74ecbf0c14d3968e2fdea62bb8c5` | Native activation, reduced, skip/mute; 64px contact |

| E20-V06 charm.spare_change | Original halves vector recipe + metal PCM; existing final identity illustration | `assets/effects/charm_spare_change.tres`, `assets/audio/charm_spare_change.wav` | `tools/author_effect_batch.py E20-V06`; config in batches.json | Audio SHA-256 `3730087cbee373c660ec3da016596d4ae7e69ee5602b17ae49800de04a697b11` | Native activation, reduced, skip/mute; 64px contact |

| E20-V06 charm.house_favorite | Original gable vector recipe + wood PCM; existing final identity illustration | `assets/effects/charm_house_favorite.tres`, `assets/audio/charm_house_favorite.wav` | `tools/author_effect_batch.py E20-V06`; config in batches.json | Audio SHA-256 `8d5627b0976018db1ef186551b2c86cedb8b902fec6435bce831109908eaf34e` | Native activation, reduced, skip/mute; 64px contact |

| E20-V07 ball.hook | Original hook vector recipe + rubber PCM; existing final identity illustration | `assets/effects/ball_hook.tres`, `assets/audio/ball_hook.wav` | `tools/author_effect_batch.py E20-V07`; config in batches.json | Audio SHA-256 `aa7cf92c4883ccd0c9f758c291bb6dfa7953487ca5f2141783ce1d12e5fcdc03` | Native activation, reduced, skip/mute; 64px contact |

| E20-V07 charm.hook_artist | Original nib vector recipe + paper PCM; existing final identity illustration | `assets/effects/charm_hook_artist.tres`, `assets/audio/charm_hook_artist.wav` | `tools/author_effect_batch.py E20-V07`; config in batches.json | Audio SHA-256 `640284671c7734a4de728d76729d2156857863bf202e861f644b5db87583195b` | Native activation, reduced, skip/mute; 64px contact |

| E20-V07 ball.hammer | Original impact vector recipe + wood PCM; existing final identity illustration | `assets/effects/ball_hammer.tres`, `assets/audio/ball_hammer.wav` | `tools/author_effect_batch.py E20-V07`; config in batches.json | Audio SHA-256 `e4fe22e2c05b2e6d550e66273481371eeca4984a7126ee2fcc18cf0894c859c2` | Native activation, reduced, skip/mute; 64px contact |

| E20-V07 pin.rubber | Original elastic vector recipe + rubber PCM; existing final identity illustration | `assets/effects/pin_rubber.tres`, `assets/audio/pin_rubber.wav` | `tools/author_effect_batch.py E20-V07`; config in batches.json | Audio SHA-256 `2a490e5ac6d7d67d909ed57a743185a7d03a62e2eb74469b3d9972633c77dc6b` | Native activation, reduced, skip/mute; 64px contact |

| E20-V07 pin.wood | Original chips vector recipe + wood PCM; existing final identity illustration | `assets/effects/pin_wood.tres`, `assets/audio/pin_wood.wav` | `tools/author_effect_batch.py E20-V07`; config in batches.json | Audio SHA-256 `c7c78abe48d57bd4999f49c52af777d36fd1130f91272e759834208ced29f1ef` | Native activation, reduced, skip/mute; 64px contact |

| E20-V07 pin.ruby | Original facets vector recipe + metal PCM; existing final identity illustration | `assets/effects/pin_ruby.tres`, `assets/audio/pin_ruby.wav` | `tools/author_effect_batch.py E20-V07`; config in batches.json | Audio SHA-256 `ccac514f9361c734b2d119c6fbfff8794ab069e0063a34ac20b1f80be9c6d4e5` | Native activation, reduced, skip/mute; 64px contact |

## Wave 2 — Clubhouse and D01 original identity art

Original illustrations generated with the image-generation tool for this project, from
the exact checked-in prompts below; no third-party reference images, logos or samples.
PNG outputs are retained byte-for-byte. AtlasTexture regions are runtime views, not
rewritten sources. Authored model geometry, static shaders and rarity frames are
original repository code. No E20 activation or audio is delivered by these batches.

| Asset | Original source and exact prompt | SHA-256 | Runtime / verification |
|---|---|---|---|
| E16-ART `deco.club_sign` | `assets/clubhouse/deco.club_sign.png`; `assets/clubhouse/sources/deco.club_sign.txt` | `14b048f477787961118232add3c5072097389d0647fa3e47f5b65d08bff25e39` | 120px shelf and real J11ART; earned/not-yet, portrait/landscape |
| E16-ART `deco.lane_trim` | `assets/clubhouse/deco.lane_trim.png`; `assets/clubhouse/sources/deco.lane_trim.txt` | `ee3475dae28a764bc6508da16da687627d9eec7e2302d8bb7f38d37670d02507` | 120px shelf and real J11ART; earned/not-yet, portrait/landscape |
| E16-ART `deco.trophy_case` | `assets/clubhouse/deco.trophy_case.png`; `assets/clubhouse/sources/deco.trophy_case.txt` | `2c450d32b7cd5f05d5ffb8d987f90004aac317ae03909185169819f35c85df14` | 120px shelf and real J11ART; earned/not-yet, portrait/landscape |
| E16-ART `plaque.custodian` | `assets/clubhouse/plaque.custodian.png`; `assets/clubhouse/sources/plaque.custodian.txt` | `b4aa13958a1499b47ae6a6493bf17bb9f7d4b07c065098a05c3a3abcbb85d01a` | 120px shelf and real J11ART; earned/not-yet, portrait/landscape |
| E16-ART `plaque.surveyor` | `assets/clubhouse/plaque.surveyor.png`; `assets/clubhouse/sources/plaque.surveyor.txt` | `004d81c4bac6121a1fd2867f2250f767b92d4941cdb2a9c9a3e08e31cc4020d8` | 120px shelf and real J11ART; earned/not-yet, portrait/landscape |
| E16-ART `ribbon.mixed_rack` | `assets/clubhouse/ribbon.mixed_rack.png`; `assets/clubhouse/sources/ribbon.mixed_rack.txt` | `70c132b6f9bd1867c633b3fff3f2ca152b01163a6160180cd296ded466970524` | 120px shelf and real J11ART; earned/not-yet, portrait/landscape |
| E16-ART `ribbon.spare_hand` | `assets/clubhouse/ribbon.spare_hand.png`; `assets/clubhouse/sources/ribbon.spare_hand.txt` | `493e20fa94a7f2af78d175650c18ecbd3f41998c000416836d89a4e6f83d5e61` | 120px shelf and real J11ART; earned/not-yet, portrait/landscape |
| E16-ART `ribbon.true_curve` | `assets/clubhouse/ribbon.true_curve.png`; `assets/clubhouse/sources/ribbon.true_curve.txt` | `4f314a7fdae5c3a79d43d38c2be45c2bc08909787d5fefd5f572376fc72b4530` | 120px shelf and real J11ART; earned/not-yet, portrait/landscape |
| E16-ART `trophy.house` | `assets/clubhouse/trophy.house.png`; `assets/clubhouse/sources/trophy.house.txt` | `6e2f3a87d9bae7b54a7569da6be50fdc9effaae4dc8f9ec29ce19b64445530dd` | 120px shelf and real J11ART; earned/not-yet, portrait/landscape |
| E16-ART `trophy.house_campaign` | `assets/clubhouse/trophy.house_campaign.png`; `assets/clubhouse/sources/trophy.house_campaign.txt` | `5a68fe2897e07082e7c1633e707ac1d01fd152aa029fb8bed792dcbe92be6519` | 120px shelf and real J11ART; earned/not-yet, portrait/landscape |
| E19-A08 `ball.gold` | `assets/items/d01/source.ball.gold.png`; `assets/items/d01/source.ball.gold.txt` | `a023d9a258003e91be3ea7bdffc7c3be25b97dc21b78327ccf1d7e2e6a113771` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |
| E19-A08 `pin.glass` | `assets/items/d01/source.pin.glass.png`; `assets/items/d01/source.pin.glass.txt` | `1d34497e5b8daf2e315cdecc888b3bcbd9f9beb2e715b8a9a37020174b5d7aac` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |
| E19-A08 `pin.fuse` | `assets/items/d01/source.pin.fuse.png`; `assets/items/d01/source.pin.fuse.txt` | `8d3fa6632fa5021e42aa0815fa6613b33786727351a27433d07a5462c87b0ea1` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |
| E19-A08 `pin.crown` | `assets/items/d01/source.pin.crown.png`; `assets/items/d01/source.pin.crown.txt` | `2398e565ef9d257bb03689d14775c697345c947aff20e31da35934e0b16fce1a` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |
| E19-A09 `pin.echo` | `assets/items/d01/source.pin.echo.png`; `assets/items/d01/source.pin.echo.txt` | `7d64482fc058d1661eae116bd5dda58989b09cf3ecf3eb93bd3bbf36c5ee31d2` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |
| E19-A09 `consumable.nudge` | `assets/items/d01/source.consumable.nudge.png`; `assets/items/d01/source.consumable.nudge.txt` | `a592afd0330dce16835fe86bb34cb34486ec036dfeb392b0cb36c41b72083753` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |
| E19-A09 `consumable.reserve_call` | `assets/items/d01/source.consumable.reserve_call.png`; `assets/items/d01/source.consumable.reserve_call.txt` | `99c79eb4a6516970fdf3b30ec01f45b3e9db8f8aa70655b162c74f1f13f85266` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |
| E19-A09 `consumable.rule_waiver` | `assets/items/d01/source.consumable.rule_waiver.png`; `assets/items/d01/source.consumable.rule_waiver.txt` | `8bcd74fa3570f5f21065100c039c10e67a0e489b955bbd1628c051db4ae56600` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |
| E19-A10 `ball.spark` | `assets/items/d01/source.ball.spark.png`; `assets/items/d01/source.ball.spark.txt` | `23e740ca7934e99db172a7a4ca3894cc53b613025e980d3aaf392c8b902b982a` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |
| E19-A11 `ball.ghost` | `assets/items/d01/source.ball.ghost.png`; `assets/items/d01/source.ball.ghost.txt` | `a34aba1c6504563d03fac57b072afba6cdef3ca76ecd8c5241e02e212292884a` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |
| E19-A12 `ball.splitter` | `assets/items/d01/source.ball.splitter.png`; `assets/items/d01/source.ball.splitter.txt` | `32e11ba1bd51e951a4eb48bd710ece7f0f22a838d3969b753c91981c1b749a33` | 192px card / 48px icon, gray/silhouette comparison, static identity model where defined; native integration waits E18 |

## Wave 3 — original D02 Charm identities

Generated from the written briefs without external image references. PNG sources
are unchanged originals; adjacent text files preserve exact generation prompts.
Runtime AtlasTexture regions provide transparent-margin cropping. No image
resampling or editing was used. Four identity resources per Charm; activation
and sound remain future E20 work. Crown Jewel reuses the E12 full-card Epic foil
in its preview; reduced motion retains the static unshaded identity.

| Batch / item | Source and prompt | Source SHA-256 | Checks |
|---|---|---|---|
| E19-A13 `charm.pin_counter` | `assets/items/d02/source.charm.pin_counter.png`; `assets/items/d02/source.charm.pin_counter.txt` | `822792f26e48b6570cb482c5b77efae1f22a20a78ad6bb3fe254a95eb06fb244` | 192px card / 48px color, gray and silhouette; native shop/inventory/binder |
| E19-A13 `charm.hot_streak` | `assets/items/d02/source.charm.hot_streak.png`; `assets/items/d02/source.charm.hot_streak.txt` | `9ef239f44d73a79bc5ee74eb2b0a7bc25a31d0388016a16960ca3d79a768e261` | 192px card / 48px color, gray and silhouette; native shop/inventory/binder |
| E19-A13 `charm.last_stand` | `assets/items/d02/source.charm.last_stand.png`; `assets/items/d02/source.charm.last_stand.txt` | `3c10e878ac12b3687aa2b1c148941cf59c8e6bc37e58ee1c5dc2f7fb2ed5ece2` | 192px card / 48px color, gray and silhouette; native shop/inventory/binder |
| E19-A13 `charm.tip_jar` | `assets/items/d02/source.charm.tip_jar.png`; `assets/items/d02/source.charm.tip_jar.txt` | `9b444d6a86d206313ec3d576539b3746f79c0b78a5f70c9b15378a4b501ae488` | 192px card / 48px color, gray and silhouette; native shop/inventory/binder |
| E19-A14 `charm.banana_ball` | `assets/items/d02/source.charm.banana_ball.png`; `assets/items/d02/source.charm.banana_ball.txt` | `da28143f0a7a884a7ff3b985587ce0be33e7c9aaf6d57fc8727886f89fd735f5` | 192px card / 48px color, gray and silhouette; native shop/inventory/binder |
| E19-A14 `charm.plumb_line` | `assets/items/d02/source.charm.plumb_line.png`; `assets/items/d02/source.charm.plumb_line.txt` | `6d26c47ac0ce8465f347c21d0c93ed621f456a36d0490339779e6ca306292783` | 192px card / 48px color, gray and silhouette; native shop/inventory/binder |
| E19-A14 `charm.glass_cutter` | `assets/items/d02/source.charm.glass_cutter.png`; `assets/items/d02/source.charm.glass_cutter.txt` | `ab5c61cf53b09f4082dd81b99e6da7e2978e13a7c847d76eee2ef82d2794cd67` | 192px card / 48px color, gray and silhouette; authored only; native check after E18 |
| E19-A14 `charm.split_specialist` | `assets/items/d02/source.charm.split_specialist.png`; `assets/items/d02/source.charm.split_specialist.txt` | `9c8471b2533a04c538ba862ebfd4e528ba66be0080fd35638e93e1e652dedd1c` | 192px card / 48px color, gray and silhouette; authored only; native check after E18 |
| E19-A15 `charm.sweet_spot` | `assets/items/d02/source.charm.sweet_spot.png`; `assets/items/d02/source.charm.sweet_spot.txt` | `d2bbe7e2a29c772ff1d783f58d532a214a149f79e4efa46c56ee62c97592ef58` | 192px card / 48px color, gray and silhouette; authored only; native check after E18 |
| E19-A15 `charm.back_row` | `assets/items/d02/source.charm.back_row.png`; `assets/items/d02/source.charm.back_row.txt` | `d1d6a0a4a5da05000dd387207e9bc27f9fb098ad7e35feb15c214e799e0e872f` | 192px card / 48px color, gray and silhouette; authored only; native check after E18 |
| E19-A15 `charm.underdog` | `assets/items/d02/source.charm.underdog.png`; `assets/items/d02/source.charm.underdog.txt` | `5e299864fe901c59ac6d44e519b439f16344e8e22007e1df82e6c08cff4346d7` | 192px card / 48px color, gray and silhouette; authored only; native check after E18 |
| E19-A15 `charm.crown_jewel` | `assets/items/d02/source.charm.crown_jewel.png`; `assets/items/d02/source.charm.crown_jewel.txt` | `880d6b479cf49b2baa75e9296bfed431b1ce620e2d151d2f1537c80bcc84de88` | 192px card / 48px color, gray and silhouette; authored only; native check after E18 |

## Wave 4 — Glass native integration

E19-A16 reuses `source.pin.glass.png` and the five D01 identity resources
recorded above; no new or modified source image. `in_play.pin.glass` now attaches
under the actual pin body. The read-only saved break-row observer restores Wood
at the same body/slot. Native shop, inventory summary, binder, real Glass rack,
post-break and restored next-rack views: `artifacts/e19-a16/native/`. Diagnostic
close views use the same live bodies with a test-only camera move.

## Wave 4 — E20-V08 original ability effects and foley

Eight original vector glyph recipes reuse the final identity illustrations; no
external art or recordings. `tools/author_v08_effects.py` reads exact landed
D01/D02 IDs and emits recipes plus deterministic PCM through `author_foley.py`.
Reproduction parameters are also in `assets/effects/batches.json`. Glass, crack
and swish have separate original synthesis recipes; Hot Streak has a double-tap
pattern. Each WAV is mono 22,050 Hz / 16 bit, peak 0.48, 0.20–0.28 seconds.
Native playback, mute/volume, bounded mixing, causal and quiet cases are checked
in J12V08. Static reduced variants retain resolver counts and saved break slots.

| Batch / item | Original recipe | Resources | Audio SHA-256 |
|---|---|---|---|
| E20-V08 `charm.pin_counter` | `tally` / `paper`; 870 Hz parameter, 0.22s | `res://assets/effects/activation.charm.pin_counter.tres`; `res://assets/audio/sound.charm.pin_counter.wav` | `8a27f74c588c9a64b125dccd8a8fd3ebeead8b20e9986e822a1f0cb5f9e2312c` |
| E20-V08 `charm.hot_streak` | `flame_tally` / `wood`; 780 Hz parameter, 0.28s | `res://assets/effects/activation.charm.hot_streak.tres`; `res://assets/audio/sound.charm.hot_streak.wav` | `7bd86e68c0b5914d21f887cb722ea1d59f353566e2ce97a18fcb159bbf9b87ce` |
| E20-V08 `charm.last_stand` | `standing` / `wood`; 310 Hz parameter, 0.24s | `res://assets/effects/activation.charm.last_stand.tres`; `res://assets/audio/sound.charm.last_stand.wav` | `48330eb5372167d3f1576ddeffb82d84b084041e0ea714044f40eb35359a282a` |
| E20-V08 `charm.tip_jar` | `jar_drop` / `glass`; 1320 Hz parameter, 0.28s | `res://assets/effects/activation.charm.tip_jar.tres`; `res://assets/audio/sound.charm.tip_jar.wav` | `37388ef8d1568e6cec6052b71d940967d0a651d777c6f2bf6837b3119aba5389` |
| E20-V08 `charm.banana_ball` | `banana_strike` / `swish`; 630 Hz parameter, 0.28s | `res://assets/effects/activation.charm.banana_ball.tres`; `res://assets/audio/sound.charm.banana_ball.wav` | `b3e4c0f87ff68b9aa5175750ee253cabe386692f7f9d2ecd19574a6c966783df` |
| E20-V08 `charm.plumb_line` | `plumb` / `metal`; 860 Hz parameter, 0.2s | `res://assets/effects/activation.charm.plumb_line.tres`; `res://assets/audio/sound.charm.plumb_line.wav` | `6e1f3bb147563834d30ffab54d9ab28261ded74dd275651220a04d5f46c71d68` |
| E20-V08 `charm.glass_cutter` | `cutter` / `glass`; 2150 Hz parameter, 0.22s | `res://assets/effects/activation.charm.glass_cutter.tres`; `res://assets/audio/sound.charm.glass_cutter.wav` | `4117d3e29a078c9b9c9d075145bec81b0c0719a417aaebceb8ac3613fb44f050` |
| E20-V08 `pin.glass` | `crack` / `crack`; 1780 Hz parameter, 0.26s | `res://assets/effects/activation.pin.glass.tres`; `res://assets/audio/sound.pin.glass.wav` | `86a05c8189c47b480a3e6e7daf269a4cee4777ca882cb9af1393ae7de5f5522d` |

## Wave 5 — AV-C03-A original effects and retained identities

Crown Pin retains the original D01 identity; Crown Jewel and Split Specialist retain
the original D02 identity sets and E12 rarity treatment. No identity image edits.
`tools/author_c03_effects.py AV-C03-A` authors exact landed design IDs; vector
construction is in `ability_glyph.gd`. `author_foley.py` synthesizes original mono
22050 Hz, 16-bit PCM without samples, recordings or third-party material.
Crown uses brass-like resonance; Jewel uses a short inharmonic glass/gem accent;
Split uses a lower caliper tap. Crown zero is deliberately silent. Reduced-motion
and reduced-flash cues retain values and construction without animated movement.

| Item | Recipe / sound synthesis | WAV SHA-256 |
|---|---|---|
| `pin.crown` | `crown_last`; metal, 1180 Hz, 0.30 s; #e9c179; priority 3; peak 0.48 | `ac347a7a17551ba27b26c84c44e9035f21579878834151ff9c8c9f8541d88dca` |
| `charm.crown_jewel` | `jewel_last`; glass, 1660 Hz, 0.34 s; #d1b6e8; priority 3; peak 0.48 | `87bc6d101533ce1a29ea3b3ac79cf24e9bbb6cfc86cfe1ff7115510240e49d32` |
| `charm.split_specialist` | `split_leave`; metal, 640 Hz, 0.26 s; #b8d6d0; priority 2; peak 0.48 | `81603a66bb95eb7ca6752f97c162c8fa5483af4bfe31de68c78c2dda241f8c8f` |

Paths: `assets/effects/activation.<item-id>.tres` and
`assets/audio/sound.<item-id>.wav`. Native evidence: `artifacts/av-c03-a/`;
see `docs/handoffs/AV-C03-A.md` for purchase, binder, live rack and active/quiet checks.

## Wave 5 — AV-C03-B original effects and retained identities

Sweet Spot, Back Row and Underdog retain their original D02 identity resources.
Exact landed activation/sound IDs are authored by `tools/author_c03_effects.py
AV-C03-B`; glyph construction is in ability_glyph.gd. Native Back Row rack outlines
are cosmetic drawings from actual counted positions. No identity image edits.
Original deterministic mono 22050 Hz, 16-bit PCM; no samples or recordings. Sweet
Spot has a short glass-ring accent, Back Row a dry wood tap, Underdog a quiet
two-hit rising metal latch (0/55 ms, gains 0.65/1, second pitch ×1.045). Peak 0.48.

| Item | Recipe / sound synthesis | WAV SHA-256 |
|---|---|---|
| `charm.sweet_spot` | `grade_pair`; glass, 1490 Hz, 0.24 s; #a9d8d0; priority 2 | `99ffa00db94c6168c9942039653fef15f833589ae1a823a699f26b4f7856e604` |
| `charm.back_row` | `back_four`; wood, 530 Hz, 0.26 s; #d8c498; priority 2 | `57a1e8278ccfc734c8cfad1945633e74016175873beb970de4ba5188cb5b8bc9` |
| `charm.underdog` | `half_target`; metal, 470 Hz, 0.30 s; #c7c6df; priority 3 | `f4bcce135836cc1ebc4dae472eedef5c76e5eae1a05613362af948a4e1c831d0` |

Paths: `assets/effects/activation.<item-id>.tres` and
`assets/audio/sound.<item-id>.wav`. Native/64px evidence: `artifacts/av-c03-b/`.
Reduced motion/flash freezes the same grade, position or threshold construction.
Native text and resolver counts remain authoritative.

## Wave 6 — AV-C04-A identity, overlays, effects and sound

Brass Cap, Gilt Leaf and Keystone: original AI-generated pixel-art illustrations
from OpenAI image generation, 2026-10-29. The original RGBA PNG is retained
unchanged at `assets/items/d04/source.AV-C04-A.png`; its exact request is
`source.AV-C04-A.txt` in the same folder. No external sample, brand or reference
image was supplied. Generated work carries no claim of exclusive rights.

Source SHA-256: `0f7a0a7e6aa85a7166b57ade656e035702c79cf733f0ff20d0c326710ffe5c37`.

`tools/author_c04_art.py AV-C04-A` binds the six declared D04 IDs per item:
icon, card, rarity treatment, activation, sound and reduced motion. AtlasTexture
regions measure opaque object bounds, ignoring near-invisible alpha specks;
they do not edit or resample the PNG. No invented in-play design slot. Badge
views reuse the icon. Cosmetic meshes in `assets/items/d04/overlay.gd` are
original code-authored geometry: a small dome (side plate on Crown), partial
torn leaf, and a trapezoid plate with rivets. The leaf/stone patches sample
their exact declared icon views on tiny unshaded alpha-cut quads, retaining
material detail in the dark lane without adding lights or recolouring the host. No collision shapes or host edits.

Original vector cues: dome/+Mult, torn edge/after-bank coin, counted trapezoid
and actual fallen-slot outlines in the rack diagram.
All amounts, counts, repeated sources and phases come from resolver events.
Original deterministic synthesized mono 22050 Hz, 16-bit PCM; no recordings or
samples. Native audio-start assertions and four-voice limits are verified by
JAVC04A; this is not a physical-device listening claim.

| Item | Recipe / synthesis | WAV SHA-256 |
|---|---|---|
| `pin_mod.brass_cap` | `cap_tick`; metal, 1060 Hz, 0.19 s; priority 2; peak 0.48 | `793f50650cc4882b353b488f160630633a8346aa5debea46be3a4bdf95993cd4` |
| `pin_mod.gilt_leaf` | `leaf_coin`; soft paper plus one 1180 Hz coin tick at 70 ms, 0.25 s; priority 2; peak 0.48 | `047942914b8cede99fe0090baa418445384be9fcfb6a910fc37861a53566d137` |
| `pin_mod.keystone` | `key_count`; wood, 420 Hz, 0.28 s; priority 3; peak 0.48 | `56a408d3cc96fcd093e32a1237149c68d78adbd3c97948c8daf8859204493ecd` |

Identity resources: `assets/items/d04/<design-asset-id>.tres`. Recipes:
`assets/effects/activation.<item-id>.tres`; sounds:
`assets/audio/sound.<item-id>.wav`. Native and 32/64/192px, grayscale/silhouette,
normal/reduced captures: `artifacts/av-c04-a/` (ignored, never committed).
See `docs/handoffs/AV-C04-A.md` for the verification record and scope.

## Wave 6 — AV-C04-B identity, overlays, effects and sound

Chalk Grip, Spin Wax and Coin Slot: original OpenAI-generated pixel-art source,
2026-10-29. Original PNG retained unchanged at
`assets/items/d04/source.AV-C04-B.png`; exact prompt beside it as
`source.AV-C04-B.txt`. No external reference image, recording, logo or sample.
No exclusive-rights claim. Source SHA-256: `2b0e8a6b267c8a3ed5b0bb788a3ae56f471e726dd240f32841c87681f8fc44ed`.

`tools/author_c04_art.py AV-C04-B` measures opaque bounds in the three object
regions and authors the exact six D04 IDs per item, without editing/resampling
the PNG. Host badges reuse the icon; no in_play ID is invented. Original small
3D marks: seven chalk flecks in a broken crescent, two segmented wax strokes,
a tiny surface-aligned slot patch sampling the declared icon atlas. Base host
material, holes, emblem, silhouette and collision are untouched. The committed
curved Wax roll adds a narrow segmented secondary accent beside the existing
trail; straight, reduced-motion/flash or disabled effects suppress that accent.

Original vector cues: spare chalk flecks/+2, paired curve ticks/+4, slot/coin/$2
after bank. Counts/conditions/awards are resolver-owned. Original deterministic
mono 22050 Hz, 16-bit PCM: dry chalk scrape, rubbed-wax sweep with a late tick,
single metal coin clink. Peak 0.48; no recordings or borrowed samples.

| Item | Recipe / synthesis | WAV SHA-256 |
|---|---|---|
| `ball_mod.chalk_grip` | `chalk_pair`; paper, 650 Hz, 0.18 s; priority 2 | `0d25f981c003f8a0c3c271fe9ba2b7e324a87da872f4a378f9575b7d275cad12` |
| `ball_mod.spin_wax` | `wax_curve`; swish, 980 Hz, 0.24 s; priority 2 | `65fd16d30f3a9fdeca5f94d14411db582f3b655582e70b535e7f839b0a985b87` |
| `ball_mod.coin_slot` | `slot_coin`; metal, 1360 Hz, 0.23 s; priority 2 | `bf631c46a48f1c366132b1126144f4dcacdbcabd71a9820ceb3f5d61e6873638` |

Resources: `assets/items/d04/<design-asset-id>.tres`,
`assets/effects/activation.<item-id>.tres`, `assets/audio/sound.<item-id>.wav`.
Native/inspector/host and contact evidence: `artifacts/av-c04-b/` (ignored).
Handoff: `docs/handoffs/AV-C04-B.md`.

## Wave 6 — AV-C04-C identity, overlays, effects and sound

Echo Charge and Lantern: original OpenAI-generated pixel-art source, 2026-10-29.
Original RGBA PNG retained unchanged at `assets/items/d04/source.AV-C04-C.png`,
with exact prompt in `source.AV-C04-C.txt`. No external reference image, sample,
recording, brand or exclusive-rights claim. Source SHA-256:
`d4940fa3230e8f9960b5ddc44911d1b733f87582266aa8927812520b7d22cee3`.

`tools/author_c04_art.py AV-C04-C` binds the twelve exact D04 IDs without PNG
edits/resampling. Open silver/sea-glass double clasp versus the whole Echo Ball;
handled rectangular lantern versus Hot Streak's free flames or Investor's
hourglass. 32/64/192px grayscale/silhouette comparisons live in JAVC04CC.
Echo's cosmetic host patch samples its exact icon region on a small surface-aligned
quad. Lantern uses matched lit/unlit AtlasTexture quads, switched by the actual
knockdown tracker. Its unlit source is an OpenAI image edit of that same source,
retained unchanged as `source.AV-C04-C-unlit.png` with prompt beside it. The
helper `state.pin_mod.lantern.unlit.tres` is an internal state view, not a new
catalogue/design slot. Both states preserve the illustrated patina and handle. Unlit source SHA-256:
`9078569783e2d91f8b6cb06efc5138dad63a5f9657be1cbd9187d1c483ef4a2f`.
Neither attachment changes host materials, collision, mass, input or scores.

Original vector cues: open paired rings and the actual repeated pin's rack link;
handled count frame with the actual standing slots outlined. A granted repeat
without a scoring event has no invented success cue. Repeats preserve original
host cues and deferred income; ordinal repeat indices are not displayed as extra
Charge uses. Reduced motion/flash holds the same slot/count information static.

Original deterministic mono 22050 Hz, 16-bit PCM, peak 0.48, no recordings or
borrowed samples. Charge has two glass/metal resonances, the second delayed 95 ms
at 0.55 gain; Lantern has a short dry wick crackle without a looping hiss.

| Item | Recipe / synthesis | WAV SHA-256 |
|---|---|---|
| `ball_mod.echo_charge` | `charge_link`; glass 880 Hz, 0.38 s; priority 3 | `fba26fc618a642b69c2eb42988f9a8c838ed37dbd6ab096c443dd7809ae25850` |
| `pin_mod.lantern` | `lantern_count`; paper 420 Hz, 0.30 s; priority 2 | `cb5b2d45fe4d6bb913d248ba2a80726f876ad16249d0c12d342c0fbd3984895f` |

Resources: `assets/items/d04/<design-asset-id>.tres`,
`assets/effects/activation.<item-id>.tres`, `assets/audio/sound.<item-id>.wav`.
Native/contact evidence is ignored under `artifacts/av-c04-c/`; verification and
current completion status are in `docs/handoffs/AV-C04-C.md`.

## E22-L01-ART — House League theme (Wave 6)

Original OpenAI-generated environment atlas retained byte-for-byte at
`assets/leagues/house/source.environment.png`; exact prompt is beside it as
`source.environment.txt`. Nine 512-pixel-wide architectural bays in a
1536×1024 source: worn club arch, restored slatted bay, service gallery, vintage
truss room, star-tile colonnade, brass mezzanine, walnut trophy gallery, grand
House hall, and a separate Championship double arch. No borrowed art or baked
lettering. Source SHA-256:
`573ff51c98fe50e35fd2d64330be8dda18f68298f25d9a9f45bee3a68fe931a7`.
AtlasTexture views inset two pixels avoid cell bleed; original PNG pixels are
unchanged. Native ivory/brass signs carry exact Division numbers and Championship.

`assets/leagues/house/manifest.json` maps 30 stable IDs: nine backdrops, nine
signage resources, nine cosmetic environment scenes, two lane ShaderMaterials
and one music stream. All resources live under `assets/leagues/house/`.
`tools/author_house_theme.py` reproduces the bindings and music. Environment and
lane code is original: nearest-filtered wall art, depth-tested native signs,
world-meter wood grain, static oil sheen and a matte/scuffed dry backend. Lane
boundaries come from LaneSpec (12.192 m oil end, 17.288 m deck start). No collision,
physics, League-state or catalogue-completeness writes.

Original composition `music.league.house.after_hours.wav`: 16 bars at 90 BPM,
42⅔ seconds, stereo 22050 Hz 16-bit PCM. FM electric piano, original four-phrase
melody, soft synthesized bass and kick, synthesized brush/hat noise; deterministic
seed 220601. Circular release tails and short stereo delays preserve the loop
seam. No samples, recordings or borrowed composition. PCM peak 0.679993,
RMS 0.134105, absolute DC below 0.000007, seam delta 0.003449 (below the ordinary
maximum adjacent delta 0.101868). WAV SHA-256:
`16624aef039e137ef0d1608434aa4d3d07e1364a932d4a0b9a456f503708dc7e`.
Godot WAV importer forward-loop mode is **2** (importer mode 1 disables looping);
loaded AudioStreamWAV reports LOOP_FORWARD. Native player controls and wrapping
are tested; Dummy audio does not establish speaker/headphone listening quality.

Preview: `src/presentation/house_theme_preview.tscn`; native J22L01ART covers all
nine rooms, exact signs, both lane finishes, portrait/landscape controls, static
reduced presentation and music. Evidence remains ignored in
`artifacts/e22-l01-art/`. Integration contract and limits:
`docs/handoffs/E22-L01-ART.md`. Live House integration belongs to Claude in Wave 8.

## Wave 7 E21-R03/R04 rule-seal checkpoint

Original authored SVG pixel geometry; no external source, generated-image service,
samples or third-party licence. Portraits are not delivered at this checkpoint.

| Batch / rule | Source | SHA-256 | Presentation |
|---|---|---|---|
| E21-R03 / `boss_rule.house_rules` | `assets/rivals/rules/house_rules.svg`; brief `docs/art/briefs/E21-R03.md` | `d17d54d7937712580eaf77241646dfc814872e5bc8ae5cd431e1a17798973396` | 64px authored / 32px nearest; static reduced motion; J03C05 |
| E21-R04 / `boss_rule.house_pins` | `assets/rivals/rules/house_pins.svg`; brief `docs/art/briefs/E21-R04.md` | `9f9ec48ad51dc3666c9b072bdcd4cfa7c00dd1bab2ca4a5bfc491a0c57f84a29` | 64px authored / 32px nearest; static reduced motion; J03C05 |

## Wave 7 E21-R03/R04 character production

Original generated character art, no external references. The Proprietor's first
source is retained for the correction provenance; corrected source is the runtime
atlas. Old Lou uses the unchanged generated atlas. Runtime atlas regions preserve
source pixels. No new House item artwork or reward flags are included.

| Batch / identity | Source and prompt | SHA-256 | Native evidence |
|---|---|---|---|
| E21-R03 / `rival.proprietor` | `assets/rivals/proprietor.png`; `docs/art/briefs/E21-R03-prompt.txt` | `f0ff2275234fd3dc0af05e2f3ff4e4dc42af06092ce9aa7d3514f6de046fb77a` | J21RC 180/72px contacts; J21R03 native intro/reaction/defeat; portrait/landscape |
| E21-R04 / `rival.old_lou` | `assets/rivals/old_lou.png`; `docs/art/briefs/E21-R04-prompt.txt` | `d845c710cb517edff4476fed6bf3d61750d88768fc06a90cb75d8fe2ed8e52a8` | J21RC 180/72px contacts; J21R04 native intro/reaction/defeat; portrait/landscape |

Proprietor first source: `assets/rivals/sources/E21-R03-initial.png`, SHA-256
`03d27dc4e41730aa8855913a137ea423df02a7195d552abd610eb3f06d15fdb1`. The correction prompt is retained with
the original prompt. No source image was manually repainted.

Original cosmetic lane geometry: brass key bows/teeth for the Proprietor and
wood-grain rail inserts/pegs for Old Lou in `rival_lane_art.gd`. All geometry sits
outside the playing surface and contains no collision bodies. Existing Custodian
art is reused for the exact `rival.custodian_champion` manifest entry; no campaign
IDs are aliased. No new audio is claimed by this portrait/rule-badge batch.

## AV-C06 Nudge chooser checkpoint

Original Godot UI geometry in `src/presentation/tactic_sheet.gd`: ten numbered
rack spots, filled source choices and outlined legal destination choices. No
external art, audio or new catalogue asset slots. J03C06 exercises the original
list and the diagram through real taps; the chooser capture is kept only under
ignored `artifacts/e18-c06/rendered/c06_nudge_chooser.png`. Activation, sound and
remaining tactical treatments are not delivered by this checkpoint.

## AV-C06 tactical activation and frame treatments

Three original procedural PCM cues (no recordings/samples), peak normalized to
0.48, routed through the existing bounded mixer and its mute/volume controls:

| Item | Recipe | Reproduction command |
|---|---|---|
| consumable.nudge | `assets/effects/tactical_nudge.tres`: teal local rings with the existing Nudge identity | `python3 tools/author_foley.py tactical_nudge wood 840 0.22` |
| consumable.reserve_call | `assets/effects/tactical_reserve_call.tres`: brass exchange tickets with existing card identity | `python3 tools/author_foley.py tactical_reserve_call swish 620 0.35` |
| consumable.rule_waiver | `assets/effects/tactical_rule_waiver.tres`: lavender cancellation strokes with existing waiver identity | `python3 tools/author_foley.py tactical_rule_waiver paper 430 0.28` |

The corresponding `assets/audio/tactical_*.wav` files are generated by those
commands. Original presentation geometry and read-only saved-action adapter:
`src/presentation/tactical_art.gd`. Static reduced-motion cues, a persistent
frame-only reserve marker, movement annotation and framed/crossed waived badge.
The existing E19 D01 icon/card/rarity/reduced-motion identities are reused.
J03C06 captures each card's native cue and marker, the Nudge chooser, resumed swap,
and next-frame reset. No subjective audio listening or mobile gate is claimed.

## AV-C07-A upgrade identity checkpoint

Original generated three-object source, no external references. Prompt:
`docs/art/briefs/AV-C07-A-prompt.txt`; source:
`assets/items/d06/source.AV-C07-A.png`. SHA-256:
`c75403ab1a568c09392eb0d25a75694edcf9c2c7181bc86794cf2cf832037a60`.
Source pixels retained unchanged; runtime atlas boundaries at x=0/744/1490/2172
separate Punch Card, Pin Caddy and Clearance Tag without image repainting.

Four slots each: icon, card, rarity_treatment, reduced_motion. Original license
frame geometry uses a brass top rail and opposite clipped corners, with a
stronger uncommon edge for Clearance Tag. Full-size card and static small views
share the exact original object identity. JAVC07AC produces 180px/48px contacts.
No activation/audio or completion flags are claimed in this checkpoint. Named
shop treatments remain pending. Six-upgrade briefs are in E17-D06.md.

## AV-C07-A upgrade activation and shop treatments

Original procedural PCM, no recordings or external samples; peak 0.48. Reproduce:
- `python3 tools/author_foley.py sound.shop_upgrade.punch_card paper 850 0.24`
- `python3 tools/author_foley.py sound.shop_upgrade.pin_caddy wood 420 0.32`
- `python3 tools/author_foley.py sound.shop_upgrade.clearance_tag metal 1180 0.22`

Recipes: `assets/effects/activation.shop_upgrade.{punch_card,pin_caddy,clearance_tag}.tres`.
Existing illustrated identities combine with ticket/brace/coin cues, static in
reduced motion, routed through shared effects/mute/volume controls. Original
shop geometry in `upgrade_art.gd`: punched-card reroll icon/free label; illustrated
caddy with an added third pocket; red tags with struck-through original prices
beside authoritative current prices. Ownership observation is read-only; restored
ownership does not replay audio. J03C07 supplies actual native captures and checks.

## AV-C07-B — Savings Book, Extra Shelf, Spotlight Sign

Original generated three-object source, no external references. Exact prompt:
`docs/art/briefs/AV-C07-B-prompt.txt`. Unchanged source:
`assets/items/d06/source.AV-C07-B.png`, SHA-256
`d88ea4a291ca7f9b29065cc45c018a34ee3be01d7cd522d01e740f5e394d8192`.
Runtime atlas boundaries x=0/744/1490/2172 retain the original pixels. Icon,
card and static reduced-motion slots use these objects. Original license frames
retain the brass top rail and clipped opposite corners; uncommon and rare have
successively stronger edges, supplemented by written/symbolic rarity labels.
JAVC07BC captures 180px and 48px identities.

Original deterministic PCM foley, no recordings or external samples, peak 0.48:
- `python3 tools/author_foley.py sound.shop_upgrade.savings_book paper 620 0.30`
- `python3 tools/author_foley.py sound.shop_upgrade.extra_shelf wood 310 0.34`
- `python3 tools/author_foley.py sound.shop_upgrade.spotlight_sign metal 1460 0.28`

Matching `assets/effects/activation.shop_upgrade.*.tres` recipes use tabs,
braces and rings around each identity, static with reduced motion. The existing
bounded mixer supplies volume/mute; restored ownership remains silent.
Read-only `upgrade_art.gd` adds a passbook beside settlement, the authoritative
interest-cap constants, a sixth shelf lip and the existing Extra Shelf label,
and spotlight identity above brighter rarity borders. No pricing, stock,
settlement or save logic changes. J03C07 captures each activation and the next
shop's settlement and stock. No subjective listening or phone gate is claimed.

## AV-H1-A — identity checkpoint

Original generated art, no external references. Exact prompt:
`docs/art/briefs/AV-H1-A-prompt.txt`. Source retained unchanged at
`assets/items/d07/source.AV-H1-A.png`, SHA-256
`38943301165236b0d3cc073e3a6028bf796c57bbc8509326c1bdebcea94fc1cd`.
Atlas cells are 724 square at x=0/724/1448. Head Pin's crown-less apex pin,
Wood Grain's walnut plank and Opening Act's raised curtains share their original
identity between icon, card and reduced-motion slots. Existing common Plumb Line
and uncommon Sweet Spot frame geometry is reused for category consistency.
JAVH1AC produces 180px/48px contacts. J03C08 buys and scores all three natively.
This checkpoint delivers no activation, sound or counted/conditional treatment;
artwork and effects_audio remain false. Briefs specify the pending resolver-driven
requirements. No screenshots or third-party samples are added.

### AV-H1-A activation/audio resource checkpoint

Original procedural PCM, no recordings or external samples, peak 0.48. Reproduce:
- `python3 tools/author_foley.py sound.charm.head_pin wood 740 0.22`
- `python3 tools/author_foley.py sound.charm.wood_grain wood 360 0.30`
- `python3 tools/author_foley.py sound.charm.opening_act swish 960 0.32`

`activation.charm.{head_pin,wood_grain,opening_act}.tres` use isolate/tabs/brace
geometry with the existing original identities. Existing ability director and
bounded mixer consume the slots; reduced motion uses static geometry. This
checkpoint does not claim the pending counted/conditional presentation needs
or per-item native cue assertions. Completion flags stay false.

### AV-H1-A resolver-driven display checkpoint

Original read-only geometry: Head Pin projects position 1 from its eligible
resolver event into the existing rack highlight; Wood Grain draws one short
grain stroke per event count (bounded by the ten-pin rack); Opening Act's 48px
marquee uses the authoritative match_frame to select lit/dim states. Static
geometry respects the existing reduced-motion path. No simulation/rule edits.

### AV-H1-A completion evidence

J03C08 now captures original native score cues: position-1 Head Pin highlight,
ten- and seven-count Wood Grain marks, and Opening Act's lit/dim marquee.
Assertions compare counts to fallen Wood Pins and test silent skip/mute adapter
paths without rebanking. The three artwork/effects_audio flags are enabled only
after successful native headless/rendered verification. Handoff: AV-H1-A.md.

## AV-H1-B — Open House, Strike Fund, Holdouts

Original generated identities, no external references. Exact prompt:
`docs/art/briefs/AV-H1-B-prompt.txt`. Unchanged source:
`assets/items/d07/source.AV-H1-B.png`, SHA-256
`6c9ab627a9861fda6b9ee7d966466d79ab759d0cf2fede2974a84444d9d393e8`.
Three 724px atlas cells at x=0/724/1448. Common Charm frame reused from Head Pin.
JAVH1BC captures card/icon/static identity at 180px/48px.

Original deterministic PCM, no recordings/external samples, peak 0.48:
- `python3 tools/author_foley.py sound.charm.open_house wood 510 0.28`
- `python3 tools/author_foley.py sound.charm.strike_fund metal 1320 0.24`
- `python3 tools/author_foley.py sound.charm.holdouts wood 290 0.30`

Original glyph geometry: hinged door over identity, one falling coin, and one
folded-arm pin figure per resolver standing count. Existing ability event
projection supplies trigger phase/count/amount; no rules are changed. Static
reduced-motion poses and shared mixer controls reused. J03C08 captures native
cues and checks open/strike conditions, after-bank income, standing count and
silent skipped/muted presentation fixtures. No subjective listening claim.

## AV-H2-A — resource checkpoint

Original generated Trophy Case, Corner Pockets and Late Rally identities, no
external references. Exact prompt: docs/art/briefs/AV-H2-A-prompt.txt.
Unchanged source: assets/items/d08/source.AV-H2-A.png, SHA-256
823276bc66584d605aeaa7a4952c4e358f8beda7ff0179e562be36db0f341523.
Atlas cells: 724px squares at x=0/724/1448. Existing uncommon Opening Act frame
reused. JAVH2AC captures 180px/48px identity views.

Original deterministic PCM, no recordings or external samples, peak 0.48:
- `python3 tools/author_foley.py sound.charm.trophy_case metal 1040 0.30`
- `python3 tools/author_foley.py sound.charm.corner_pockets wood 560 0.22`
- `python3 tools/author_foley.py sound.charm.late_rally metal 1680 0.26`

Activation resources use existing growth/isolate/clock geometry and the new
identities. Existing resolver adapter and bounded mixer consume them; reduced
motion is static. J03C09 records native cue history and captures. This is not a
claim that the saved trophy-card count, corner-position overlays or conditional
score/half-target display are finished. Both flags remain false. No subjective
listening or mobile validation claim; no screenshots committed.

### AV-H2-A stateful cards and rack treatment

Original presentation geometry in house_count_cards.gd and trophy_marks.gd:
small glass display with bounded cup marks and an explicit saved trophy count;
pre-bank snapshot during scoring, revealing growth only at its after-bank row;
separate saved count card in the shop. Restored ownership does not replay growth.
Late Rally shows pre-bank score / half target with a lit/dim identity and explicit
ON/off text. Corner Pockets projects counted rack positions and draws dark pocket
rims around their existing numbered circles. All state is read-only. The new
cup cue falls into place at the resolver's growth event and is static in reduced
motion. No rule, economy, persistence or theme-binding changes.

## AV-H2-B — Clean Pickup, House Special, Front Line

Original generated identities without external references. Prompt:
docs/art/briefs/AV-H2-B-prompt.txt. Unchanged source:
assets/items/d08/source.AV-H2-B.png, SHA-256
3d42eb0728679baaf64da5c7c4fbb1d222a3c94942931d47f39cfca111ab0a1b.
724px atlas cells at x=0/724/1448. Existing uncommon/common Charm frames reused.
JAVH2BC captures the 180px/48px contact.

Original deterministic PCM, no external samples/recordings, peak 0.48:
- `python3 tools/author_foley.py sound.charm.clean_pickup swish 580 0.30`
- `python3 tools/author_foley.py sound.charm.house_special wood 820 0.26`
- `python3 tools/author_foley.py sound.charm.front_line metal 440 0.30`

Original presentation geometry: straight per-roll dustpan trails; chalkboard
with exact existing ball.house icon; three native rack shields flattening only
at counted positions. Conditions/counts come from resolver facts and frame rolls.
Shared mixer/reduced motion/flash controls reused. J03C09 captures real cues and
checks straight spare/all-House strike/count positions plus silent skip/mute.
No subjective audio listening or phone gate claimed. No screenshots committed.

## Wave 9 / UI-A1-A — House playing cards

- `assets/ui/cards/build_frames.py` and its fourteen SVG outputs: original
  Codex-authored geometric vector masters, written for Roguewood. Five distinct
  material frames, reversible back, Value/Mult/money symbols, five category marks.
  No external icon, font, texture or brand assets. Reproducible from the script.
- Existing item card resources are referenced unchanged (House Ball, Ruby Pin,
  Crown Jewel, Nudge, Spotlight Sign); their original provenance remains in the
  earlier ledger entries. No catalogue asset slots or completeness flags changed.
- `src/presentation/ui_a1_preview.*`: standalone composition using live labels
  and existing illustrations. Engine fallback typography remains provisional;
  licensed pixel font and panel kit belong to UI-A1-B.
- Static card material target only: dynamic foil/reveal is UI-A2, game integration
  UI-1. Native JUIA1 portrait/landscape captures are generated evidence, not source
  assets, and must never be committed. See `docs/art/ui/UI-A1.md` for dimensions.

## Wave 9 / UI-A1-B — House frame kit and typography

- `assets/ui/house/{hud,shop,slip,menu,panel}.svg` and matching StyleBoxTexture
  resources: original Codex-authored nine-slice geometry, E11 House palette,
  walnut/brass rails, ivory studs, bevels and paper perforation marks. Original
  `corner.svg` and `divider.svg` ornaments; generated reproducibly by
  `assets/ui/house/build_kit.py`. No third-party frame or icon assets.
- New `ui.house.*` bindings in `assets/ui/house/manifest.json`; existing House
  League asset IDs/bindings untouched. Five fixed-corner, tiled-rail resources.
- `assets/ui/fonts/PixelifySans.ttf`: unmodified Pixelify Sans variable font,
  Copyright 2021 The Pixelify Sans Project Authors
  (https://github.com/eifetx/Pixelify-Sans). SIL Open Font License 1.1 permits
  redistribution with the licence; full unmodified licence accompanies it as
  `OFL.txt`. Retrieved 2026-11-04 from
  `https://raw.githubusercontent.com/google/fonts/main/ofl/pixelifysans/PixelifySans%5Bwght%5D.ttf`
  and the same directory's `OFL.txt`. Font SHA256
  `9ba86cd010a4de309d263ceff8e8044092c9db7efda869620cb9ff1c4389e8a5`;
  downloaded licence SHA256 `b66ba46f511a851ab09998b5a5a9fdbb102545a3864cb993095e1745996873a7`.
  Repository licence has LF line endings and trailing whitespace removed, with
  all licence text preserved; SHA256 `62247d172c6173c3deaa58dc9e5e77d7942977048281a40e68fd766c4168e582`.
- The new standalone UI composition reuses existing House room/lane/equipment
  resources and Session A illustrations without modifying those sources. Scores
  and shop state are static composition samples; no production UI integration.
- JUIA1 produces ten native captures, never committed. Typography and frame
  target checked at 720×1280 and 1280×720. Physical-phone approval and UI-1/UI-2
  integration are separate. No catalogue completeness flags changed.

## Wave 9 / AV-H3-A — Spare Ball, Workhorse, Oak Pin

- `assets/items/d09/source.AV-H3-A.png`: original built-in generation from
  `briefs/AV-H3-A-source-prompt.txt`, no external image/brand reference. Unchanged
  RGBA 1536×1024 source (not a game capture), SHA256
  `27712a8deb269fbf5a427669df1bf47a0cfc5407526bfdabe2a29c5217b32662`.
  Generated output; no exclusive-copyright or independent legal-clearance claim.
- Card/icon/static reduced AtlasTexture views: Spare Ball (0,260,540,560),
  Workhorse (540,260,536,560), Oak Pin (1100,0,436,960). Existing common-frame
  style copied unchanged; all seven slots per item now bind to real resources.
- Original `equipment.gdshader`: fixed world-oriented Spare stripe; rotating
  oxblood scuffs/shield; tighter dark oak grain and walnut bands. `oak.gd` and
  its scene add only a visual mesh and contact-triggered damped follow-through;
  no physics writes. Reduced motion/flash suppresses that motion.
- Original glyph additions: parallel Spare guides, exactly one Workhorse tally
  per resolver event.count, damped hardwood arc. Native score log remains the
  numeric authority; counts are never animation-derived.
- Original sample-free deterministic PCM via the existing author_foley.py:
  `sound.ball.spare_ball rubber 660 0.24`, `sound.ball.workhorse wood 240 0.32`,
  `sound.pin.oak wood 170 0.46`. Mono 22050 Hz, peak 0.48; bounded shared mixer,
  mute and skipped-step semantics retained. Native audio dispatch checked;
  subjective speaker/headphone listening and phone certification not claimed.
- J03C10 normal/reduced captures and JAVH3AC native card/icon/effect contact
  inspected before both flags were set on these three items only. No AV-H3-B,
  E17-D10 or House League bindings changed. Captures remain ignored artifacts.


## Wave 9 / AV-H3-B — Tin Pin, Spare Jar, Consolation Prize

- Original built-in image generation, no external image or brand reference:
  `assets/items/d09/source.AV-H3-B.png`, unchanged 1536×1024 source, SHA256
  `37e78c9db397c3ba9551068b335fe1c7b4766b917491f79029d8e8c959571b62`.
  Prompt retained in `briefs/AV-H3-B-source-prompt.txt`. Generated output; no
  exclusive-copyright claim. Earlier haloed drafts were discarded. The final
  illustration intentionally has a dark House ground, not transparent cutouts.
- Atlas regions: Tin (32,32,416,896); empty Spare Jar (492,160,504,736);
  Consolation Prize (1032,48,480,880). Card/icon/reduced views share these
  unchanged source regions. Common rarity frames reuse the existing style.
- Original tin.gdshader adds metal patches, petrol rings, seam and visual-only
  dents. Original glyphs add surviving-frame coin, earned pin drop and fastened
  ribbon. Spare Jar live marks/counts read frame snapshots and revealed resolver
  events; an empty illustration avoids a baked-in count. No House bindings changed.
- Original sample-free PCM from author_foley.py: `sound.pin.tin metal 950 .42`
  (three taps at 0/65/140 ms), `sound.charm.spare_jar glass 1250 .34`,
  `sound.charm.consolation_prize cloth 430 .24`. Mono 22050 Hz, peak 0.48;
  shared bounded mixer and mute/skip semantics. No licensed samples added.
- Native evidence: J03C10 and JAVH3BC, headless/rendered. Completion and exact
  results are in handoffs/AV-H3-B.md; screenshots remain ignored artifacts.

## Wave 10 / UI-A1-C — side-space and screen compositions

Original deterministic procedural source `assets/ui/backdrops/house.gd`: sparse
pixel stars and local constellation groups, with static reduced states. No image
model, external artwork, font or sound source added. The revision scene reuses
existing House environment, lane, item illustrations, card frames and licensed
Pixelify Sans. House League IDs and bindings are unchanged. Compact faces use
actual catalogue rarity. All scene captures are ignored artifacts, never assets.

UI-A1-C follow-up with UI-A2: denser 240-point star layer and original schematic
line drawings of Orion, Cassiopeia, Cygnus and Ursa Major's Big Dipper asterism.
Hand-authored normalized points/edges, no downloaded star chart or external image.

## Wave 10 / UI-A2 — House materials and final action icons

Original `assets/ui/materials/house_foil.gdshader`: controlled-phase masked
brass, sea-glass, violet and engraved prism overlays, with static reduced states.
No external shader or texture source. `build_materials.py` reproduces ten .tres
bindings, the league-keyed manifest and nine original 32px action icons under
assets/ui/icons. Existing eight UI-A1 score/category icons and five House frame
masters are reused unchanged. No external font, image or audio added. Future
League frames explicitly fall back to House; their art is not claimed.

### AV-H4-A — House throw tacticals (Wave 10)

- Original generated identity atlas: `assets/items/d10/source.AV-H4-A.png`.
  Created for Roguewood with OpenAI image generation, 2026-11-06; unchanged
  source, no third-party images, trademarks or sampled material. Prompt: three
  isolated pixel-art columns on House ink — doubled ivory/teal bowling pin,
  pointing ivory bowling glove toward the pocket, blank brass-clipped tally
  clipboard with pencil. Ivory, petrol, brass and walnut; no baked counts/text.
- AtlasTextures: card/icon/reduced for Double Take, Called Shot, Pin Count;
  464–512×700 source regions. Original Common/Uncommon StyleBoxFlat frames.
- Original GDScript event projection and bounded cue/rack drawing, plus three
  activation resources. No asset IDs or House environment bindings replaced.
- Original deterministic PCM: `sound.consumable.{double_take,called_shot,pin_count}.wav`;
  author_foley.py wood 380/.35, metal 880/.32, paper 450/.22 respectively.
  Double Take has two taps at 0/.095 s; all normalized to .48 peak. No samples.
- Native evidence is generated under artifacts/av-h4-a and artifacts/e18-c11,
  never committed. Completeness is recorded only after those checks pass.

### AV-H4-B — Cleanup Crew and Lucky Seven (Wave 10)

- Original OpenAI-generated atlas, 2026-11-06:
  `assets/items/d10/source.AV-H4-B.png`, unchanged. Prompt: two isolated premium
  pixel-art objects on House ink, a crew of three straw brooms with walnut/brass/
  petrol details and fallen miniature pins; ivory/brass die with clover side,
  blank front face and lucky coin. No external IP, third-party art or baked counts.
- Original AtlasTexture card/icon/reduced resources (768×900, 720×800), Common
  frames, two activation resources and counted GDScript drawing. Live numeral
  and leave caption are presentation of resolver/committed-frame data.
- Original deterministic foley from author_foley.py: sound.charm.cleanup_crew,
  swish 260/.48; sound.charm.lucky_seven, wood 720/.36, taps at 0/.055/.12 s.
  Mono 22050 Hz PCM, .48 peak, no samples. Shared bounded mixer unchanged.
- Evidence: artifacts/av-h4-b/contact and artifacts/e18-c11; never committed.

## UI-A3 — numeral legibility (2026-11-10)

`assets/ui/fonts/PixelifySans.ttf` is now an OFL 1.1 derivative of the font
recorded in UI-A1 above, internally named **Roguewood Numerals**. Codex authored
original curved `two` and `five` outlines; all other outlines and advance widths
are retained. Their old gvar outline deltas are removed. The resource filename
is retained for existing Godot preloads, not used as the derivative family name.
`docs/art/ui/patch_numerals.py` records the source geometry and transformation.
No external donor font or generated image is used.

The original copyright and OFL.txt remain intact. OFL 1.1 requires modified fonts
to avoid declared Reserved Font Names without permission; the bundled header
has no RFN declaration. The internal family and PostScript names are renamed
anyway. The modified font remains OFL 1.1, including the new contours.
Source SHA256: `9ba86cd010a4de309d263ceff8e8044092c9db7efda869620cb9ff1c4389e8a5`.
Patched SHA256: `9e38d077f2679e2f7587b360ae3afbd97b03e84baf87a827ab1ef231971b9f68`.
See docs/art/ui/UI-A3.md and docs/handoffs/UI-A3.md for application and evidence.

## E21-R05 — Slick and four plaques (2026-11-11)

Original OpenAI image generation for Roguewood, with no external reference or
donor artwork. Brief, prompt record, cell order and extraction rectangles:
`docs/art/briefs/E21-R05.md`. Portrait atlas `assets/rivals/slick.png` is the
unaltered generated source: SHA256
`f0a18fa78271648fac687dba5d3c29ee964554ee2b0a28ec765b62d42b8fa085`.
Six poses bind to exact `rival.slick`; idle/entrance/reaction and reduced-motion
presentation reuse the existing HUD, with no rule or dialogue changes.

Original four-plaque source `assets/clubhouse/sources/E21-R05-plaques.png`:
SHA256 `0f59eba5ac32e672f89ab4e7ddf50f262514a35931f570583adbbe0d4ee085f7`.
Mechanical crops provide `plaque.slick`, `plaque.proprietor`, `plaque.old_lou`
and `plaque.custodian_champion`, resolved by the existing Clubhouse filenames.
No resizing or paint edits after generation. Source retained for provenance.

`assets/rivals/rules/oil_slick.svg` is original authored vector pixel geometry,
reusing the established House seal enclosure and adding a can/drop silhouette.
It is static and independent of portrait identity, including champions. No new
audio, item art, lane art or Neon theme completion is claimed by this batch.

## E21-R06 — Laser Lena (2026-11-11)

Original OpenAI image generation for Roguewood, no donor art or external
references. Brief/prompt record: docs/art/briefs/E21-R06.md. Generated sources
ship unaltered: `assets/rivals/laser_lena.png` (six-cell 1536×1024 atlas), SHA256
`220648914929b04531adf0f9fd1075af48ff45b11f9fe14e492341b0d954df88`;
`assets/clubhouse/plaque.laser_lena.png`, SHA256
`b8ea18d4ae848867460f93b32f889f9510ed844027006d342689616d8ad4acec`.
No cropping, resampling or paint edits. Exact rival and plaque filename bindings.
Existing HUD motion/reduced motion applies to every authored expression.

`assets/rivals/rules/narrow_lane.svg` is original authored geometry, reusing the
established brass seal enclosure with close rails, central pin and inward arrows.
It is static, including in reduced-motion mode. No dialogue, rule, item or theme
completion is claimed. See E21-R06.md for local evidence and exact resume.

## E21-R07 — DJ Flicker and Neon Champion (2026-11-11)

Original OpenAI image generation, no external donor art. Prompts, corrective
edits and exact crop rectangles: docs/art/briefs/E21-R07.md. Initial regular
atlas retained as `assets/rivals/sources/E21-R07-initial.png`, SHA256
`ded08cd5301af9bf2981d5a400588c0415fb9de7be3659e35def5274edb6be2e`.
An image edit removed its pale grid/haze. Corrected `assets/rivals/dj_flicker.png`:
`1fe9d25765147359981ee1f9435b593b158c6ecc29f398110c53ecdf2a8a8608`.
Champion costume edit of that corrected atlas, `dj_flicker_champion.png`:
`7981a0b8ee5ab4b524064d5db0157c958c2d7bde9791baecd3486c2299549d83`.
Both final six-state sources ship unchanged and bind by exact rival ID.

Corrected plaque source `assets/clubhouse/sources/E21-R07-plaques.png`:
`f6721b63475fdda57c204ec16c7ac0236dc2e0828024392ca6785fe456260383`.
Its two 887-square halves are cropped without resampling to `plaque.dj_flicker`
and `plaque.dj_flicker_champion`. The generated correction adds complete crown
finial/margins. Original authored `assets/rivals/rules/strobe.svg` uses the
established brass frame with tight timing-ring geometry. Static, no strobing
flash effect. Motion/reduced motion reuse the HUD contract. No new music or
Neon theme completion claimed here.
Strobe SVG is delivered but not yet enabled in the production rule-badge lookup:
native validation exposed the coordinator-owned two-rule bar-height issue.
Portrait/plaques bind now; E21-R07 handoff records the integration blocker.

## E22-L02-ART — environment and signage, session 1 (2026-11-11)

Original OpenAI image generation for Roguewood; no external reference or donor
art. Exact prompt, actual dimensions and extraction contract are retained in
`assets/leagues/neon/source.environment.txt`. The unmodified source PNG is
1254 x 1254, nine 418-square cells; SHA256
`9500785e403671cb79f070bc9d2ab9b482502a55fc54b6d6794f28b0c3215280`.
Nine AtlasTextures inset their cells by 3 pixels, without resampling or paint
edits. Generated source is project artwork, with no third-party license or
reserved-name dependency introduced.

Original scene resources and native sign data bind 27 IDs in the Neon manifest:
environment/signage/backdrop for division_01 through division_08 and championship.
Scene construction follows the project's House environment contract, with
violet sign trim and a dark face. Native engine lettering supplies all text;
the image has none. All rooms are static in normal/reduced motion. Full brief:
`docs/art/briefs/E22-L02-ART.md`. These assets are delivered for integration;
the partial manifest is not enabled in the live League resolver. Lane art,
music, frame kit, flank backdrop and trophy are session 2, not claimed here.

## E22-L02-ART — lane and theme assets, session 2 (2026-11-11)

Original authored shaders, drawing geometry, vector masters and synthesized
music. No third-party references, donor melodies, samples or recordings.
`tools/author_neon_theme.py` reproduces the five Neon nine-slice frames, two
ornaments, normal/reduced flank scene bindings, two lane materials and the
16-bar 112 BPM loop `music.league.neon.circuit`. Music SHA256:
`91411dab4c524e654e7351c077e4231aa789a593f5e480284995fa579e7ef2cd`.
Source arrangement, seeded synthesis, circular tails and measurement metadata
are included; the track is project-original PCM rather than a licensed sample.

Long Oil/Two-Tone material geometry reads authored world-space distances equal
to the shipped LaneSpec. Matte diagonal grain and twin boundary ticks add
non-colour cues. Original rail/ring painter consumes the existing gutter and
timing thresholds. The flank traces drift slowly at constant brightness;
reduction fixes their position. UI frames reuse the existing OFL font unchanged.

Original OpenAI-generated trophy with a corrective framing edit, no donor art.
Initial source retained in `assets/clubhouse/sources/E22-L02-trophy-initial.png`,
SHA256 `a98b18a7662afac8ace6f992cd990150063701ed73adba02c82fb68f60dad486`.
Final 1254-square RGBA `assets/clubhouse/trophy.neon.png`, SHA256
`f9c796a125bb155b2f11bd158c6a65fedacd8712d98f6d948838d5675e933fae`.
No subsequent pixel edits; the native shelf resolves its exact filename.
Full prompts, hashes and source list: `assets/leagues/neon/source.theme.txt`.
Live environment/lane/music/UI/flank binding remains a coordinator hook request;
this provenance entry does not claim the full Neon League integration is done.

## Wave 12 — final integration (2026-11-14)

The earlier integration deferrals above are resolved. Coordinator d19f9f7 binds
the Neon room/lane/music/frame/flank assets; a034d61 completes the Champion
layout fix. Codex enables the delivered Strobe SVG in the production lookup and
registers the regular/Champion and rule-art journeys, plus a full live League
art extension. No new image, font, audio source, license or asset hash is
introduced by this integration. The manifest and its authoring script now mark
delivery integrated. Final evidence and local capture index: WAVE12-CODEX.md,
E21-R07.md and E22-L02-ART.md under docs/handoffs/.

## UI-6 — interface symbols in the bundled font (coordinator, 2026-11-14)

`assets/ui/fonts/PixelifySans.ttf` (the OFL 1.1 derivative recorded under UI-A3,
family **Roguewood Numerals**) gains 18 glyphs the interface used but the font
lacked: U+25A0, U+2161, U+25C6, U+2726, U+265B, U+24D8, U+25CB, U+2192, U+2193,
U+25B6, U+25C0, U+2715, U+2717, U+2713, U+21BB, U+21BA, U+230A and U+230B. A
browser has no system font to borrow them from, so the web build drew a box for
each (owner's play notes, docs/handoffs/UI-6.md).

Each is original pixel work by the coordinator on the font's own grid, written by
`docs/art/ui/patch_symbols.py`; no donor font or generated image is used. Every
existing outline, advance width and character mapping is unchanged (checked
glyph by glyph against the UI-A3 file). The font remains OFL 1.1 with OFL.txt
intact. The symbols have one weight (no variation deltas).
Source (UI-A3) SHA256: `9e38d077f2679e2f7587b360ae3afbd97b03e84baf87a827ab1ef231971b9f68`.
Patched SHA256: `ff4b5f8d9f8a4ad875c4b1ff02c31961f0c1f54a9aaee43e97a7a673fbae170e`.

## AV-N1 — Neon first six items (Wave 13)

Codex, original project artwork, 2026-11-14 (owner timezone). Inputs: coordinator
UI-6 `333c0af`, E18-C15, E17-D12 and Bumper Guard's E17-D04 brief. Detailed
identity/activation/source contract: `docs/art/briefs/AV-N1.md`.

Two original OpenAI image-generation atlases, no reference images or third-party
assets, logos or licenses. Both are 2172×724 RGBA. They are shipped byte-for-byte
as generated; AtlasTexture views select padded alpha bounds, with no image edits.
The exact prompts are `docs/art/briefs/AV-N1-{A,B}-prompt.txt`.

| Source | Subjects | SHA256 |
|---|---|---|
| assets/items/neon/source.AV-N1-A.png | Oilskin Ball, Laser Ball, Tempo Pin | `23c50261dd0db812ab9680607bbcbe5d2034a812e34661563e68b3ed2fd09d96` |
| assets/items/neon/source.AV-N1-B.png | Neon Sign, Blacklight, Bumper Guard | `83a47bd15e820dd0266515349cbfdbb5dc46ae4a3ba40ffae0651f4bed60f7b5` |

Resource author: Codex. `tools/author_neon_items.py` declares the atlas regions,
rarity resources and activation recipes by stable item ID. Original authored
`assets/items/neon/identity.gdshader` and `overlay.gd` provide the physical
markings and cosmetic attachments. Original presentation code reads existing
launch, target-crossing, rebound and resolver data; no simulation edits.

Slots filled for each of `ball.oilskin`, `ball.laser`, `pin.tempo`,
`charm.neon_sign`, `ball_mod.blacklight`, `ball_mod.bumper_guard`: card, icon,
in_play, rarity_treatment, activation, sound, reduced_motion. Only these six
entries' assets and artwork/effects_audio flags change. The static reduced
identity shares the unchanged source illustration. No font or glyph edits.

Audio is original deterministic synthesis through the existing
`tools/author_foley.py`, not sampled music or recordings: 0.32 s mono 16-bit PCM,
22050 Hz, normalized peak 0.48; the existing four-voice mixer limits it further.

| Audio in assets/audio/ | Material, pitch | SHA256 |
|---|---|---|
| sound.ball.oilskin.wav | swish, 410 Hz | `b973ee70da9a362483da73b63c5e42a0a1aac9670b7e076a00eb49e005fc2630` |
| sound.ball.laser.wav | glass, 760 Hz | `b924298070ac39d0b7ca474e113a60a876abd2d19d598d879470423589504fbd` |
| sound.pin.tempo.wav | wood, 640 Hz | `0ecb903f553822480046aa3007f22c93701a5fa92be7a9394ed9566337713ca4` |
| sound.charm.neon_sign.wav | glass, 880 Hz | `bb9753bc0eb1acbddd1ec9c4573112fce2810bfd88ed9bc361b94c79803b1ae8` |
| sound.ball_mod.blacklight.wav | glass, 330 Hz | `42adf35164f037f89091212e257c0656dde9e071ff6d0acf5e07468b71246ca6` |
| sound.ball_mod.bumper_guard.wav | rubber, 145 Hz | `5c3e191bab5036e0dafa27db48f89ad6910b2d39be23133ac3365d6403a69ca5` |

Evidence: JAVN1 (extends J03C15 with the original banks and replay intact),
JAVN1C, JAVN1BC, native shop/host/Binder/reward captures, and exact event
projection tests. See `docs/handoffs/AV-N1.md` for final validation and limits.
Captures are ignored output and never committed. AV-N2 and the theme tail
remain separate work; this record does not mark them complete.

## UI-7 — provisional brand images (coordinator, 2026-11-15)

- `assets/brand/icon.png` (512×512, opaque) and `assets/brand/splash.png`
  (720×560, opaque), written by `tools/author_brand.py`. The project icon becomes
  the Web favicon and apple-touch-icon (180×180) at export; the splash is the
  boot splash on the web loading page and at engine start-up, in place of
  Godot's logo (owner's play notes, docs/handoffs/UI-7.md).
- Sources, all already in the repository: the House Ball illustration
  (`assets/items/balls/a01-source.png`, region 0,0–640,640, Codex, AV-H1) and the
  bundled Pixelify Sans derivative (OFL 1.1, entries UI-A1, UI-A3 and UI-6). The
  lane-wood boards, the lettering treatment (brass, ink outline, walnut shadow)
  and the composition are drawn by the script. No donor image, font or generated
  illustration is introduced.
- The in-game title screen (`src/bootstrap/title_screen.gd`) composes Codex's House
  Division 1 backdrop and the House Ball at runtime; it adds no asset.
- Provisional: Codex's final logo, icon, splash and title key art replace these
  by the same paths (handoff UI-7, "For Codex").

## AV-N2 — Neon next six items (Wave 13)

Codex, 2026-11-15. Original project artwork, generated with OpenAI image generation;
no reference images, external assets, donor recordings or new third-party licenses.
Exact prompts and identity contract: docs/art/briefs/AV-N2.md and AV-N2-{A,B}-prompt.txt.
Source PNGs are shipped unchanged; padded AtlasTexture regions select subjects.

| Source | Dimensions | SHA256 |
|---|---|---|
| assets/items/neon/source.AV-N2-A.png | 2172×724 RGBA | `5ed8590339c66d2d0aa45c30cd23b7c423b78969d88ebf1697977fbd28aa4e00` |
| assets/items/neon/source.AV-N2-B.png | 2172×724 RGBA | `b091370126c289b7f9b571ab949d4d92e4aa64a7668a6bc7b5dfe7f170bb7a3f` |

Original code/resources: tools/author_neon_n2_items.py, identity_n2.gdshader,
overlay_n2.gd and the scoped presentation observers/glyphs. Seven slots for
ball.glow, pin.prism, ball_mod.grip_tape, pin_mod.spotlight, charm.afterimage and
charm.laser_level. Reduced identities reuse the unchanged atlas. No font edits.

Original deterministic author_foley.py synthesis: mono 16-bit PCM, 22050 Hz,
0.32 s, peak 0.48, existing four-voice mixer. No sampled audio.

| Audio in assets/audio/ | Material, pitch | SHA256 |
|---|---|---|
| sound.ball.glow.wav | glass, 520 Hz | `e6746ced219e7479b8c50d0ee8cba9456751773abafc0e92f400508262d54392` |
| sound.pin.prism.wav | glass, 960 Hz | `3365434aa03af1424680ba5c94e847a403cd3dd9b7677b025e67c44dbde9504e` |
| sound.ball_mod.grip_tape.wav | cloth, 280 Hz | `beb9cee1abb710d2569563011237a77035633e09c07e19a7dfd45d578b699895` |
| sound.pin_mod.spotlight.wav | wood, 790 Hz | `ffe79c9dc1fbce6434b47b30e28909af8b80f15343238910b84cd986ffda102a` |
| sound.charm.afterimage.wav | swish, 620 Hz | `6341c36896c0845823cb2694448ab03332bf988382f114db7900fa7c9bd7ea89` |
| sound.charm.laser_level.wav | wood, 430 Hz | `7c239f5f62e5d3c08f3f16a22c9a43152ddbd87ef7c8a69331eaf14cde063690` |

Evidence: JAVN2 extends J03C16, JAVN2C/JAVN2BC contacts, native shop/Binder/host,
real physical and paid cues. Validation and limits: docs/handoffs/AV-N2.md.
No captures committed.

## E22-L02-ART — Wave 13 theme tail

Codex, 2026-11-15. Original procedural shader and resource, no external image
or license: assets/leagues/neon/pin_deck.gdshader and pin_deck.tres. Static dark
indigo acoustic/enamel panels, restrained brass edges/fasteners and a cyan inlay
replace plain kickback/cushion materials only in the live Neon League. No new
geometry, collision, animation, lights or rule data. The House finish is preserved.
Native J22L02LIVEART adds normal/reduced physical pin-deck captures; the original
24-match path and independent banks remain. See handoffs/E22-L02-ART.md.

- pin_deck.gdshader: SHA256 `3def075d4cf2c2b6718477d297f6fe3f25ba6217760c458bc933bd19eb79d7f5`.
- pin_deck.tres: SHA256 `91ce0a63ab33052d3847ca628d9dcb9b16b27772ef08f75351c1db8f5f881aa8`.

## UI-A4 — final Roguewood brand art

Codex, 2026-11-15. Two original OpenAI-generated illustrations with no reference
images, donor art, external brand or new third-party license. Exact prompts:
docs/art/ui/UI-A4-logo-prompt.txt and UI-A4-icon-prompt.txt; brief: UI-A4.md.
Immutable source PNGs are retained. The logo export is byte-identical. The
requested author_brand.py exporter sizes the icon to 512 square, quantizes to an
opaque 32-colour palette for the favicon budget, and centres the wordmark over
exact #0b1116 for the splash. No new font or glyph is introduced. The existing
House title backdrop/ball remain; optional title key art was not needed.

| File in assets/brand/ | Format / dimensions | SHA256 |
|---|---|---|
| source.logo.png | RGBA 2172×724 | `c0d65d4486f23077eb1cc569ef84830c05e9bbfca0b65f7a4fce50804a7d1a19` |
| source.icon.png | RGB 1254×1254 | `ec5395a7f83a7e7f4dc7acf240a16834c0f1d29f034c6da242ab4697fde1868a` |
| logo.png | RGBA 2172×724 | `c0d65d4486f23077eb1cc569ef84830c05e9bbfca0b65f7a4fce50804a7d1a19` |
| icon.png | RGB 512×512 | `0b092a8e63b874e2e21a89abe4039b23fe2dd3d828552d95e4df0c8597d6fef0` |
| splash.png | RGB 720×560 | `db3ca5069f0d940817a8d0e5db8be5138e4639585d3d9ec59aeb4a55c5b00f84` |

The UI-7 provisional icon/splash are superseded at the same paths. Its source
record above remains historical. author_brand.py no longer regenerates provisional
images. No bootstrap, project, export or UI code changes for this batch. Capture
index and actual validation: docs/handoffs/UI-A4.md. No captures committed.

## UI-A5 — title composition and motion review

Codex, 2026-11-15. Original presentation code in src/bootstrap/title_screen.gd:
subtle logo/ball entrance, bounded backdrop parallax, two faint lamp pools,
twelve dust marks, a petrol ball halo and a small tap response. The radial
64×64 texture is generated at runtime from an original gradient and reused;
no external imagery, particle asset, shader, font, recording or license added.
The existing House backdrop/ball and UI-A4 logo remain the visual sources.
The UI-A4 icon/logo/splash files and their SHA256 values above are unchanged;
no new raster illustration or exporter modification was necessary.

Original reproducible review tools: docs/art/ui/capture_ui_a5.gd and
review_ui_a5.mjs. The latter uses actual exported PNGs in actual light/dark
Chromium chrome and labelled iPhone size/mask simulations, not hardware captures.
Brief: docs/art/ui/UI-A5.md. Decisions, verification and ignored capture index:
docs/handoffs/UI-A5.md. No screenshots or rendered captures committed.

## AV-T02 — held flywheel spin envelope (2026-11-15)

Original procedural presentation geometry authored by Codex in
`src/presentation/aim_overlay.gd`: three speed-dependent swept arcs resolve
into continuous rings; a steady brass full-charge seal complements the
existing enamel meter and stationary stepped glints. No external source,
image, audio, font or licensed asset added. No catalogue asset slots changed.
The envelope reads the live flywheel spin; reduced motion/flash suppress it.
Existing AV-T01 sound cues and the coordinator's body rotation remain intact.
Native evidence: extended JAVT01, A/B × depth/flat × normal/motion/flash,
rest/curve-ready/full; capture paths in the AV-T02 handoff. Captures are ignored
artifacts, never source assets.

## AV-T03 — historical charge-particle trail (2026-11-15)

Original procedural geometry and deterministic scatter authored by Codex in
src/presentation/aim_overlay.gd. Replaces AV-T01/02's held-ball text, teeth,
fixed glints and seal. No external art, audio, font or catalogue slot added.
96 preallocated particle records retain screen-space emission positions and
fade; no particle nodes, textures, RNG, resource creation or pool growth per
frame. A follows ball history; B adds a rotating rim emission point using the
existing body angle. Charge controls rate, lifetime and opacity; blue-grey,
cyan and brass mark building, curve-ready and full. Reduced flash caps alpha;
reduced motion clears particles and relocates the former collar meter to a
stationary lower-screen rail. Existing sound/vibration cues remain unchanged.
Native evidence and capture index: docs/handoffs/AV-T03.md.

## UI-A7 — local title motion and pixel 3D hero (2026-11-16)

Original shader `assets/brand/title_life.gdshader` authored by Codex. Samples the
existing House source.environment.png atlas, with bounded foliage displacement
and sparse sky twinkle. Original title scene composition reuses House ball mesh,
finger-hole geometry and identity material in a 96×96 transparent viewport.
Existing UI-A4 logo/icon/splash and House sources remain byte-identical; no new
illustration, external texture, audio, font or license. UI-10 loader sprite data
and export head include unchanged. Source plan: docs/art/ui/UI-A7.md.
Review tools: capture_ui_a7.gd and capture_ui_a7_loader.mjs in docs/art/ui/.
Captures are ignored artifacts; provenance of reused art remains in its original
ledger entries. Completion evidence and limits: docs/handoffs/UI-A7.md.


### UI-A7 owner correction — original illustrated hero (2026-11-16)

Original title-only shader assets/brand/title_ball.gdshader, authored by Codex.
Reuses the immutable House-ball illustration in assets/items/balls/a01-source.png
(crop 52,45,538,538). No new image generation, bitmap edits or external assets.
A sphere projection restores the reference-facing details; an unmarked portion
of the original enamel supplies the reconstructed rear. View-space lamp/rim
reflection treatment preserves the glossy identity while surface details turn.
The larger 192×192 nearest-filtered viewport and tighter camera restore the
original hero scale. See UI-A7.md for technical limits, validation and captures.

## The owner's soundtrack (2026-11-16)
Made by the repository owner with Suno and delivered as MP3s (originals in `assets/audio/music/source/`, kept out of Godot's import). `tools/author_soundtrack.py` cut each 3.5 s before its end (Suno fades out there) and crossfaded its last 2 s into its first 2 s, so each OGG loops seamlessly. The loudness is as delivered (about −16 LUFS). `src/presentation/soundtrack.gd` plays them: the Clubhouse track on the title and the board, each League's track in its runs, and the Championship track at Division 8's title match. They take precedence over the theme loops of E22-L01-ART and E22-L02-ART, which remain the themes' own files.

| File | Seconds | SHA-256 |
|---|---|---|
| clubhouse.ogg | 133.1 | `007ce61d597acd6810d4820e827098b53ef18d24cd487cc6302bbb881c518ed7` (CLUB-OPENING, 2026-12-24) |
| house.ogg | 156.1 | `169634cd42552a52a6be84c41a55bf646931b8a4c316aed00b8add8a4fb9ffe8` |
| neon.ogg | 159.4 | `a21d85d50d44a2e76485e59d6c23ecc501eaf4cce92bcde1a935dca00bfa303b` |
| championship.ogg | 159.3 | `5a00e81e4086d3726a68803a5b62c22b8afe790b504400c75dec274a2c16a594` |

**CLUB-OPENING (owner, 2026-12-24).** The crossfade puts a track's first 2 s at the end of its loop, so its first play starts 2 s in. `clubhouse.ogg` now keeps its opening: it starts as the MP3 does and ends at 133.053 s, just before its last chord, so the opening's first note comes in the chord's place, a beat early (the owner's pick by ear) (tools/author_soundtrack.py, WHOLE_OPENING).

**TRACK-OPENINGS (owner, 2026-12-24).** The same for `salvage.ogg` (161.8 s), `puzzle.ogg` (146.9 s) and `endless.ogg` (141.4 s), replacing their 2 s crossfades: each starts 0.03 s before its first note and ends 0.03 s before the beat that note comes back on. The other tracks keep the crossfade (the owner: "Leave the rest as they are.").

## The title's tap sound (2026-11-16, provisional)
`assets/audio/ui_title_start.wav` (0.3 s): Codex's `ball_hammer.wav` mixed with `pin_wood.wav` 70 ms later (a ball meeting a pin), limited to 0.6 peak. ffmpeg, no outside source. SHA-256 `d672f034ca6c7201ac2be675ac2608a15779f23862357f147d454a9f9ff90a89`. A designed sound from Codex can replace it at the same path.

## AV-N3 — Neon side, lane, hook and payout identities (2026-11-16)

Six original identities in two generated transparent three-cell PNG atlases,
created with the image-generation tool for this task. No external reference image,
third-party mark or sampled audio. Exact prompts: docs/art/briefs/AV-N3-A-prompt.txt
and AV-N3-B-prompt.txt. Sources are stored unchanged; author_neon_n3_items.py
creates only AtlasTexture region views for card/icon/in_play/reduced_motion,
rarity resources and activation recipes. Group A: Dry Side, Lane Reader, Hook Shot.
Group B: Line Call, Bounce Back, Straight Money. No bitmap repainting or resampling.

| Source | SHA-256 |
|---|---|
| source.AV-N3-A.png | `10decbdba32d861271e552de4f1aef63007cca20257c7e2fbaf18dc7193cb487` |
| source.AV-N3-B.png | `b92bb3cb33f0dfef8397bb00b167b2470eae1156070b5bb074183335e0f60e96` |

Original deterministic mono PCM foley, synthesized by tools/author_foley.py,
seeded by each stable sound ID. All cues: 22050 Hz, 16-bit, 0.32 s, normalized
peak 0.48. Reproduce with tools/author_neon_n3_items.py A and B. No recordings.

| Sound ID | Material / frequency | SHA-256 |
|---|---|---|
| sound.charm.dry_side | wood / 640 Hz | `ac5c9863d3c1763f09575551ed835bd041f8693847f6b748503fb9fc420f6b30` |
| sound.charm.lane_reader | glass / 830 Hz | `d4ce8caef1505763bfaf3b95a7b637e95bbc73e6836065340354d30b67c7d9dc` |
| sound.consumable.hook_shot | swish / 470 Hz | `6a927933bb53b3622e0a36814fdc9659df4487dc4749bd8ee96c23be4baf065e` |
| sound.consumable.line_call | cloth / 590 Hz | `8b952c88d1829c694a67369fefdbdadea1f0883b400e8a41fbac4d7bae9eb251` |
| sound.charm.bounce_back | wood / 320 Hz | `665b8de87c840a03e07a3492bddd899cf7d935ea70cf6b6bf3b1a165649a1c81` |
| sound.charm.straight_money | metal / 980 Hz | `2e6050d78d14f982d60bac81e9a02387b021ba692b5f72fe92d9a336e52a83c7` |

Original procedural effect geometry in neon_n3_glyph.gd and
neon_n3_presentation.gd, authored by Codex. Reuses the existing Pixelify Sans
font (license already recorded). Static reduced-motion/flash cues retain amounts
and measured side/lane information. Effects use existing resolver attribution,
committed tactics and observed knockdown facts; no gameplay values altered.
Bounce Back animates a coin along its return path; Straight Money raises a
straight-creased banknote. Both freeze their geometry under reduced effects.
Brief: docs/art/briefs/AV-N3.md. Native evidence and capture paths: AV-N3 handoff.

## UI-12 button sounds (2026-11-16, provisional)
Original deterministic mono PCM foley by tools/author_foley.py (wood material), no recordings or outside source. Played by `src/presentation/ui_sounds.gd` on every button press. Superseded by AV-UI1 (2026-11-24, below) at the same paths; the hashes here are historical.

| File | Command | SHA-256 |
|---|---|---|
| ui_tap.wav | `author_foley.py ui_tap wood 1100 0.045` | `7c3e7681d9f042bf2996dfc91002ac97bf02fdf397f07a7e66baf2d9123ccd96` |
| ui_select.wav | `author_foley.py ui_select wood 1500 0.035` | `644a5039a46c3b45c9cf4c6d35e59959ea30764951e05ddf9fbad627bce9403e` |
| ui_back.wav | `author_foley.py ui_back wood 720 0.06` | `f7863214664f83bdc3b0ae9cdaa6d46f980b1e9c138a67b99d61da23dd586457` |

## AV-N4 — Controlled Curve, shop upgrades and ribbon (2026-11-16)

Original image-generation outputs, unchanged transparent PNGs. Exact prompts:
docs/art/briefs/AV-N4-{A,B,R}-prompt.txt. A contains Trade-In, Specialist Shelf
and Comet Ball; B contains Metronome and Steady Hand. The separate Controlled
Curve ribbon is shipped under its requested ID plus an identical runtime alias,
because ClubhouseModel.asset_id strips the mastery prefix. No source pixels
edited or resampled; item resources are AtlasTexture region views only.

| Source | SHA-256 |
|---|---|
| assets/items/neon/source.AV-N4-A.png | `e506d90721402095ea13e7b2814aa7eaa3a827dc65e60e97ed9b577c4f850f0b` |
| assets/items/neon/source.AV-N4-B.png | `ee801ad15fcd04b409f28a23de4d803ca30e2bde8433499a4e985cfe4225e706` |
| assets/clubhouse/ribbon.mastery.controlled_curve.png | `8619c243b470202e6e00a0328f4a2a60cf5f47f745d45b8afc11e09ab8c7a8fc` |
| assets/clubhouse/ribbon.controlled_curve.png | `8619c243b470202e6e00a0328f4a2a60cf5f47f745d45b8afc11e09ab8c7a8fc` |

Original procedural Comet enamel shader, bounded twelve-point trail, ticking
metronome, armed hand, confirmed transaction and paid-amount geometry authored
by Codex. Reuses the existing ball presentation mesh and Pixelify Sans font; no
physics meshes changed. Reduced motion/flash uses static geometry. Comet's flare
waits for the measured target grade; it never predicts an accuracy reward.

Original deterministic foley via tools/author_foley.py and
tools/author_neon_n4_items.py: mono 22050 Hz PCM16, 0.32 s, peak 0.48.
No sampled audio, external marks or third-party image source.

| Sound ID | Material / frequency | SHA-256 |
|---|---|---|
| sound.shop_upgrade.trade_in | paper / 520 Hz | `efed0e8694c81d535ec3b5301153b7f1fdd5a241082dfa888b6df8afd8da2fac` |
| sound.shop_upgrade.specialist_shelf | metal / 740 Hz | `1d9b68d967aca9899d2382e80910b269ab981d9417e06c3f062f244be2f1d71c` |
| sound.ball.comet | swish / 870 Hz | `300a135ac8298520ce09c4b1a327dddbaae111ddcd9ab1e80bde7cbf57526ae2` |
| sound.charm.metronome | wood / 610 Hz | `1ecb51d02de422fbf94a94d6eb7dd9e2c727be5990b6d8d14fc821cc9fa68daa` |
| sound.consumable.steady_hand | cloth / 420 Hz | `490c6d8dfe1dc289b6cd3745d532454c2b20d5b25afcaf7ec14e72dc4a61fe1c` |

Brief: docs/art/briefs/AV-N4.md. Native evidence and limits: docs/handoffs/AV-N4.md.

## AV-N5 — Both Halves, Rebound Rescue and five mastery items (2026-11-17)

Original transparent PNG outputs from image generation, unchanged. Exact prompts:
docs/art/briefs/AV-N5-{A,B,R1,R2}-prompt.txt. A contains Compass Pin, Split Pattern
and Dry Run; B contains Long Game and Second Chance. Separate Both Halves and
Rebound Rescue ribbons include byte-identical aliases for the existing Clubhouse
lookup, which strips mastery from the filename. AtlasTexture region views only;
no source pixels edited or resampled. No third-party marks or image sources.

| Source | SHA-256 |
|---|---|
| assets/items/neon/source.AV-N5-B.png | `e402bde9c242b777a064952955b093f86f3d58dd99d55f5201cb1c1bee82bd1f` |
| assets/items/neon/source.AV-N5-A.png | `f64891a97e0e4ab9b65a76dda1b14b71490192b28f5b634642592587f89f281f` |
| assets/clubhouse/ribbon.mastery.both_halves.png | `2c568c72db6106d60a9b4c682b615e99fa2f655201c707606c097e38c4515220` |
| assets/clubhouse/ribbon.both_halves.png | `2c568c72db6106d60a9b4c682b615e99fa2f655201c707606c097e38c4515220` |
| assets/clubhouse/ribbon.mastery.rebound_rescue.png | `faed2881b694af97d1889cf34a379534dd0be160b05a4199721a2cddd7211eb1` |
| assets/clubhouse/ribbon.rebound_rescue.png | `faed2881b694af97d1889cf34a379534dd0be160b05a4199721a2cddd7211eb1` |

Original Compass Pin enamel/rose shader, lane needle, observed side and rescue
markers and paid-amount glyph geometry authored by Codex. Presentation meshes
only; physics bodies and rule values unchanged. Reduced motion/flash freezes
geometry. The existing Pixelify Sans font is reused under its recorded licence.

Original deterministic material foley via tools/author_foley.py and
tools/author_neon_n5_items.py: mono PCM16, 22050 Hz, 0.32 s, peak 0.48.
No sampled recordings.

| Sound ID | Material / frequency | SHA-256 |
|---|---|
| sound.pin.compass | metal / 760 Hz | `e089eb7bfe1a717b89af5ab27cbaf18165d735c7c4db0056e3ea7d45947f0d82` |
| sound.charm.split_pattern | wood / 540 Hz | `b67179a2a77892c513d659d5cb4ee4c52ed8b4cd40a7e87421c6e229df2d607a` |
| sound.charm.dry_run | paper / 680 Hz | `63e670270814bfa200c5eddf5ccf7786f0666ab7c94c50d6464868aa667bfb1d` |
| sound.charm.long_game | swish / 430 Hz | `cec500ea08793bd03cfffda64fe872cbf5061114d1ac94c6a912060e56ce895e` |
| sound.charm.second_chance | rubber / 610 Hz | `4199f8cf557527915ee78eda6d2201b6db39b026f38d73f1abb048c761e995c5` |

Brief: docs/art/briefs/AV-N5.md. Native evidence and limitations: docs/handoffs/AV-N5.md.

## UI-A6 — House pin-deck finish (2026-11-17)

Original procedural shader by Codex: assets/leagues/house/pin_deck.gdshader and
pin_deck.tres. Quantized walnut grain, recessed joins, brass rails and diamond
inlays; no external images, sampled sources or generated textures. Static,
unshaded, presentation meshes only. Neon material and shader reused unchanged.
Manifest entries bind each League's finish. Brief: docs/art/ui/UI-A6.md.

| UI-A6 source | SHA-256 |
|---|---|
| assets/leagues/house/pin_deck.gdshader | `143f03638c8368a3ee5a956fb8425f48fc7d451a3506e945ae6b935322c416e6` |
| assets/leagues/house/pin_deck.tres | `297ee89f7ad07351f32c1e5eb24fadfc5919a356c41a4e6f8d19300bfd17d757` |
## AV-FIX1 — transparent card art for seven House items (coordinator, at the owner's request, 2026-11-17)
The owner found card art with an opaque background. A scan of all 97 catalogue cards found eight whose generated source sheets were saved on a flat plate of about #0F181F, not transparency. Seven are fixed here; Spare Jar stays with Codex, because its glass shows the plate through it, which needs repainting rather than a matte.

**Method:** `tools/author_card_mattes.py`, deterministic.
- **The plate:** cut each card's region from its source sheet, and take the plate colour as the median of the region's border.
- **The background:** the area connected to the edge within 34 of the plate colour, plus large enclosed pockets that are on average plate colour (for example inside Double Take's rings).
- **The edge:** alpha eases from 0 (within 10 of the plate) to 1 (at 34), and the plate colour is removed from the soft-edge pixels, so there is no dark fringe.
- **Not changed:** no painting, resampling or generation. The source sheets `source.AV-H3-B.png`, `source.AV-H4-A.png` and `source.AV-H4-B.png` are unchanged and remain the provenance. Each item's card, icon and reduced-motion views now point at its matte; the in-play material and effects are untouched.

| Item | Matte | Size | Plate | Transparent | SHA-256 |
|---|---|---|---|---|---|
| `pin.tin` | `assets/items/d09/matte.pin.tin.png` | 416x896 | #0e1920 | 53% | `cf0f20066223182db5f14a9ef094a387f9fd179ca4fd7bf410103ca885dead58` |
| `charm.consolation_prize` | `assets/items/d09/matte.charm.consolation_prize.png` | 480x880 | #0f1920 | 47% | `1ace89da47e754d8c8acd42cddeae42d863495f10e2dc371c15f03bd00f8666d` |
| `consumable.double_take` | `assets/items/d10/matte.consumable.double_take.png` | 464x700 | #0f1720 | 57% | `079a67852758f218d15013049bd236a6fa83a68787dc4dd02c6212d87fb47cf5` |
| `consumable.called_shot` | `assets/items/d10/matte.consumable.called_shot.png` | 512x700 | #0e1720 | 75% | `f1218f910eb1eacc2544ffe61da54b5a61b04e3dbdcb04e7bfa5f11bfc9f7fb0` |
| `consumable.pin_count` | `assets/items/d10/matte.consumable.pin_count.png` | 512x700 | #0e1720 | 39% | `36d3c7c476850a6f2baa79ce13cf8ffee2c970c6e67411f5f4b1fee00ce6d77c` |
| `charm.cleanup_crew` | `assets/items/d10/matte.charm.cleanup_crew.png` | 768x900 | #0f181f | 60% | `5c85b6186924b133cf6ffd2a38edf6f6baa6855d5dadca7ae483b56dbba4ae6d` |
| `charm.lucky_seven` | `assets/items/d10/matte.charm.lucky_seven.png` | 720x800 | #0f181f | 41% | `a1da687a84d95f3eeb7d3d7d5a8b984c5a396440cc09aa5836eb3622612237b8` |

**Guard:** tests/card_transparency_test.gd, in `unit`.
- **The check:** every catalogue card, icon and reduced view fails if three or more of its four edges are more than half opaque. A subject touching one edge, like Standing Order's clipboard, passes.
- **The exception:** `charm.spare_jar` is listed in `KNOWN_OPAQUE`. The check fails once it is fixed, so the exception is removed then.


### AV-FIX1 — Spare Jar regenerated glass (Codex, 2026-11-17)

Original reference: assets/items/d09/source.AV-H3-B.png, retained unchanged.
Two image-generation edit passes isolated the jar and coins, then removed the
first pass's unwanted external haze. Final generated RGBA copied without pixel
editing: assets/items/d09/source.AV-FIX1.spare_jar.png.
SHA-256: `ab9f64b5e8a1011e85590e3694990e42a2fd6046a230e064208e7507cfc69c54`. Exact prompts:
docs/art/briefs/AV-FIX1-source-prompts.txt. AtlasTexture views use region
(280,85,750,1070); no resampling or source-pixel edits. Central glass alpha 4/255,
open mouth 0/255 and sampled upper background 0/255. Card, icon and reduced view
share this source; the counted in-play jar continues using its existing icon
hook. No sound, scoring or catalogue changes. Native visual completion is
tracked separately in docs/handoffs/AV-FIX1.md.
## UI-22 award ceremony sounds (Claude, owner-delegated art direction, 2026-11-19)

Original deterministic synthesis (`tools/author_award_sounds.py`, numpy, seed 20261119): mono 44.1 kHz, 16-bit PCM, normalized peaks 0.45–0.75; no recordings or samples. Rebuilt byte for byte by the tool. Played through the ceremony's own eight voices at the Sound Effects level; silent under Mute. Not a physical-device listening claim.

| File (`assets/audio/awards/`) | Recipe | WAV SHA-256 |
|---|---|---|
| `award_whoosh.wav` | Noise through a low-pass swept 400 → 5600 → 400 Hz, 0.55 s | `d0225e8c0ee291a920f0e42e1a5ea60b8f378c62aecb2df5e54ab3672e857ae3` |
| `award_drumroll.wav` | 44 high-passed noise taps every 24 ms, swelling, 1.1 s | `c37cb11315727f9362ba5904e6e297d5e5aa295921c8264d269aeadfb3edb8c5` |
| `award_reveal.wav` | Bell arpeggio C5 E5 G5 C6 E6 (four inharmonic partials) over a 6 kHz shimmer, 1.6 s | `a818c402c9daf921a46ed756422a284b4f229b8a216a3f5258304eb1e483b074` |
| `firework_launch.wav` | Sine chirp 700 → 2600 Hz with a 3 kHz noise hiss, 0.8 s | `babe5df77decf7e6376097779b7cc940a78c66741ddad766452c44ce662adf07` |
| `firework_burst.wav` | A sine thump falling from 130 Hz, low-passed noise, then ~70 decaying crackle clicks, 1.6 s | `ace71bc923b6d9449128e702e75dd45714df57e34c6841b66b05fcf6ce50139a` |
| `bottle_rocket.wav` | Sine chirp 1200 → 3200 Hz with an 18 Hz waver, then a noise pop at 0.56 s, 0.85 s | `6ef1dc715f0ef30f06117fbfa8efcd9c6ad0e52506c9ccbee6713c36c56ab850` |
| `confetti_pop.wav` | A sharp high-passed noise pop, then a 9 Hz amplitude-fluttered paper rustle, 1.0 s | `d6d269838c03248caa16adb69b63e8ea50dd1863917e75c88057627066a9aae7` |
| `goal_tick.wav` | An 880 Hz sine blip, 70 ms (its pitch rises in play as a bar fills) | `f88be3af118ad4dad7b64cebd21f5a734ec8567e12f8ec6887feb1e27a0dd1bf` |
| `goal_complete.wav` | A 70 Hz stamp thump with noise, then an E major bell chord, 1.2 s | `d344dfdacd5e836b7876ba744ef3b06b3f6415e0a30e1420d291803ab756aa0c` |

The ceremony's visuals (sunburst, spotlight, fireworks, bottle rockets, confetti, goal bars and stamp) are drawn at runtime from particles and shapes in `src/presentation/award_fx.gd` and `award_ceremony.gd`; no new images. Trophies, plaques, ribbons and decorations are the existing Clubhouse art (`assets/clubhouse/`).

AV-FIX1 completion evidence (2026-11-23): the native Binder/shop before-art
specimens restore the original atlas region in memory only. Shipping source and
hash above are unchanged. All three reused slots pass the transparency guard,
with no remaining exceptions. Capture tooling and scope: handoffs/AV-FIX1.md.

### AV-N4 — Comet local-surface visibility revision (Codex, 2026-11-23)

ID ball.comet; existing in_play slot assets/items/neon/in_play.ball.comet.tres references
assets/items/neon/comet.gdshader. Original authored shader math: quantized
mesh-local sphere position, oblique curved cyan band, parallel fine trail, and
a tangent-projected four-point gold star. No new image/audio source, external
sample or generated pixels. Original violet/cyan/gold palette, metallic 0.38,
roughness 0.24 and tail emission 0.07 retained; no TIME animation. Card/icon
source atlas and the coordinator's three UI-33b shaders are unchanged.
Shader SHA-256: `a109be58a6845eeae7b5ef2c53754fd3c8fcfb9b021ff8769a06c3c4517956fc`.
J02's unmodified roll/spin checks now measure 0.27/0.35 rather than 0.00/0.03.
Native normal/reduced captures and verification are indexed in AV-N4.md.

## UI-A9-H — House celebration candidates (2026-11-23)

Twenty original scene compositions at 252 × 90: five strikes, five spares,
and two endings for each of the five House rivals. Source geometry and motion
are authored in `assets/ui/alley_screen/house/{prop_kit,celebration}.gd`; the
twenty `.tscn` files select the stable IDs in `docs/art/ui/UI-A9-H.md`.
No external reference image, stock animation, borrowed gag layout, or sample
was used. These are authored pixel clusters and geometry, not generated images.
Existing Pixelify Sans and RivalArt atlas portraits are reused unchanged under
their existing ledger entries. Champion identity uses `rival.custodian_champion`.

Three original deterministic PCM sting candidates are generated by
`python3 tools/author_house_celebration_stings.py`: 44.1 kHz mono, signed 16-bit,
peak -6 dBFS, seeded wood transient and struck brass partials. Durations:
strike 0.85 s, spare 0.65 s, boss 1.25 s. No third-party audio.
The CRT keeps UI-20's parameter interface but removes temporal brightness
wobble in every mode; scanlines, curvature, vignette and glow stay static.

Status: IN_PROGRESS, candidates only. Live manifest entries and completion
flags remain absent. Audio audition/in-game sting playback, Web and final
performance/visual acceptance remain required. Captures are ignored artifacts.

| Source/output | SHA-256 |
|---|---|
| `assets/ui/alley_screen/house/prop_kit.gd` | `27521d1f89c21fd12f7314a205dc6b800b6dac05df72a85c698c95ce71ba0a19` |
| `assets/ui/alley_screen/house/celebration.gd` | `90ad0d147a9b546349b7f8428b9e388e4d3a26fb9664010129954b5f3ddc2ecb` |
| `assets/ui/alley_screen/crt.gdshader` | `fa374867e2f9d04c86c312ad26089957b7daf5b997a6d58e6fb192ffb30234a1` |
| `tools/author_house_celebration_stings.py` | `a0a8114a2807aa33053d7ea0fc919091972da05b2d1988d90af707fa8df59f0e` |
| `assets/ui/alley_screen/house/boss_defeated.wav` | `92fed7540ba37108432760e3aa96796f24b4de4d80831880e6bb43afe16f6dcb` |
| `assets/ui/alley_screen/house/spare.wav` | `8555ffa65d8035d3e5656019f8ceaff11a4e439f8abe902471654e278b701b16` |
| `assets/ui/alley_screen/house/strike.wav` | `826350a9050a522dada8c5ddf1162078dc697d5a0fa19a05d5362efcd2d23e68` |

### UI-A9-H — PERF-2 compatible portrait views (2026-11-23 resume)

Five `.tres` AtlasTexture resources in `assets/ui/alley_screen/house/portraits/`
reference the unchanged original rival PNGs and exact defeated regions from
`assets/rivals/manifest.json` (the same interpretation as RivalArt). No pixels
are copied/repainted; champion resolves its own manifest entry. Reproduce with
`python3 tools/author_house_celebration_portraits.py`. The new review asserts
source texture, region and filter clipping against RivalArt for all ten endings.

Why paths: PERF-2 remembers runtime atlas resources only weakly. Once their
last holder releases them at Low, Normal cannot reload an unnamed resource.
These small path-backed views are reloadable. `celebration.gd` holds only its
`texture` property, with redraw invalidation for a held reduced still. Native
JUIA9HA verifies Low reduces the underlying sheet to ≤512 px, the old atlas
view is freed, and Normal reloads the original. No Graphics/RivalArt code edited.

Sting PCM sources are unchanged: 44.1 kHz, -6.0005 dBFS peak, zero clipped
samples and zero first/last samples. Audio routing/mute/zero-volume checks pass;
this interface cannot listen to audio, so no subjective audition is claimed.

| Revised/new source | SHA-256 |
|---|---|
| `assets/ui/alley_screen/house/celebration.gd` | `4a894d661a83b308658c397dbd68534b8f8c5cbdb2adb9445f6caff3a8ee337e` |
| `tools/author_house_celebration_portraits.py` | `6db3981b8cfabbe5a6b187a76a1bb9facbfb03310affec025293fc8bff19e2f2` |
| `assets/ui/alley_screen/house/portraits/custodian.tres` | `e6f36eedeb3790d879dcef0158c008c8f30150d4d5f00caec4e65c2d5c9fd2a7` |
| `assets/ui/alley_screen/house/portraits/custodian_champion.tres` | `e6f36eedeb3790d879dcef0158c008c8f30150d4d5f00caec4e65c2d5c9fd2a7` |
| `assets/ui/alley_screen/house/portraits/old_lou.tres` | `a2f765d402fd79afec025707c4f313fafa3afad8c949de2d380fae341f42cfce` |
| `assets/ui/alley_screen/house/portraits/proprietor.tres` | `355a7042daa293687e7df5affed145f2e567c1aaf7625c88568c9c200a75040f` |
| `assets/ui/alley_screen/house/portraits/surveyor.tres` | `ade6d402c70e3cf4557e039b9ebb50e1b9eb8aae74ed41d4d4647f1072a33294` |


## UI-A9-H — phone-size staging polish (2026-11-23, 23:28 UTC resume)

Original House geometry only; no new external images, samples, fonts or borrowed
layouts. Source palettes, portraits, sting PCM and stable variant IDs unchanged.
Bookend scorebooks now support the peeking pin; the delivery pin arcs over the box
rim and remains visible in its final still. Constellation pins shrink as they rise
so their heads stay inside the CRT. Boss title/prop spacing is separated; Encore's
pins and the champion's crossed brooms no longer crowd the lettering, and the
Custodian's sweep handle stays below the name. The Proprietor's keys settle
through a quarter-turn below the name rather than swinging through the lettering. The shared pin kit adds an optional
scale parameter (default 1), used only by the constellation gag.

Reproducible sources (drawn natively by Godot; no raster source transformation):

| Path | SHA-256 |
|---|---|
| `assets/ui/alley_screen/house/celebration.gd` | `a363fd35e03446a7927f765a402ae1de1d35c1f4a3640d3fc40a512716492ef3` |
| `assets/ui/alley_screen/house/prop_kit.gd` | `996d8d02affa12ebb3fb65e6ce9132bd7c9d9249ab26e3d61f85c2082159574e` |

JUIA9HM captures eight timed beats per variant/orientation with default CRT settings;
JUIA9HR supplies the reduced stills. tools/review_house_celebrations.py composes
ignored review sheets from native screenshot crops, never modifies source art.
The capture helper converts logical layout bounds through the viewport's final
transform before cropping physical screenshot pixels. Full phone frames accompany
each crop. These held story beats are not a live video or performance measurement.


## UI-A9-H — live verification fallback (2026-11-24)

Live-manifest audio testing exposed an empty rival_name in direct/review events.
The generic boss layout now displays RIVAL if splitting that empty name produces
no lines, rather than indexing an empty array. Supplied rival names, all original
geometry, portraits, three PCM files and manifest paths are unchanged. Native
review explicitly draws every boss scene with an empty name before restoring its
real context. No new external source or generated image/audio.

celebration.gd SHA-256: `df86739f167a7b7ce8a117a32342acbb20de3cf5f3a72bf1aeff4f1def2276de`.
The review page's audition copies are byte-identical source WAVs; hashes and
durations are in ignored review/audio-index.json. Listening remains unverified.

## UI-A9-H — delivery caption clearance (2026-11-24, 11:23 UTC resume)

Original procedural House scene revision by Codex. The delivery cart starts at
x=168 instead of x=141 so its rolling ball never crosses SPECIAL DELIVERY.
The final x=179, delivered pin, reduced still, palette, sound and scene duration
are unchanged. No external source or generated imagery. Eight-beat native review
adds a pixel-region regression for the stable caption in both orientations.

celebration.gd SHA-256: `e555516d80c7bd810303b1fb601dbd50c021226e0237f5dd14393fe4c36e82fa`.

## UI-A9-N — Neon celebrations (Claude, 2026-11-24; live)

Eighteen original scene compositions at 252 × 90, drawn in code: five strikes
(Laser Sweep, Tube Sign, Equalizer, Skyline, Mirror Ball), five spares (Bank Shot,
Laser Slash, Claw, Spotlight, Split Bridge), and two endings for each Neon rival:
Slick (Slip, Squeegee), Laser Lena (Lights Out, Tangle), DJ Flicker (Power Down,
Scratch) and DJ Flicker, Neon Champion (Headline, Encore, with a gold flourish).
Geometry and motion are authored in `assets/ui/alley_screen/neon/{neon_kit,celebration}.gd`;
each `.tscn` selects its variant. No external reference image, stock animation,
borrowed gag layout or sample. Pixelify Sans and the RivalArt portraits are reused
unchanged under their existing entries; names come from context.

Three original deterministic PCM stings from
`python3 tools/author_neon_celebration_stings.py`: 44.1 kHz mono, signed 16-bit,
peak -6 dBFS; a detuned pulse lead, a sine bass and a filtered-noise sweep.
Durations: strike 0.85 s, spare 0.65 s, boss 1.25 s (as the House set). RMS about
-19, -18 and -23 dBFS (House: -20, -19, -25). No third-party audio. Not auditioned
by Claude (no listening); the owner reviews in play.

| Source/output | SHA-256 |
|---|---|
| `assets/ui/alley_screen/neon/neon_kit.gd` | `a31ddff52a57f04332c7c919d2c2d11d59e01f2268da9a2aacc43cdcd6f5cd67` |
| `assets/ui/alley_screen/neon/celebration.gd` | `bf8c967282a5776376b8e94cfe8192c3a501094634d10d34d00cc81c63d29cab` |
| `tools/author_neon_celebration_stings.py` | `0c4c07bc897231810b43492fb8c56beb825db3f304abdeeff63d682c1c339ae3` |
| `assets/ui/alley_screen/neon/strike.wav` | `c1d9de8caf6c88ddf0bf842a3c0e912698a0bcdc755ae447bc78a998e9a77b03` |
| `assets/ui/alley_screen/neon/spare.wav` | `d3e573dd1efe8a8031fc522566d9d6988e986b5f8578ae23805e4e135f8b0600` |
| `assets/ui/alley_screen/neon/boss_defeated.wav` | `10dd6d0e60536e2f72db545d0e7edd72ec0822fba9aef4b7d974141ddc24a8a8` |

## AV-UI1 — the final button sounds (Claude, 2026-11-24)

Replaces UI-12's provisional taps at the same paths and adds Neon's set. Original
deterministic mono PCM from `python3 tools/author_ui_sounds.py` (22.05 kHz, signed
16-bit), no recordings or samples. Levelled to UI-12's loudness (-25 dBFS RMS; peaks
-9 to -14 dBFS) so they sit under the foley. House: a dry wooden knock (two wood
modes and a felt thump), select with a small brass ting, back lower and softer.
Neon (`*.neon.wav`, played during a Neon match by `src/presentation/ui_sounds.gd`):
pulse-wave blips. Not listened to by Claude; the owner reviews in play.

| Output | Length | SHA-256 |
|---|---|---|
| `tools/author_ui_sounds.py` | | `156b201809f580a1eba0c43f2cac90073945d8b692c98f587f424d14336a905a` |
| `assets/audio/ui_tap.wav` | 45 ms | `dbccc77368e6d2a4194f55b9a8f27c9a6f280ccce7f892dddec1848ab181aaeb` |
| `assets/audio/ui_select.wav` | 40 ms | `2798182aa811f342fc7e860327e82a0dff18d833bb7a5efe0b55b8f659583978` |
| `assets/audio/ui_back.wav` | 65 ms | `96f996c5f07c6f58be206f9ab2283da2a56c1f30c3b8ba24c9a876a75c6f990e` |
| `assets/audio/ui_tap.neon.wav` | 40 ms | `d488f0b3e3bf3896b00e80916b82026354d9018a8a1d8cc51d0c4516bc089f02` |
| `assets/audio/ui_select.neon.wav` | 50 ms | `6433db6195b29c621ae3df395543348628caefd22a4c35f562e1339f1394698f` |
| `assets/audio/ui_back.neon.wav` | 60 ms | `5894fd263d42ccc361aed8819b3e94d274ffbca63909e99fd96268b6418f81bb` |

## PACK-A — Web art compression (Claude, 2026-11-24)

An import setting only; no source image changed. Every painted sheet imports as lossy WebP at 0.9 (`tools/web_textures.py`; the brand icon and splash stay lossless). The Web export leaves out the never-loaded files the tool lists. Source hashes above are unchanged.

## UI-A8 — League backdrops and the alley (Claude, 2026-11-24/25)

Original, drawn in code; no images, samples or outside references:
- `assets/ui/backdrops/backdrop_base.gd`, `house_night.gd` and `neon_city.gd`: the night beyond the alley, painted at half resolution.
- `src/presentation/alley_interior.gd`: the alley's structure and decorations in 3D, as boxes merged per material, with flat colours and no textures.

The House and Neon room pictures (Codex's, ledgered above) are reused unchanged as the alley's back wall.

## E21-R08 — Miser Moll (2026-11-30, DONE)

Original OpenAI image generation and image edit; prompt/provenance record:
`docs/art/briefs/E21-R08.md`. No external donor art. Applicable OpenAI service
terms, without a claim of exclusive copyright. Final PNGs are the source assets;
no redundant source copy is shipped. Runtime manifest binds the portrait and the
Clubhouse resolves the plaque by filename. Native/contact journeys passed headless and rendered; see handoffs/E21-R08.md.

| Asset | SHA-256 |
|---|---|
| `assets/rivals/miser_moll.png` | `942ab4cbb905088b266371c038e64b7e81be720e22c52825d5caffac4490156b` |
| `assets/clubhouse/plaque.miser_moll.png` | `11abd788e26354b981fc1bd98c7fd74ca707913bc2c4464ea82e0213c4d04e26` |

The owner-supplied ChatGPT Library share required sign-in; it was not downloaded,
reviewed or used. PACK-A import settings applied to both new runtime images.

## E21-R09 — Grimewell (2026-11-30, DONE)

Original OpenAI generation/image edit; docs/art/briefs/E21-R09.md records scope,
prompts and source history. Applicable OpenAI service terms; no donor assets or
claim of exclusive copyright. Runtime PNGs are the checked-in reproducible
sources, with no redundant unused source copy exported. Native status is in
handoffs/E21-R09.md. PACK-A lossy import settings applied.

| Asset | SHA-256 |
|---|---|
| `assets/rivals/grimewell.png` | `2ba6540e4c1244642528b705c49f1903def9ea689b5cd9496b0f017012d9fa4e` |
| `assets/clubhouse/plaque.grimewell.png` | `04a2f43ed768f0b7c8dc05a3a70bd8aac43a439a2f4e441bf69897105e3b9066` |

## UI-A9-S — Salvage celebrations (Claude, 2026-11-30; scenes ready, live with E22-L03)

Eighteen original scene compositions at 252 × 90, drawn in code:
- **Five strikes:** Crusher, Magnet, Weld, Conveyor, Scrap Heap.
- **Five spares:** Wrench, Hook, Patch, Tin Cans, Spare Parts.
- **Two endings for each Salvage rival:**
  - Miser Moll: Till, IOU;
  - Grimewell: Scrubbed, Polish;
  - Scrapjack: Scrapped, Rust;
  - Scrapjack, Salvage Champion: Crowned, Trophy, with a gold flourish.

Geometry and motion are authored in `assets/ui/alley_screen/salvage/{salvage_kit,celebration}.gd`; each `.tscn` selects its variant. No external reference image, stock animation, borrowed gag layout or sample. Pixelify Sans and the RivalArt portraits (Codex's E21-R08 and E21-R09; Scrapjack's E21-R10 pending, shown as a "?" frame until then) are reused unchanged under their existing entries. Names come from context.

Three original deterministic PCM stings from `python3 tools/author_salvage_celebration_stings.py`: 44.1 kHz mono, signed 16-bit, peak at most -6 dBFS.
- **Voices:** struck metal (four inharmonic partials), a ratchet of filtered noise clicks, a sawtooth-like brass chord and a low thud.
- **Durations:** strike 0.85 s, spare 0.65 s, boss 1.25 s, the same as the House and Neon sets.
- **Loudness:** each about -20.5 dBFS RMS after a gentle soft clip (House: -20, -19, -25; Neon: -19, -18, -23).
- **Not auditioned** by Claude (no listening); the owner reviews in play.

| Source/output | SHA-256 |
|---|---|
| `assets/ui/alley_screen/salvage/salvage_kit.gd` | `a98443360dfe19978c541eb6c2a65b05632b87ab209136b23991ae870219778c` |
| `assets/ui/alley_screen/salvage/celebration.gd` | `682cf64cd7df5638700a4394e74456c4bfbf29de9a982a75775bdd3e64ba4bc4` |
| `tools/author_salvage_celebration_stings.py` | `146ba29eae88519bdeea761344300fc45c44abc0c34de733c1da1df9eca6a6af` |
| `assets/ui/alley_screen/salvage/strike.wav` | `5fa13b45af0398a9f6a51aef24dc5845021cce733fa7747e75a008b6a54b359e` |
| `assets/ui/alley_screen/salvage/spare.wav` | `827813278e89e42f19a548d80100677d72070919f6eb40f60b04c2de1f906561` |
| `assets/ui/alley_screen/salvage/boss_defeated.wav` | `108130181d33582c0745877a3fac308937724eacfc1dba07b8f66715d4d4b363` |

## Salvage League music (owner's track; converted 2026-11-30)

The owner's Suno track `assets/audio/music/source/salvage.mp3` (added with "New music!"), turned into a seamless loop by `tools/author_soundtrack.py` (MUSIC-1's method: cut 3.5 s before the end, 2 s crossfade into the start), Vorbis q5, 44.1 kHz. Loudness as delivered. Excluded from the Web pack until Salvage is live.

| Source/output | SHA-256 |
|---|---|
| `assets/audio/music/salvage.ogg` | `c505a03e2053155e7c1e4a7c29f13a5ef209bf6e67fb8f18516e7937590c7490` (TRACK-OPENINGS, 2026-12-24) |

## Royal League music (owner's track; converted 2026-12-09, W18-8)

The owner's Suno track `assets/audio/music/source/royal.mp3`, in the repository since 2026-11-20 (PR #56). E22-L04 missed it, so Royal played the House track. `tools/author_soundtrack.py` turned it into a seamless loop (MUSIC-1's method: cut 3.5 s before the end, 2 s crossfade into the start): Vorbis q5, 44.1 kHz, 2 min 39 s, imported looping. Loudness as delivered. `Soundtrack.TRACKS["league.royal"]`. `source/foundry.mp3` and `source/spectral.mp3` wait for their Leagues.

| Source/output | SHA-256 |
|---|---|
| `assets/audio/music/royal.ogg` | `384926562e6fe87f05c8c55a9f37a3d297210beb8887664fc0848dbbcf15fab9` |

## Spectral League music (owner's track; converted 2026-12-11, E17-L05)

The owner's Suno track `assets/audio/music/source/spectral.mp3`, converted with the Spectral spec (W19-2) so it is ready when the League goes live (E22-L05), as Salvage's was. `tools/author_soundtrack.py` (MUSIC-1's method: cut 3.5 s before the end, 2 s crossfade into the start): Vorbis q5, 44.1 kHz, 2 min 39 s, imported looping. Loudness as delivered. `Soundtrack.TRACKS["league.spectral"]`, fetched on the Web (Soundtrack.WEB_ONLY) and left out of the pack (tools/web_textures.py). `source/foundry.mp3` waited for its League (converted by E17-L06, below).

| Source/output | SHA-256 |
|---|---|
| `assets/audio/music/spectral.ogg` | `19544b36a71e73b0aadd05887e4b90e57e15e7c8257d8d4334e8ab5088318b1e` |

## Foundry League music (owner's track; converted 2026-12-18, E17-L06)

The owner's Suno track `assets/audio/music/source/foundry.mp3`, converted with the Foundry spec (W20-2, D7) so it is ready when the League goes live (W20-12), as Spectral's was. `tools/author_soundtrack.py` (MUSIC-1's method: cut 3.5 s before the end, 2 s crossfade into the start): Vorbis q5, 44.1 kHz, 2 min 39 s, imported looping. Loudness as delivered. `Soundtrack.TRACKS["league.foundry"]`, fetched on the Web (Soundtrack.WEB_ONLY) and left out of the pack (tools/web_textures.py, the export filter).

| Source/output | SHA-256 |
|---|---|
| `assets/audio/music/foundry.ogg` | `b4e90704ee5ed23de5298fcae54461d051775f1794395726d51b75dfd82be984` |

## Puzzle Challenge, Nature League and Endless Tour music (owner's tracks; converted 2026-12-22, MUSIC-2 and MUSIC-3)

The owner's Suno tracks `assets/audio/music/source/puzzle.mp3`, `source/nature.mp3` and `source/endless.mp3`. `tools/author_soundtrack.py` (MUSIC-1's method: cut 3.5 s before the end, 2 s crossfade into the start): Vorbis q5, 44.1 kHz, 2 min 23 s, 2 min 49 s and 2 min 19 s, imported looping. Loudness as delivered (-14.3, -15.0 and -15.6 LUFS). `Soundtrack.TRACKS["puzzle"]` plays in every Puzzle Challenge; `Soundtrack.TRACKS["league.nature"]` waits for the Nature League, as Foundry's did for its own; `Soundtrack.TRACKS["endless"]` plays on the Tour's selection screen and its loading screens. All three are fetched on the Web (Soundtrack.WEB_ONLY) and left out of the pack (tools/web_textures.py, the export filter).

| Source/output | SHA-256 |
|---|---|
| `assets/audio/music/puzzle.ogg` | `d5860b5b07ef3475b4c73a447fd11aa02777fb3099ed9285d282136c43d60246` (TRACK-OPENINGS, 2026-12-24) |
| `assets/audio/music/nature.ogg` | `42ae5bf0ea5252b1965217bdd6977bb4c6f87016caa060518f93cd3a0c7da367` |
| `assets/audio/music/endless.ogg` | `139a1bfe4890ee804d18ccb2bfcda40b7416651144d2f6937fc43120612d70fb` (TRACK-OPENINGS, 2026-12-24) |

## E21-R10 — Scrapjack and champion (2026-11-30, DONE)

Original OpenAI generated art and reference edits; no external donor assets.
Applicable OpenAI service terms; no claim of exclusive copyright. Runtime PNGs
are reproducible sources, copied intact. Prompts: briefs/E21-R10.md.
Native acceptance: handoffs/E21-R10.md. PACK-A lossy settings applied.

| Asset | SHA-256 |
|---|---|
| `assets/rivals/scrapjack.png` | `bd13c1783f02f19014056f32cf96c77af04a67073bc39fcd28b907de81fc39eb` |
| `assets/rivals/scrapjack_champion.png` | `7e0d409d198336da4bdabdc6d4f82de479315edb1f6ce8f2345500753b85d26b` |
| `assets/clubhouse/plaque.scrapjack.png` | `2380b951c08cb98e64b596cd4c1d7664f253e332cfbc47e137a1b929ab003908` |
| `assets/clubhouse/plaque.scrapjack_champion.png` | `0872566c18abcaa8aad64c8cd03a181c6e4c9ff45184e3479cbe0b9583a75d19` |

## E22-L03-ART — Salvage painted rooms and trophy (2026-11-30, DONE painted scope)

Original OpenAI generated art, no donor assets. Applicable OpenAI service terms;
no exclusive copyright claimed. Intact PNG sources. Brief: briefs/E22-L03-ART.md.
PACK-A applied; rooms remain excluded from Web until production binding.

| Asset | SHA-256 |
|---|---|
| `assets/leagues/salvage/source.environment.png` | `df57030d7473281298c63aa1c0c14366aa5836e66e708fb90da780ae749b5a1d` |
| `assets/clubhouse/trophy.salvage.png` | `4cdd562563d69fa7341faacc501adc27ca98bf7743115eef72125fefda88e6c6` |

## AV-S1 — Salvage unlock-spine identities (2026-12-01, partial)

Original OpenAI image generation; no donor assets. OpenAI service terms apply;
no exclusive copyright claim. PNG copied intact; six 512-square AtlasTexture
regions, no pixel editing. Prompt and plan: briefs/AV-S1.md. PACK-A applied.

| Source | SHA-256 |
|---|---|
| `assets/items/salvage/source.AV-S1.png` | `05bed1c0246d57bce1ea33e3beabc104ee4b95e96c8efe546fd470bf1def8b80` |

AV-S1 session 2: original repository-authored static copper connector and card
history-label presentation in src/presentation/salvage_s1_presentation.gd; no
external source or new raster/audio. Existing atlas hash above unchanged.

AV-S1 session 3: original item-local material source, no donor assets.
`assets/items/salvage/metal.gdshader` SHA-256 `c9d3a5450dd5a2c02f393f6a3c007502c3039e955a954242b8d29cbfc8293ea4`.
Three ShaderMaterials bind Chain, Polished and Rebuilt in_play slots. No new
image/audio; the painted identity source remains unchanged. Static local-space
finishes; existing ball holes/rotation spots and all collision shapes retained.

AV-S1 session 4 — original item-local Copper skin and Title Weld geometry.
No donor art, raster edits or new audio; existing identity atlas is unchanged.
Only two in_play cosmetic scenes bound; hosts and collision shapes unchanged.

| Source | SHA-256 |
|---|---|
| `assets/items/salvage/modification.gd` | `64ad79054753c773ad8619c2804d9526cd85a6eb865837fb8eb7eeff01728f64` |
| `assets/items/salvage/coating.gdshader` | `be65166579b49a5fe49d9e32c8c56e5755d30d2129701fac2b970b35cd90c552` |

AV-S1 session 5 — six original activation annotations and static variants.
No donor sources or raster/audio edits. Reduced resources are AtlasTexture views
of the unchanged identity atlas; normal/reduced cues use the existing AbilityStyle
contract and resolver-only event attribution.

| Source | SHA-256 |
|---|---|
| `src/presentation/salvage_s1_events.gd` | `01f2f067c24cd1e8aa20730d5c83cc531b4f4893092ef65a2926f351c0838a79` |
| `src/presentation/salvage_s1_glyph.gd` | `b67af3a495338c04e3683cccbf3226f8c8d220e7b0bbb716af980871f4367860` |

## AV-S1 session 6 — original Salvage item foley (2026-12-01)

No recordings, samples or donor audio. tools/author_salvage_s1_audio.py calls
the existing original author_foley.py, then applies authored layered rhythms,
3 ms onset/12 ms tail tapers and -6.745 dBFS peak normalization. Mono 22050 Hz
16-bit PCM; Godot QOA imports, no loops. Recipes/RMS/source hashes:
assets/audio/salvage_s1_sources.json. Byte-identical regeneration verified.

| Sound | Material / pitch / duration | SHA-256 |
|---|---|---|
| `sound.pin.chain.wav` | metal / 420 Hz / 0.38 s | `e0190b45cdc1b3b3d2c244be5d96e66fbbae60d3a5ded8547526ec2107ef0f8e` |
| `sound.pin.polished.wav` | metal / 1180 Hz / 0.3 s | `63fcb1603031015d01c8ac599daa045a9077252fec27fc40d4f6f8dfd1984438` |
| `sound.pin_mod.copper_coating.wav` | metal / 760 Hz / 0.3 s | `96729d2889b98bb5928f2e8ec7fd26552a4e8954a9d6da82d0c3016d66cc7bf8` |
| `sound.ball.rebuilt.wav` | wood / 185 Hz / 0.36 s | `c904c66b485bc7efe516c678a281c2dcde63b495fa8d62fec3bf9edea1f4fff2` |
| `sound.ball_mod.title_weld.wav` | metal / 540 Hz / 0.42 s | `f899e11853a6570a4315f288a5e8bc9dd680d4dacc4628a876e8c612d0dc24d3` |
| `sound.charm.carbon_copy.wav` | paper / 680 Hz / 0.32 s | `9c8a1f1d8993b184c889fe7709ef82022cd9939edbc20ae73e9383c36c1990e1` |

Generator SHA-256: `45ec69111905ca206709504fd7078f4d44b5779007767ce492b28655299bb154`.


## AV-S1 session 7 — Binder evidence (2026-12-01)

No new source assets or derivatives. Existing six painted identities verified
through real Binder controls by JAVS1B; six portrait captures in
artifacts/av-s1/binder/rendered/ (ignored, regenerable). All existing source and
resource hashes unchanged. Fresh-career locked-state dimming preserved.


## AV-S1 session 8 — native Shop/settings evidence (2026-12-01)

No new artwork, derivatives or audio sources. JAVS1S uses existing six identity
resources in real Shop offer sheets; JAVS1 now drives native motion/effects
controls. Twelve Shop and three effects-off captures are local/ignored,
regenerable by the registered journeys. Original source PNG SHA-256 reverified:
`05bed1c0246d57bce1ea33e3beabc104ee4b95e96c8efe546fd470bf1def8b80`.
No resource hashes changed.


## AV-S1 session 9 — native Mute/Skip evidence (2026-12-01)

No new source/derivative assets; existing identity/effects/audio resources reused.
JAVS1N adds three ignored native outcome captures with real Mute/Skip input and
engine dispatch assertions for Chain, Polished, Copper and Carbon Copy. All
existing source hashes remain unchanged.

## AV-S1 completion — session 10 (2026-12-01)

No new artwork/audio sources or derivatives. Existing six identity sets, spatial
treatments, activations/reduced resources and sounds are now fully evidenced;
only the twelve artwork/effects_audio flags change in the catalogue. Expanded
JAVS1N supplies all-six paid normal/reduced and native negative/settings evidence;
JAVS1COPY supplies multiplier/payout/quiet/missing-source cases. Source PNG
SHA-256 reverified unchanged:
`05bed1c0246d57bce1ea33e3beabc104ee4b95e96c8efe546fd470bf1def8b80`.
Captures are ignored/regenerable; see AV-S1.md Session 10.


## AV-S2 session 1 — painted identity atlas (2026-12-01)

Original OpenAI-generated artwork; no external donor or sampled source. Style
reference is original AV-S1 art. Prompt/parameters: assets/items/salvage/source.AV-S2.txt.
Generated PNG retained intact; AtlasTexture views select five 512px cells, sixth
cell unused. OpenAI service terms apply; no exclusive copyright claim. Gold Ball
reuses its existing D01 source/resources unchanged. No activation/audio claim.

| Source/resource | SHA-256 |
|---|---|
| `assets/items/salvage/source.AV-S2.png` | `20bcac15e8e49ad63ae908e6c9de76b9146d6648f51228f3dce2fc21579f75bb` |
| `assets/items/d01/source.ball.gold.png` | `a023d9a258003e91be3ea7bdffc7c3be25b97dc21b78327ccf1d7e2e6a113771` |
| `tools/author_salvage_s2_identities.py` | `c6e104b7d579a6d88984cca52f3be55ebbca2aad6c406ded99bfa568bc74a8f8` |
| `assets/items/salvage/icon.pin.iron.tres` | `6962fe4c5794adf58b8f135ff17168acedb4092a3011adb3149bfc667bf31cd3` |
| `assets/items/salvage/card.pin.iron.tres` | `6962fe4c5794adf58b8f135ff17168acedb4092a3011adb3149bfc667bf31cd3` |
| `assets/items/salvage/rarity_treatment.pin.iron.tres` | `fc3b8b0abd31bde3515cb1e9dffe4f5557c0a850b3e37ba8a96ac1db6bf7e144` |
| `assets/items/salvage/icon.ball_mod.ballast.tres` | `cfb590329a8c1687fbc22f911084251a2ea5d1fa6f09edfd20c14c5157c8ae7c` |
| `assets/items/salvage/card.ball_mod.ballast.tres` | `cfb590329a8c1687fbc22f911084251a2ea5d1fa6f09edfd20c14c5157c8ae7c` |
| `assets/items/salvage/rarity_treatment.ball_mod.ballast.tres` | `fc3b8b0abd31bde3515cb1e9dffe4f5557c0a850b3e37ba8a96ac1db6bf7e144` |
| `assets/items/salvage/icon.ball_mod.true_rail.tres` | `82b36339486110cfdaf1f75b6d4016a15e16ca86f166de29d049e9a598b89392` |
| `assets/items/salvage/card.ball_mod.true_rail.tres` | `82b36339486110cfdaf1f75b6d4016a15e16ca86f166de29d049e9a598b89392` |
| `assets/items/salvage/rarity_treatment.ball_mod.true_rail.tres` | `fc3b8b0abd31bde3515cb1e9dffe4f5557c0a850b3e37ba8a96ac1db6bf7e144` |
| `assets/items/salvage/icon.pin_mod.spread.tres` | `7fec23a5b58105405c44912a7da023e99803f935aaabd7ae8236157f943d1b99` |
| `assets/items/salvage/card.pin_mod.spread.tres` | `7fec23a5b58105405c44912a7da023e99803f935aaabd7ae8236157f943d1b99` |
| `assets/items/salvage/rarity_treatment.pin_mod.spread.tres` | `fc3b8b0abd31bde3515cb1e9dffe4f5557c0a850b3e37ba8a96ac1db6bf7e144` |
| `assets/items/salvage/icon.pin_mod.strongbox.tres` | `83c99013ba9b13bdbe1fa09d2aa7127ada587511a2e9782517f868117c9c165e` |
| `assets/items/salvage/card.pin_mod.strongbox.tres` | `83c99013ba9b13bdbe1fa09d2aa7127ada587511a2e9782517f868117c9c165e` |
| `assets/items/salvage/rarity_treatment.pin_mod.strongbox.tres` | `fc3b8b0abd31bde3515cb1e9dffe4f5557c0a850b3e37ba8a96ac1db6bf7e144` |

## AV-S2 session 12 — live Gold and Iron finishes (2026-12-02)

Original item surface shader authored for the existing production meshes. Gold
reuses D01's paneled brass identity, with a coin slot and three pips; Iron follows
the original AV-S2 dark steel, rivets and copper collar. No external donor, new
raster, audio or changed source PNG. Object-space markings turn with the bodies;
existing finger holes/roll markers remain. Gold's D01 preview scene remains in
place for historical authored previews, but the live catalogue now resolves a
material. Both in_play resources bind through existing presentation adapters.

| Resource | SHA-256 |
|---|---|
| `assets/items/salvage/opening_metal.gdshader` | `931cb0fb8981e43b2a12baf59926928cc96e1f5d81715f8bd95f7333c311c64d` |
| `assets/items/salvage/in_play.ball.gold.tres` | `6ee66d10ed9d38626c0b7822be22553a4886611f2c283db70a0464ef06ab6125` |
| `assets/items/salvage/in_play.pin.iron.tres` | `94f7770a10c6ba5f3132fff2e6868bf77338440e4d96464ac8d6dc454330fb32` |

## AV-S2 session 13 — Spread chosen-neighbour treatment (2026-12-02)

Original procedural presentation matching the retained AV-S2 painted paired
collars/copper brace. No new raster source, external donor, recording or texture
change. The real Pins map gets a border-to-border directed connector; the actual
pin deck gets two slot rings and one brace. Read-only RunInventory.mod_links,
link_choices and RivalRules.frame_loadout supply endpoints and active state.
Static geometry supports reduced motion; no animation or payout is implied.
Rust dims the effective suppressed link; Ability Effects off hides it. No
catalogue slots or flags changed. Existing source PNG hashes remain unchanged.

Presentation SHA-256: `5ec3325edb011c153ba15dbe8a1795c86a99f5b543286e0668b1657bd2ea62a7`
(`src/presentation/salvage_s2_presentation.gd`).

## AV-S2 session 14 — opening-pool attachments (2026-12-02)

Original authored steel/copper geometry matching the retained painted Ballast,
True Rail and Strongbox identities. No external donor, new raster or recordings.
Ballast: steel collar, six weight blocks, twelve copper bolts. True Rail: dark
steel/copper guide bands and a bounded trace of actual rolling positions only.
Strongbox: strapped box, copper rails, lock plate and keyhole. Existing adapter
attaches meshes only; no collision/physics changes. Source PNGs unchanged.

| Resource | SHA-256 |
|---|---|
| `assets/items/salvage/opening_modification.gd` | `c1380a0bd348fb3cd51130b50ce9bddeaaafe5556d954b84cbdd96654eed475d` |
| `src/presentation/salvage_s2_presentation.gd` | `79429bcce669279cb0d86ae27cbf564e9cd5a1496466d9d2e9ae8d1a53dbe4f2` |
| `assets/items/salvage/in_play.ball_mod.ballast.tscn` | `7af91bf809d6a697b4c263aba3807aa24fcac65c857aec8d6e351685709cf09f` |
| `assets/items/salvage/in_play.ball_mod.true_rail.tscn` | `2aedbc31cfa11829c692eed1b170e6d866948b537c52fbe2518ab511e6db4342` |
| `assets/items/salvage/in_play.pin_mod.strongbox.tscn` | `56c65c72ac0f2cde631ccc54efcfd63e90eb8ac805e62e99ede080c4926ec4fd` |


### AV-S2 Session 15 — paid scoring cues

Codex-authored procedural glyphs reuse the existing D01 Gold and AV-S2 painted
source atlases; their original provenance remains unchanged. No new external
source, raster editing or audio. Four activation styles plus static reduced
resources; see AV-S2 handoff for limits.

| Resource | SHA-256 |
|---|---|
| `src/presentation/salvage_s2_events.gd` | `d8ec19b8ae2173c21088199d33693820512cb4875a9b9c9fe39f1211cf1eb6d6` |
| `src/presentation/salvage_s2_glyph.gd` | `ca58fdb4db03b1a20437e10471fd9ac145162642840af07d62227a7d9dacceaf` |
| `assets/items/d01/source.ball.gold.png` | `a023d9a258003e91be3ea7bdffc7c3be25b97dc21b78327ccf1d7e2e6a113771` |
| `assets/items/salvage/source.AV-S2.png` | `20bcac15e8e49ad63ae908e6c9de76b9146d6648f51228f3dce2fc21579f75bb` |
| `assets/items/salvage/activation.ball.gold.tres` | `35da3570ca355b582726f2fb8338d4eae44bb62257c924f378d11d780336b9eb` |
| `assets/items/salvage/activation.pin.iron.tres` | `dd0c38d2ae2b90e3e702940961f8fd17d8586e9be1e974527c0ab47935095a88` |
| `assets/items/salvage/activation.pin_mod.spread.tres` | `6a1fd6dcb2ca005f7d2f9f03c65fd8073a259df8a00765c6bc540dd9ee54bc57` |
| `assets/items/salvage/activation.pin_mod.strongbox.tres` | `0c9ac5d5c449910f8faa8b173cd49ef801fa2846806107fc5b04ed8e46152490` |
| `assets/items/salvage/reduced_motion.ball.gold.tres` | `e12fcaf50103dec76db5c3b7ea6f98a464017b87fba40619b015c881dc2d3f11` |
| `assets/items/salvage/reduced_motion.pin.iron.tres` | `6962fe4c5794adf58b8f135ff17168acedb4092a3011adb3149bfc667bf31cd3` |
| `assets/items/salvage/reduced_motion.pin_mod.spread.tres` | `7fec23a5b58105405c44912a7da023e99803f935aaabd7ae8236157f943d1b99` |
| `assets/items/salvage/reduced_motion.pin_mod.strongbox.tres` | `83c99013ba9b13bdbe1fa09d2aa7127ada587511a2e9782517f868117c9c165e` |


### AV-S2 Session 16 — committed launch cues

Codex-authored copper weight blocks and straight guide annotations reuse the
existing AV-S2 painted atlas. No new external/raster/audio source. Ballast
reads actual mass_scale; True Rail requires actual drift_hold. Static reduced
textures reuse the original icon regions; glyph motion freezes under either
reduced setting. Original atlas provenance unchanged.

| Resource | SHA-256 |
|---|---|
| `src/presentation/salvage_s2_events.gd` | `80d6b2f1838900ceaaa26b6efe90721c60b748fa4d94c27741c6f4b7d2b4edd8` |
| `src/presentation/salvage_s2_glyph.gd` | `bb324a2ce135b42c7b133432ab829c5be2419f0c38c1f8be4101644e2ccaae07` |
| `src/presentation/salvage_s2_presentation.gd` | `fc525a60dd3e8b3bb67175d3e97cc3d4ffba8d22748f88a186d200ffd35eb633` |
| `assets/items/salvage/source.AV-S2.png` | `20bcac15e8e49ad63ae908e6c9de76b9146d6648f51228f3dce2fc21579f75bb` |
| `assets/items/salvage/activation.ball_mod.ballast.tres` | `c096907900651bd38935fffeaba70040d8274c7d27830616918bba8b82bb2002` |
| `assets/items/salvage/reduced_motion.ball_mod.ballast.tres` | `cfb590329a8c1687fbc22f911084251a2ea5d1fa6f09edfd20c14c5157c8ae7c` |
| `assets/items/salvage/activation.ball_mod.true_rail.tres` | `922cb5641e60cb9d2a3635a7b51b56bf3e3c22a106ebdcab3cea6492fd71cda5` |
| `assets/items/salvage/reduced_motion.ball_mod.true_rail.tres` | `82b36339486110cfdaf1f75b6d4016a15e16ca86f166de29d049e9a598b89392` |


### AV-S2 Session 17 — six material sounds

Original deterministic procedural foley, no recordings or external samples.
Authoring: tools/author_salvage_s2_audio.py layers the existing author_foley.py
material synthesizer. Mono 22,050 Hz / 16-bit PCM; 0.28–0.38 seconds, every
peak -6.745 dBFS, 3 ms attack/12 ms tail taper, Godot compression mode 2.
Detailed recipes/peak/RMS are assets/audio/salvage_s2_sources.json. These sounds
are event identities, not a literal count of paid coins or physical impacts.

| Resource | SHA-256 |
|---|---|
| `tools/author_salvage_s2_audio.py` | `6245b02a95a1c6f58038affba4a6c16689b691a9912916910d7756d96c6d0099` |
| `tools/author_foley.py` | `05f2f6ff2bf7af1024bdc5e9cadac5ba1ae9aea2e844c4187ddfae0167614284` |
| `assets/audio/salvage_s2_sources.json` | `28901a058f089ac35cf7dc38ec62f02ede94e5d624bb4bc09b17277d80c2cebb` |
| `assets/audio/sound.ball.gold.wav` | `d6b9ed7bf1a8db919c7604151b6bded693c228643a1d6d0aa29f247dc51b81ce` |
| `assets/audio/sound.pin.iron.wav` | `cb250afa2d60678dc0c185d181410d851150adbb326806d09988bc9c1015d9ca` |
| `assets/audio/sound.ball_mod.ballast.wav` | `8d5b3d2631a9ba8c752f72fe42e2b28b70114e3156ba5a8f628023ae2fc3b414` |
| `assets/audio/sound.ball_mod.true_rail.wav` | `3efca9feb50b0da03481980b99f978e81f4d6c5a245fe740c5706e1b056c3bf9` |
| `assets/audio/sound.pin_mod.spread.wav` | `9d8be8a4f4e6b2d5678ee5769e17820e520c8c028bb0f1a1914d16fef2ac0d84` |
| `assets/audio/sound.pin_mod.strongbox.wav` | `f569bef0d784c9cddb0421937bc5d3d9c71b099a786e410ca5b62b156e748e97` |


### AV-S2 Session 18 — native evidence only

Shop/Binder portrait and landscape journeys and a Frugal standing-Strongbox
case use existing art/audio unchanged. No new source or derivative assets.
See AV-S2 handoff for generated capture paths and remaining evidence.


### AV-S2 Session 19 — native settings and HUD clearance

Existing raster/audio sources unchanged. Authored launch glyph now positions
below the actual HUD edge, preserving portrait and landscape clearance.
Native normal/reduced/flash/settings evidence uses the existing resources.

| Resource | SHA-256 |
|---|---|
| `src/presentation/salvage_s2_presentation.gd` | `d2491a40ed2e48fdffc6b82187036d221f3553c5a3eb920f41f27ecd5ef22df3` |


### AV-S2 Session 21 — final evidence and completion audit

No new raster, audio or presentation source. Native Rust-standing Strongbox
and alternate/repaired/restored Spread captures reuse the existing sources.
All 38 category-required resources load in Godot 4.5.2. Three extra modification
attachments also remain supplied. Spread's optional in_play slot stays empty:
AuthoredBatches.SLOTS.default requires the six art/effect slots, and its dynamic
reach is drawn from the live inventory by salvage_s2_presentation.gd.
Only twelve catalogue artwork/effects_audio booleans change; no gameplay data.

Rechecked source hashes:

| Source | SHA-256 |
|---|---|
| `assets/items/salvage/source.AV-S2.png` | `20bcac15e8e49ad63ae908e6c9de76b9146d6648f51228f3dce2fc21579f75bb` |
| `assets/items/d01/source.ball.gold.png` | `a023d9a258003e91be3ea7bdffc7c3be25b97dc21b78327ccf1d7e2e6a113771` |
| `assets/audio/salvage_s2_sources.json` | `28901a058f089ac35cf7dc38ec62f02ede94e5d624bb4bc09b17277d80c2cebb` |
| `src/presentation/salvage_s2_presentation.gd` | `d2491a40ed2e48fdffc6b82187036d221f3553c5a3eb920f41f27ecd5ef22df3` |

## AV-S3a — first three Salvage Charm identities (2026-12-03)

Original OpenAI-generated painted pixel atlas, followed by OpenAI transparency
edit. Final source retained intact: `assets/items/salvage/source.AV-S3a.png`, SHA256 `ffb81ad2797cad3087cd897d71ae492503b80b63a00363dd24e033d74f597509`.
Prompt/provenance: `assets/items/salvage/source.AV-S3a.txt`. No external donor
images or recordings; OpenAI service terms apply, no exclusive copyright claim.
Tin Tally, Rubber Band and Cast Iron each use one 512-square top-row region
for icon/card; original copper/charcoal StyleBox rarity treatment authored in
`tools/author_salvage_s3_identities.py`. No activation/audio sources yet.

### AV-S3a material activations and sound (2026-12-03)

Original code-drawn tally ticks, elastic rings and foundry stamps in
`src/presentation/salvage_s3_glyph.gd`, driven by resolver count/amount. Static
under reduced motion/flash. Reduced resources reuse intact AV-S3a atlas regions.
No new raster sources or shader variants.

Original deterministic synthesized foley, no external samples or recordings,
authored with `tools/author_salvage_s3_audio.py` and existing author_foley.py.
Mono 22050 Hz PCM, peaks -6.745 dBFS. Manifest records recipes, RMS and hashes:
`assets/audio/salvage_s3_sources.json`.
- charm.tin_tally: metal, 1780 Hz, 0.26 s; SHA256 `7e983854415cb508b48e4f61b5c65f5d6638edda0e49b16e72cdb65ba1f3125a`.
- charm.rubber_band: rubber, 520 Hz, 0.3 s; SHA256 `d64b693870b864c35fd890a2aba77ac1b1f9382b7e858aef3590e43d8b2b0f5a`.
- charm.cast_iron: metal, 185 Hz, 0.34 s; SHA256 `53a152ffd78d5b1e9c5f69c9d263f5f4f8da7104ad82aa3a86e37d0664d56dd7`.

### AV-S3b — Workshop, Bare Metal, Scrap Dealer (2026-12-04)

Original OpenAI-generated transparent painted pixel atlas, retained intact at
`assets/items/salvage/source.AV-S3b.png`, SHA256 `5335251549534f7da191640af9dcb0dfa1c159bfc7da4c430151f575db3b1220`.
Prompt/provenance beside it in source.AV-S3b.txt. OpenAI service terms apply;
no external donor sources, no exclusive copyright claim. Three 512-square
top-row regions supply icon/card; original copper/charcoal rarity StyleBoxes.
Authoring: tools/author_salvage_s3b_identities.py. No effects/audio sources yet.

### AV-S3b — Workshop/Bare Metal cues and foley (2026-12-04)

Original code-drawn tool pegs per resolver count and paired steel outlines for
confirmed Bare Metal ×2; static under reduced motion/flash. Existing transparent
AV-S3b atlas reused intact for reduced resources. Original synthesized metal
foley via tools/author_salvage_s3b_audio.py and author_foley.py, no donor samples.
Mono 22050 Hz PCM; peaks -6.745 dBFS; recipes/RMS in salvage_s3b_sources.json.
- charm.workshop: 740 Hz, 0.3 s; SHA256 `09f6cfdb61baa1728d8fbbd1bca9d23cbf60e5663ca084bba9c2ba3bad513128`.
- charm.bare_metal: 960 Hz, 0.36 s; SHA256 `283189e5d1a106b4052e480cf12431be7893cc9ae53be54f7ce402548b3bc6a6`.

### AV-S3 — Scrap Dealer confirmed shop payout (2026-12-04)

Original code-drawn dropping coin/counter line in salvage_s3_glyph.gd;
read-only ledger presentation in salvage_s3_shop.gd. AV-S3b atlas reused intact
for reduced resource. Original deterministic 1640 Hz metal coin foley, two taps,
0.32s mono 22050 Hz PCM, peak -6.745 dBFS. No donor samples. Authoring script
`tools/author_salvage_s3d_audio.py`; recipe/levels in salvage_s3d_sources.json.
Sound SHA256 `1be6ae77847a239cfb32c6ff6a424b5139b74a7e5b22d744c94a27bd2e785d1d`.

## AV-S4a — repair identities (2026-12-04)

- IDs: pin.patched, pin_mod.patch, consumable.quick_fix; card/icon/rarity only.
- Original OpenAI generation plus transparent-background edit; full prompts in
  assets/items/salvage/source.AV-S4a.txt. No donor image, no local pixel editing.
- Immutable final PNG: assets/items/salvage/source.AV-S4a.png (1536×1024).
- SHA256: `0acafc2cc09392fcffd0237074ada1798230209e6f6f2a841410be7b5137d916`.
- Three top-row 512×512 AtlasTexture regions; original source retained intact.
- OpenAI service terms apply; no exclusive copyright claim. No audio this session.

## AV-S4 Kit — identity (2026-12-04)

- kit.salvage card/icon/rarity: original OpenAI image, no donor or local pixel edit.
- Source: assets/items/salvage/source.AV-S4-kit.png (1254×1254), retained intact.
- Prompt: source.AV-S4-kit.txt beside the PNG.
- SHA256: `cb79fbfd236646d18410d3a018689410bfe6078821ac2833a7e737ea106bc610`.
- OpenAI service terms apply, no exclusive copyright claim. No audio this session.

## AV-S4 repair presentation/audio (2026-12-04)

Original code-authored wood/tin shader, stitched Patch overlay, repair glyphs and
Rust protection map; existing painted identities reused intact. Original synthetic
foley, no donor recordings. Reproduce with tools/author_salvage_s4_audio.py;
mono 22050 Hz, peak -6.745 dBFS, manifest assets/audio/salvage_s4_sources.json.
- pin.patched: wood 530 Hz, 0.3s, SHA256 `dc78f7955e45503c3a81b6c2a4032c44e89a8151aa22cdf8d8cf0894a3680d31`.
- pin_mod.patch: metal 1150 Hz, 0.26s, SHA256 `59d1261bb44704c3d4d2111462680374ab78a61d01c2e3e06e40166b813ff031`.
- consumable.quick_fix: metal 780 Hz, 0.38s, SHA256 `8f872ebc10f89f73b7a344735b27aa0bd381e6cce4228e5ab133ccd089a913a2`.

AV-S4 Session3 completion audit (2026-12-04): no new sources. Original repair atlas
and the three WAV hashes above verified unchanged. Native close production views
and six settings modes complete evidence for pin.patched, pin_mod.patch and
consumable.quick_fix; both art flags now true. See AV-S4 handoff Session3.

## AV-S4b — remaining repair identities (2026-12-04)

- IDs: consumable.strip_and_refit, consumable.elbow_grease,
  shop_upgrade.repair_bench, shop_upgrade.scrap_stall; card/icon/rarity only.
- Original OpenAI generation; no donor images or local pixel editing. Prompt:
  assets/items/salvage/source.AV-S4b.txt. OpenAI service terms apply; no exclusive
  copyright claim. Full immutable RGBA source retained, 1254×1254.
- Source: assets/items/salvage/source.AV-S4b.png.
- SHA256: `9953831172b71e300892ba8dbbb5cac368a3ddd263a5c77412386f1dd1769534`.
- Four 627-square AtlasTexture quadrants, in the ID order above. No resizing,
  cropping or postprocessing of the source. Existing copper/charcoal rarity style.
- No effects/audio completion claim. Native contact, Binder and Shop evidence in
  AV-S4 handoff Session4. WebP0.9 import policy; original PNG remains intact.

## AV-S4 Strip and Refit transfer cue (2026-12-04)

Existing painted identity/source.AV-S4b.png reused intact. Original code-authored
transfer arrow with the actual source/destination positions; moving copper dot
in normal mode, static in reduced-motion/reduced-flash. Ephemeral cue in the hand
status row. Original deterministic metal foley, no donor recordings:
- consumable.strip_and_refit: 960Hz, 0.42s, clicks at 0/0.17s, mono22050Hz,
  peak -6.745dBFS, RMS -21.215dBFS.
- SHA256 `f1bc3d5fc76dd830d7b7f00d96f7fcbef3c078e05055703902f8eabe520541f0`.
- Recipe: tools/author_salvage_s4b_audio.py; measured metadata and hash in
  assets/audio/salvage_s4b_sources.json. No new image sources.

## AV-S4 Elbow Grease throw presentation (2026-12-05)

Existing grease-tin/rag identity source.AV-S4b.png reused intact. Original
code-authored dark two-tone trail (at most64 observed world-space ball samples),
static mass cue and armed status-row icon. Geometry/materials/physics unchanged;
no shader-feature toggles. Original deterministic low wooden thud, no donors:
- consumable.elbow_grease: 180Hz, approximately0.45s, layers at0/0.07s,
  mono22050Hz, peak-6.745dBFS, RMS-25.124dBFS.
- SHA256 `6a0771d1c244a65d4df53e96d63429b9bfc4584336f6e6bce15c6a098c4d79aa`.
- Recipe: tools/author_salvage_s4b_audio.py; measured metadata and hashes in
  assets/audio/salvage_s4b_sources.json. Regenerated Strip and Refit bytes unchanged.

## W17-1 — Repair Bench and Scrap Stall presentation; Salvage Kit (Claude, 2026-12-07)

Existing painted identities reused intact: source.AV-S4b.png (the bench and the
stall, Codex) and source.AV-S4-kit.png (the Kit). Reduced-motion slots are
AtlasTextures of the same regions. Original code-drawn cues (salvage_s4_glyph.gd):
a vice's jaws closing with "N-PIN MENDED", a coin rising with "+$N"; static under
reduced motion or flash. The shop's rack map marks the mended spot with the
bench's icon. Original deterministic metal foley, no donor recordings:
- shop_upgrade.repair_bench: 520Hz, 0.5s, ratchet layers at 0/0.11/0.22s,
  mono22050Hz, peak -6.745dBFS, RMS -21.464dBFS. SHA256 `e7cf2000cbd97588fc6989fe43c0dc8758ff8d5dc1d3126dc32dada1de7bc00c`.
- shop_upgrade.scrap_stall: 1480Hz, 0.4s, layers at 0/0.08s, mono22050Hz,
  peak -6.745dBFS, RMS -22.816dBFS. SHA256 `0d9e1e9b481cc3db2273f2a64b9721f46da679d9a08173a413fc3b9046b8ae11`.
- Recipe: tools/author_salvage_s4c_audio.py; measured metadata and hashes in
  assets/audio/salvage_s4c_sources.json.

## W17-2 — Salvage mastery items' effects and sounds (Claude, 2026-12-07)

The eight AV-S5 painted identities are reused intact (their icons sit in each cue).
Original code-drawn cues (salvage_s5_glyph.gd), each showing the resolver's count:
material plates (Alloy Pin, Mixed Bag), links to the modified neighbours (Shared),
a blueprint grid (Rebuild), the kit's five slots (Full Kit), vice jaws with "N MENDED"
(Mended), a shield arc (Rust Proof) and a scrap stack (Scrap Pile); static under
reduced motion or flash. Full Kit and Mended ring their counted pins on the score
rack; Shared links its pin to them. Original deterministic foley, no donor recordings
(mono 22050 Hz, peak -6.745 dBFS):
- pin.alloy: metal, 880 Hz, 0.35 s, layers at 0/0.06 s, RMS -22.040 dBFS. SHA256 `89d569ffc52c4c135b5085b1c50243051ccea836938ead7209db12874b1c3f09`.
- pin_mod.shared: metal, 1180 Hz, 0.32 s, layers at 0/0.05/0.1 s, RMS -21.985 dBFS. SHA256 `befeba823726b089e4c907dabce1013d546adced11948e08f4436dccd9b728a0`.
- consumable.rebuild: wood, 300 Hz, 0.45 s, layers at 0/0.09/0.18 s, RMS -24.350 dBFS. SHA256 `a084730fb65dd69dab91ba26237c3df666c9ec17856372e8d443193c0243f5c4`.
- charm.mixed_bag: metal, 640 Hz, 0.40 s, layers at 0/0.04/0.08 s, RMS -22.911 dBFS. SHA256 `c1e5e18df3a5b8b84ae3f8ed590142a8953be3b5cd2bebe9c1e3a7173d47b3ac`.
- charm.full_kit: metal, 520 Hz, 0.55 s, layers at 0/0.1/0.2 s, RMS -21.466 dBFS. SHA256 `7fac5a617f1da41a1cab05ed2f9270607f620a15970737496258825b7a3f85ae`.
- charm.mended: metal, 420 Hz, 0.50 s, layers at 0/0.12 s, RMS -21.645 dBFS. SHA256 `45a4e14dbcb114eb342669795d6f2b0c92a6516b4cf1421ad068fa5cbcc20cff`.
- charm.rust_proof: glass, 1600 Hz, 0.50 s, layers at 0/0.07 s, RMS -24.868 dBFS. SHA256 `863961a33282999bb0a7f8c0895454d21233675268b196dcdbbe531bff1d1cba`.
- charm.scrap_pile: metal, 1900 Hz, 0.40 s, layers at 0/0.05/0.1/0.16 s, RMS -21.694 dBFS. SHA256 `428caa2cee1f77ec6e80d5fd3b1fc944a2f8d33088b6911e5d8e5197f5b78f60`.
- Recipe: tools/author_salvage_s5_audio.py (also writes the activation styles);
  measured metadata and hashes in assets/audio/salvage_s5_sources.json.

## AV-S5 — Salvage mastery items and goal ribbons (Claude, 2026-12-06)

Reassigned from Codex by the owner (2026-12-06) while Codex is away. Generated by
the owner in Google AI Studio with Nano Banana Pro (Gemini 3 Pro Image) from Claude's
prompts (docs/art/briefs/AV-S5-prompts.md); the reference images were the game's own
Salvage art (AV-S3 Charms; three Clubhouse ribbons and the Salvage trophy). No external
donor image. Google's terms for generated output apply; no exclusive copyright or
independent legal clearance is claimed. Google marks its output (a visible corner
sparkle, cut away here; an invisible SynthID watermark, which stays in the pixels).

Raw outputs, kept intact as lossless WebP (pixel-identical to the PNGs returned) in
`assets/items/salvage/sources/` (ignored by Godot, so never in a build):
- `AV-S5-items.webp`, 2528x1686, the eight items. PNG SHA256 `584d64c5a5de4ded427f9993a0e0c94af1134eac25aab162b6f00daa1c4fb7e2`.
- `AV-S5-ribbons.webp`, 2048x2048, Mixed Metal and Rust Proof used (its Full Kit was
  doubled and on a stand). PNG SHA256 `3074fcebaf162e9d27769198d97ea05b34e869a84706f19b6385d928a4c02494`.
- `AV-S5-full-kit-ribbon.webp`, 2880x1440, the single middle ribbon used. PNG SHA256 `425597846aef01d2fca259771626827aa5ffe02ea696eb6bb7eaadfa00930faf`.

Runtime files, all made by `tools/author_salvage_s5_art.py` from those (unlike the
OpenAI sheets, these are processed: magenta keyed to alpha, cut out, scaled):
- `assets/items/salvage/source.AV-S5.png`, 4x2 atlas of 512 cells (Alloy Pin, Mixed Bag,
  Shared, Rebuild; Full Kit, Mended, Rust Proof, Scrap Pile). SHA256 `acd450407b8e19251375b0b7554eb40e1014d66b89b51ecf7057470fad4992dd`.
  Rebuild's blueprint drawing (12 pins in rows 1, 2, 4, 5) is redrawn in code as a ten-pin
  rack in the sheet's line colour; the rest of the blueprint is as generated.
- `assets/clubhouse/ribbon.mixed_metal.png` `ebadfb8ce98bafaf94f76098e9d55a880840d71d0eb96500aabb365f3c83be56`,
  `ribbon.full_kit.png` `ca227c50227b29ac032254a54118ba01f5b26fbdf389429a9ec104cd94f14377`,
  `ribbon.rust_proof.png` `86435e4b81acdf85cacc8a09cf300709b081df5882528bc6999c81468d907ca6` (768 square).
- icon/card/reduced_motion AtlasTextures; rarity_treatment the Salvage frame (AV-S3's).
- `assets/items/salvage/alloy.gdshader` + `in_play.pin.alloy.tres`: original
  code-authored lane material, iron/copper/brass/steel bands with weld beads; static.

Art flags on for the eight; effects/audio not yet (activations and sounds follow).
WebP 0.9 import (PACK-A rule).

## KIT-ART — the Neon Kit and the Tournament Kit (Claude, 2026-12-07)

The owner's play notes (2026-12-07) asked for the two kits' art. Generated by the owner in
Google AI Studio with Nano Banana Pro (Gemini 3 Pro Image) from Claude's prompts
(docs/art/briefs/KIT-ART-prompts.md); the reference images were the game's own art
(the House Kit bag, the Salvage Kit, and the Hook, Glow, Spare and Echo Ball cards). No
external donor image. Google's terms for generated output apply; no exclusive copyright
or independent legal clearance is claimed. Google marks its output (a visible corner
sparkle, cut away here; an invisible SynthID watermark, which stays in the pixels).

Raw outputs, kept intact as lossless WebP (pixel-identical to the PNGs returned) in
`assets/items/kits/sources/` (ignored by Godot, so never in a build):
- `KIT-ART-neon.webp`, 3552x1184, two bags; the left one used. PNG SHA256 `2b4115bad228fde414b787c5f83f64d0aa4bbaaff5a6b6de9da6768b7c4ff8ba`.
- `KIT-ART-tournament.webp`, 2048x2048. PNG SHA256 `cd55d899a2fd71561ee2f8b480b922171ee6c6fb365733545ca7b224dd31ab1f`.

Runtime files, made by `tools/author_kit_art.py` from those (magenta keyed to alpha, cut
out, scaled to 1024 square; the Neon bag keyed by distance to the backdrop's colour so its
pink neon trim stays):
- `assets/items/kits/kit.neon.png` `6954dcd6313513802dc4e563b81c09c9c975be0ec053f8f2f3dc3bf0d5e7bd84`.
- `assets/items/kits/kit.tournament.png` `b22421b1881378cdd01bcf2a519b3bd4b07741545318437c23eb5a7e82efe676`.
- icon/card/reduced_motion AtlasTextures; rarity_treatment Neon's card frame for the Neon
  Kit, the House frame for the Tournament Kit (a House League prize).

Art flags on for both; effects/audio not yet. WebP 0.9 import (PACK-A rule).

## W18-4 — Royal League Nano art: rivals, plaques, trophy, rooms and thirteen items (Claude, 2026-12-08)

Owner, 2026-12-07: art that would have gone to Codex is Nano's until 2026-12-10. Generated
by the owner in Google AI Studio with Nano Banana Pro (Gemini 3 Pro Image) from Claude's
prompts (docs/art/briefs/ROYAL-NANO-prompts.md); the reference images were the game's own
art (a House rival sheet, three plaques, the House, Neon and Salvage trophies, the House and
Salvage rooms, four House items, the kits). No external donor image. Google's terms for
generated output apply; no exclusive copyright or independent legal clearance is claimed.
Google marks its output (a visible corner sparkle, cut away here; an invisible SynthID
watermark, which stays in the pixels). Owner, 2026-12-08: "push it out and see what it looks
like in-game, then make adjustments as needed."

Raw outputs, kept intact as lossless WebP (pixel-identical to the PNGs returned) in
`assets/leagues/royal/sources/` (ignored by Godot, so never in a build), PNG SHA256:
- `ROYAL-NANO-lord_tally.webp` `344efb97fb5a168509113996ae64cde33f590e28d0c22f2717f0dc363e72eed1`
- `ROYAL-NANO-herald.webp` `bb639fbcc5d3aa59f137d38a1051ebfea3cd63fb396026be9699838e067e8743`
- `ROYAL-NANO-duchess.webp` `ada7b75e7c6084cd44c943498dfe9cf1c5428f12fd559b29fdfb9eab410b3eeb`
- `ROYAL-NANO-duchess_champion.webp` `c366f7822c2c9d7fe91a846c0314e6805dbe1916140e7b2cf53c7eaa963183c0` (an edit of the Duchess sheet)
- `ROYAL-NANO-plaques.webp` `4dfef29612a462c87ea32a714b22c59ccb4cc88b03edc2ac11bda2aed5585b23`
- `ROYAL-NANO-trophy.webp` `979410c9c636e871e51f5102ab22ba772369aab5d894c17d5e2b12e98f12c093`
- `ROYAL-NANO-rooms.webp` `1a8060360d3a0f593dfdc4ae43f6b5967e42e58ed9d3b5562b867136f540f8b0`
- `ROYAL-NANO-items_a.webp` `dd6a042258545559f950b93085d1dc221830285f9fedc1fce60e638491e96fdf`
- `ROYAL-NANO-items_b.webp` `6e53447e8a4d8a2980dff6f688db9821e22074d07faf5ae5bc3b9ff19713f84d`

Runtime files, all made by `tools/author_royal_art.py` from those (magenta keyed to alpha,
cut out, scaled; each has a provenance .txt beside it), SHA256:
- `assets/rivals/lord_tally.png` `50f737b9eedc9f096920f522d95484a3340b0b44e794b2983a41cf79c37c9eb3`,
  `herald.png` `c85cec3c45fe168fce11702cd624574801f0a4de310571caa6e000d2d12c0922`,
  `duchess.png` `4665df0193f54369bc331567ed812c6cabeeb3299bf236ea4005df396122077a`,
  `duchess_champion.png` `da9555dd20f6f202e22d3d7b7e770458e12b6a6e74b8275c44f8a41d97671016` (six poses each; assets/rivals/manifest.json).
- `assets/clubhouse/plaque.lord_tally.png` `8af52a1b78b0102e38bb173c4780332e0a2612db3041dce6ed7002cb815b0f92`,
  `plaque.herald.png` `74c70ae8a038107ff18c24b4005885c3584f6b99fcfd80457fc378d8c2ae2e25`,
  `plaque.duchess.png` `82fef311c3460a1d92ef3eb6431dec6c4df66bb64f4a6475973aec5313c571c9`,
  `plaque.duchess_champion.png` `0e6322739840e119462889c21901e97ad65e41725af1d1a60693aa0ebf86df40`.
- `assets/clubhouse/trophy.royal.png` `690b69db9696a22fab15fe04e3edcd25f4f3019cb79127ead76f04032d2507a6`.
- `assets/leagues/royal/source.environment.png` `02760852c0ddbc364616e257428b4682ec5f81a69c073eaa2ef12da64eba51d2`,
  the nine rooms as a 3x3 atlas; `backdrop.*`, `environment.*` and `signage.*` bind each region.
- `assets/items/royal/source.royal_items.png` `2fb687808fafaf2aa814506b18a9762bf817b918204cfa732a0bc4e7af78e5dc`,
  a 4x4 atlas of the thirteen AV-R1 and AV-R2 items; icon, card and reduced_motion
  AtlasTextures; `rarity_treatment` a plum-and-gilt StyleBoxFlat frame.

Drawn in code by Claude (original, no generated pixels): the items' in-play looks
(`assets/items/royal/royal_identity.gdshader`, six static identities), the lane finishes
(House Oil, Brass Inlay, the Crowned Lane), the pin deck, the palace flank backdrop
(`assets/ui/backdrops/royal_palace.gd`), the Division sign style, the eighteen celebrations
(`assets/ui/alley_screen/royal/`), and the three stings (`tools/author_royal_celebration_stings.py`,
synthesised bell, timpani, brass and drum roll). The music is the House track (owner, 2026-12-08).

Art flags on for the thirteen items; effects/audio not yet. Not in this pack: the Royal
and Court Kits' art (the pack's image 10, on hold for KIT-2), the DC-R3 and DC-R4 items and the three mastery ribbons (they show
the "art to come" mark until W18-5, below). WebP 0.9 import (PACK-A rule).

## W18-5 — Royal League Nano art, pack 2: fourteen items and three mastery ribbons (Claude, 2026-12-08)

Generated by the owner in Google AI Studio with Nano Banana Pro (Gemini 3 Pro Image) from Claude's
prompts (docs/art/briefs/ROYAL-NANO-pack2-prompts.md, images 11 to 13). The references were the
game's own art: six Royal pack-1 items, Salvage's three ribbons and the Royal trophy. No external
donor image. Google's terms for generated output apply; no exclusive copyright or independent
legal clearance is claimed. Google marks its output: the visible corner sparkle is cut away here;
the invisible SynthID watermark stays in the pixels.

Raw outputs, kept intact as lossless WebP (pixel-identical to the PNGs returned) in
`assets/leagues/royal/sources/`, PNG SHA256:
- `ROYAL-NANO-items_c.webp` `8324d8184eafb375de7ecd8418866668deb90ae07768b32de65a0f99106633ad` (image 11)
- `ROYAL-NANO-items_d.webp` `2969869450239ee4e3598e22f65e6fc2623f4feb6107eab8f3561655c834a102` (image 12)
- `ROYAL-NANO-ribbons.webp` `be089d54b2befa04204ea5faf367f9c6a6c015e0ede24bf32076b659b36b496c` (image 13)

Runtime files, made by `tools/author_royal_art.py --pack2` from those, SHA256:
- `assets/items/royal/source.royal_items_2.png` `9284f5cb50a15e6d609df1344654d2ca3bcd7d73e7ad95ea22dd0dc36b8d4393`:
  a 4x4 atlas of the 14 DC-R3 and DC-R4 items, with icon, card and reduced_motion
  AtlasTextures and Royal's frame.
- `assets/clubhouse/ribbon.head_of_the_table.png` `cba51454e8ff19e8c82fcc4bb10193718e1cb628dfe66e4532a084c551340129`,
  `ribbon.one_shot.png` `5e0ce90622ca5cb9af3b77313e28ac7c0d11feae65b235761c74ee047b5ef479`,
  `ribbon.crown_jewels.png` `2a5395d7ff7e6b75ebba085fece5bfe0b2c90bafc35c4ce5b759a8e4d936c8d7`.

Drawn in code by Claude: the Orb Ball's and Signet Pin's in-play looks (royal_identity.gdshader
identities 6 and 7). Art flags are on for the 14 items; effects and audio are not (W18-8).
WebP 0.9 import (PACK-A rule).

W18-5a (owner, 2026-12-08): the Signet Pin was redrawn in ivory from "Fix 1" in the same prompts,
with a reference image cut from the game's Page, Throne and Signet Pins.
- Raw output: `ROYAL-NANO-signet.webp` `0c07fb9093a4a63241f91313b1caba50ffe4b77c9d1a244b4097e00f7def4e1b`.
- `tools/author_royal_art.py --signet` replaces cell 1 of `assets/items/royal/source.royal_items_2.png`,
  which is now `fd62325517ca1179e47b91fce90d8c8dbb0c16ff25c45a2ce77e70723914d887`.
- The atlas SHA given above is pack 2's first cut. In-play identity 7 is now ivory.


## W18-6, KIT-2 — art for the Royal, Court, Afterglow, Scrapyard and Salvage Kits (Claude, 2026-12-08)

KIT-2 gave five kits new loadouts, so each needed art that shows its own items. Generated by the owner in
Google AI Studio with Nano Banana Pro (Gemini 3 Pro Image) from Claude's prompts
(docs/art/briefs/KIT-2-NANO-prompts.md, images K1 to K3). The reference images were the game's own art:
the existing kits and the kits' item cards. No external donor image. Google's terms for generated output
apply. No exclusive copyright or independent legal clearance is claimed. Google marks its output: a
visible corner sparkle, cut away here, and an invisible SynthID watermark, which stays in the pixels. This
replaces the Royal League pack's image 10, which was on hold for KIT-2.

Raw outputs, kept intact as lossless WebP (pixel-identical to the PNGs returned) in
`assets/items/kits/sources/` (ignored by Godot, so never in a build):
- `KIT-2-K1.webp`: the Royal Kit (left) and the Court Kit (right). PNG SHA256 `898ef99c55548284a8e4cc69762ebe5b118281c595f8c1e6fce40084ede415e3`.
- `KIT-2-K2.webp`: the Afterglow Kit (left) and the Scrapyard Kit (right). PNG SHA256 `1f058646ddcfb618afc7c2ed82b46b3c46d417101ea15877cb28cbde4e6d4197`.
- `KIT-2-K3.webp`: the Salvage Kit, revised. PNG SHA256 `be61baf349038580018d2fc3c7d2ccfb771d83b6235e99301edd59a257dc54ca`.

Runtime files, made by `tools/author_kit_art.py` from those. Magenta is keyed to alpha, then each kit is
cut out and scaled to 1024 square:
- `assets/items/kits/kit.royal.png` `3ef250af3c5398ac501e62acd195f555b51eff2bba62556a392abcab3d812086`.
- `assets/items/kits/kit.court.png` `225eadd84caa96710fe0d138e0c3531fe45d9c21be2b38edbe92d2279cb4fadc`.
- `assets/items/kits/kit.afterglow.png` `d9a3d78c5f7649c3bbddc45cf3f4e007271a27ae6dc831ab3a99630a3ab80a22`.
- `assets/items/kits/kit.scrapyard.png` `5bebc1064321fb0009969d3dcb2bb710c4d4a48c2d7f72f54a2a4b25b6450957`.
- `assets/items/kits/kit.salvage.png` `ff9e810ec3f86331518d8b2ea438315e4dfb7acd5c7734e7834ab237d387b85f`.
- Each kit has icon, card and reduced_motion AtlasTextures. Royal and Court use Royal's card frame,
  Afterglow uses Neon's, and Scrapyard uses Salvage's. The Salvage Kit's existing slots
  (`assets/items/salvage/*.kit.salvage.tres`) now point at the new image. The old
  `assets/items/salvage/source.AV-S4-kit.png`, which showed Tin and Rubber Pins, stays in the repository
  but is excluded from the Web pack.

Art flags are on for all five; effects and audio are not done yet. WebP 0.9 import (PACK-A rule). J22L04ART
captures the six reworked or new kits at game sizes (`kit2_kits_game_sizes`).

## W18-8 — Royal items' effects and sounds (AV-R4, Claude, 2026-12-09)

The 27 Royal items' Nano identities (AV-R1 to AV-R3) are reused intact: each item's icon
sits in its cue. Original code-drawn cues (`src/presentation/royal_glyph.gd`, gold ink),
each showing the resolver's count or fact, never the animation's: a crown (Throne Pin,
Regent Ball, Coronation; "COURT" for Coronation's One and Done doubling), "1ST" for the
head-pin-first items (Herald's Call, Scepter and Orb Balls, Precedence, Chamberlain),
"FROM n" for the Page Pin's copied spot, "LAST" (Sash), a spear tip (Spearhead), two
brackets with the paying end bright (Bookends), a veined stone (Marble Pin), a coin
per counted step (Coffer Pin's $5s, Royal Mint's materials, Treasury's pins), "−2 MULT"
(Heirloom), a mark per counted thing (Rear Guard, Sentries, Rank and File's rows,
Grace's pins, Regalia's materials), "×2 OF n" or "PIN n" (Royal Decree), crossed blades
(Single Combat), the ring of neighbours (Signet Pin), "2ND ROLL" (Second Audience) and a
warrant (Royal Warrant). Static under reduced motion or flash. Counted spots are ringed
on the score rack. Royal Warrant and Treasury cue in the shop (`royal_shop.gd`); Second
Audience and Royal Decree also when played. The kits have no ability, so no activation
or sound, as for every kit.

Original deterministic foley from `tools/author_foley.py` and `tools/author_royal_audio.py`,
no donor recordings (mono 22050 Hz); manifest `assets/audio/royal_sources.json`:
- pin.page: wood, 520 Hz, 0.30 s, layers at 0/0.07 s, peak -6.745 dBFS, RMS -25.457 dBFS. SHA256 `e369ab9952853a5f9d3eb1f25f7c7fcd30b0857ec553cee76bacbd04231ebcae`.
- pin.throne: metal, 330 Hz, 0.55 s, layers at 0/0.1/0.2 s, peak -6.745 dBFS, RMS -21.708 dBFS. SHA256 `88ee0a4d00a5204d7d471f2ba4ba912d7f049a2e4fef67ce8ae4317ea3312bae`.
- consumable.heralds_call: metal, 660 Hz, 0.50 s, layers at 0/0.08/0.16 s, peak -6.745 dBFS, RMS -22.808 dBFS. SHA256 `0a019372f25c5d25ecce3b69af537757f8a820a8a3f95477aeb76021ca183c18`.
- ball.regent: metal, 392 Hz, 0.55 s, layers at 0/0.06/0.12/0.24 s, peak -6.745 dBFS, RMS -21.359 dBFS. SHA256 `cfbafc087691bc6cea41c8cd2ff94ccaacb08b10b29c7a347aecbc0ec08b21e7`.
- pin_mod.sash: cloth, 900 Hz, 0.35 s, layers at 0/0.05 s, peak -6.745 dBFS, RMS -19.839 dBFS. SHA256 `8f5f90d05dc2dddecec1d72d3906cedd66f0dfefc13b4e1d1918b90acb80bd55`.
- charm.bookends: wood, 410 Hz, 0.40 s, layers at 0/0.2 s, peak -6.745 dBFS, RMS -24.082 dBFS. SHA256 `82cf44c74d4d04c72ffe9af16cdd313decc5fb45cacbda3c135014cbf0c2d581`.
- pin.marble: glass, 700 Hz, 0.40 s, layers at 0/0.04 s, peak -6.745 dBFS, RMS -25.847 dBFS. SHA256 `4bfb31eed226cc0bf4b50f71bc2c0eaeb8f877063f5e2a24a035b2d66fd59ffa`.
- pin.coffer: metal, 1500 Hz, 0.35 s, layers at 0/0.04/0.09 s, peak -6.745 dBFS, RMS -21.851 dBFS. SHA256 `abbb2625ddf8828123526b2fd72499338a16da131da391b5ee0ba935fb945eb4`.
- ball.scepter: metal, 494 Hz, 0.45 s, layers at 0/0.09 s, peak -6.745 dBFS, RMS -22.604 dBFS. SHA256 `9b18cc7557729ca25c8b173b8675505bb2f219bd9d4bc4f0e13e8d0cc1814ac1`.
- charm.precedence: metal, 784 Hz, 0.35 s, layers at 0/0.06 s, peak -6.745 dBFS, RMS -22.224 dBFS. SHA256 `c06fc0c987dc7b781ace4ab516409b2c857fb7b096f3dda5b7049e66b2f30159`.
- charm.heirloom: glass, 980 Hz, 0.55 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -24.400 dBFS. SHA256 `4cefaeb1e372b3dc4df074d8022418cfdd09dc5e46a53eec294ab542a0c19e89`.
- charm.coronation: metal, 523 Hz, 0.65 s, layers at 0/0.1/0.2/0.32 s, peak -6.745 dBFS, RMS -20.392 dBFS. SHA256 `aa99c02f786158f095763cbda0b7aaef2a30ddf6aeeff05a3a5c629f688ee8a2`.
- pin_mod.spearhead: metal, 1250 Hz, 0.30 s, layers at 0/0.03 s, peak -6.745 dBFS, RMS -22.799 dBFS. SHA256 `1e9e1498da74f0dfba628eb8d054793c87e95eeeb70ba27347bd5dab69b092e7`.
- charm.rear_guard: wood, 260 Hz, 0.45 s, layers at 0/0.08/0.16/0.24 s, peak -6.745 dBFS, RMS -21.640 dBFS. SHA256 `60720ba49b2105724e871fdd4313d212f3182e79039862a597d53500462ae300`.
- charm.sentries: wood, 300 Hz, 0.40 s, layers at 0/0.16 s, peak -6.745 dBFS, RMS -24.606 dBFS. SHA256 `55fd17d5f4d490c103befea3b8b22eedf2acc6418f026af00188287bf400563e`.
- charm.rank_and_file: wood, 350 Hz, 0.50 s, layers at 0/0.06/0.12/0.18 s, peak -6.745 dBFS, RMS -23.019 dBFS. SHA256 `63f79c54f53adb12172a7021d75bc46bfbd281ce029fa74ef4c95a3068cc80c4`.
- consumable.second_audience: paper, 700 Hz, 0.45 s, layers at 0/0.18 s, peak -6.745 dBFS, RMS -25.792 dBFS. SHA256 `330adecf798cb0839fb9a0daa5fe46b677c32fa96f720b31044439867f28d7e4`.
- consumable.royal_decree: paper, 600 Hz, 0.50 s, layers at 0/0.2 s, peak -6.745 dBFS, RMS -24.146 dBFS. SHA256 `55294a15a32c4705945a998d17127a487b84b22e3a3b2a70a5d09ff5a2359ffc`.
- shop_upgrade.royal_warrant: paper, 820 Hz, 0.45 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -25.973 dBFS. SHA256 `0039d0147ad5815d6700bef2f9d1b191f2cf27af27a9d0453adb083f8af15386`.
- shop_upgrade.treasury: metal, 1350 Hz, 0.50 s, layers at 0/0.05/0.1/0.15 s, peak -6.745 dBFS, RMS -21.703 dBFS. SHA256 `c9a49640025f4c98e0e5430d89d49215d69fe7b07f11e9104d49fda349292e76`.
- ball.orb: glass, 880 Hz, 0.50 s, layers at 0/0.07 s, peak -6.745 dBFS, RMS -24.096 dBFS. SHA256 `f803fa55cccd30bc391c08cc6bc2a105dbc7e37c33fb5803dd7d30d5de663e6f`.
- charm.chamberlain: metal, 1100 Hz, 0.40 s, layers at 0/0.1 s, peak -6.745 dBFS, RMS -21.735 dBFS. SHA256 `7c805dea2bd04d2e6ea3448669059bcebbb8f5cf2bbbdcb66b858b5ed45cc033`.
- charm.single_combat: metal, 1700 Hz, 0.35 s, layers at 0/0.04 s, peak -6.745 dBFS, RMS -22.313 dBFS. SHA256 `73438d1b4e5b02f9c672aa9b1bc00f44a5b88cf722d3970e3707b04b955620a5`.
- charm.grace: glass, 1320 Hz, 0.55 s, layers at 0/0.1/0.2 s, peak -6.745 dBFS, RMS -23.326 dBFS. SHA256 `4c352bd60989451db36670e1cad1aca6ec4745b89c9d1b60e3e89611a42d3d30`.
- pin.signet: glass, 1047 Hz, 0.45 s, layers at 0/0.06 s, peak -6.745 dBFS, RMS -24.943 dBFS. SHA256 `23e132e8e5e4a3672bcfdd52f38cbebed896ee672488f81678eaa9a8a385a8c2`.
- charm.regalia: glass, 1175 Hz, 0.60 s, layers at 0/0.06/0.12/0.18 s, peak -6.745 dBFS, RMS -22.930 dBFS. SHA256 `988b04154a2d6584c6ea94a5a51174575dc6ca12e50ff09603ce5b430a217f1e`.
- charm.royal_mint: metal, 1600 Hz, 0.45 s, layers at 0/0.07/0.14 s, peak -6.745 dBFS, RMS -21.337 dBFS. SHA256 `5d0245c6ceeb37b6c969575db7fe933c2bf97f985b01d108287245dbe94a8a0b`.

## W19-10 — Spectral items' effects and sounds (AV-SP3, Claude, 2026-12-12)

Spectral's 30 items have no art yet (pack 1 waits for W19-11, pack 2 for W19-13); each
cue draws the item's icon slot once its art lands. Original code-drawn cues
(`src/presentation/spectral_glyph.gd`, pale blue ink), each showing the resolver's count
or fact, never the animation's: "PIN n" with a widening echo ring for a repeat (Revenant,
Spectre and Wraith Balls, Echo Call, Requiem, Bell Pin; captioned "AGAIN"), two rings for
Second Echo ("TWICE"), a frost star (Frost Pin), a dashed outline for a ball that passes
through (Phantom Pin, Ghost Ball, Phase Coat, Ghost Step), "FROM n" (Echo Pin), "COPIES n"
(Reflection), "1 LAST" (Last Rites), a mark per counted thing (Haunting, Choir, Bell
Tower, Second Sight, Ember), a mark per pin standing or "FADING" (Vigil, Wick), "SILENCE"
or "STRIKE" (Vow of Silence), a level line (Stillness), three still lines (Still Air),
"n + m" (Changeling's swapped Charms), a ball lifting off a straight line (Apparition,
"FLOATS"), a curve that bends (Ouija Ball, "HOOKS"), an eye (Clairvoyance) and "½ PRICE"
(Wake the Dead). Static under reduced motion or flash. Counted spots are ringed on the
score rack. The phasing items, Still Air, Apparition and the Ouija Ball cue on the lane
while the ball rolls; Clairvoyance and Wake the Dead in the shop (`spectral_shop.gd`);
Changeling when played. The first attempt's cues and sounds for the Séance Table and the
Echo Stall were not kept (both items were replaced in W19-9a).

Original deterministic foley from `tools/author_foley.py` and `tools/author_spectral_audio.py`,
no donor recordings (mono 22050 Hz); manifest `assets/audio/spectral_sources.json`:
- ball.revenant: glass, 440 Hz, 0.60 s, layers at 0/0.15/0.3 s, peak -6.745 dBFS, RMS -22.900 dBFS. SHA256 `26892298b55040d0a649a9d6d65de0e79243b01a5f0f299cf732c90cb0a954de`.
- pin.frost: glass, 1560 Hz, 0.40 s, layers at 0/0.05 s, peak -6.745 dBFS, RMS -24.940 dBFS. SHA256 `7d46a0a7ccff509a20e60bf573a52277406625f32526852b79547d7e60a49713`.
- pin.phantom: swish, 520 Hz, 0.50 s, layers at 0/0.1 s, peak -6.745 dBFS, RMS -20.234 dBFS. SHA256 `10b16fbb2341e7390f0d12d2cd72f33574f0c965475ecf6217b503017f4a19bd`.
- charm.requiem: glass, 330 Hz, 0.70 s, layers at 0/0.25 s, peak -6.745 dBFS, RMS -23.788 dBFS. SHA256 `d3d16b2ac3b48fa33b33a380c365b3b202dba5fa2db54be3a13f4eca3e83816d`.
- ball.spectre: glass, 620 Hz, 0.55 s, layers at 0/0.08/0.16 s, peak -6.745 dBFS, RMS -23.125 dBFS. SHA256 `6c70f72c37731e4a96345a1dc2c44b391493ea13dc001983ada0878fbc7d5125`.
- pin.bell: metal, 880 Hz, 0.50 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -23.445 dBFS. SHA256 `dcc9a06c44a62734f5934f3f25dc6164f860df96452fe0dad50bc58fda26e947`.
- ball.wraith: glass, 700 Hz, 0.50 s, layers at 0/0.2 s, peak -6.745 dBFS, RMS -24.329 dBFS. SHA256 `38752a7f6739b737adf586421e4bec4621095a589cd2a47822de453e162dbd9d`.
- ball_mod.phase_coat: cloth, 900 Hz, 0.40 s, layers at 0/0.06 s, peak -6.745 dBFS, RMS -19.894 dBFS. SHA256 `14ab31fe0a042111460d97797d92446f6fabeb954388a6f484e8890c893f2ff4`.
- charm.haunting: swish, 400 Hz, 0.55 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -21.541 dBFS. SHA256 `c4e850aeeaa8a26c03ad8fa23feb6c8585d1f103f89225dff2da294eb6ae9cf9`.
- charm.reflection: glass, 1180 Hz, 0.45 s, layers at 0/0.07 s, peak -6.745 dBFS, RMS -23.635 dBFS. SHA256 `b1a528edeb56ffb4a5bfa955b0b358de9d77f6f5c138b5e6d9f93151ef023ec1`.
- charm.last_rites: glass, 262 Hz, 0.70 s, layers at 0/0.18 s, peak -6.745 dBFS, RMS -25.325 dBFS. SHA256 `85fcb336f859b012deb2370f67149ed1e7ee11b35a1dffe8495e8782e868fd70`.
- charm.second_sight: glass, 990 Hz, 0.45 s, layers at 0/0.1 s, peak -6.745 dBFS, RMS -24.567 dBFS. SHA256 `9aa9c2d58ccd10991e19874725e8565e27f5a213303e42e8b65351f2d1684480`.
- charm.vigil: wood, 300 Hz, 0.45 s, layers at 0/0.2 s, peak -6.745 dBFS, RMS -25.736 dBFS. SHA256 `deb5ca96b5d1ddb5d3c7ac16a4561a0cba068d561757b5677a9b1beb6413dde0`.
- consumable.ghost_step: swish, 640 Hz, 0.40 s, layers at 0 s, peak -6.745 dBFS, RMS -20.720 dBFS. SHA256 `09b728b28509bd46ff03856d9ab2e0b9936802ff9a7fda773ce4c5cb6936dfc5`.
- consumable.echo_call: glass, 820 Hz, 0.50 s, layers at 0/0.14/0.28 s, peak -6.745 dBFS, RMS -23.005 dBFS. SHA256 `c257ef7bd5873094932d7e15202e34baca38ddcbc9384e97831e37ae925062d5`.
- consumable.changeling: cloth, 700 Hz, 0.45 s, layers at 0/0.18 s, peak -6.745 dBFS, RMS -18.916 dBFS. SHA256 `17040f2810ef0f1ce07066f709734fc694ef4b4106d3b9eba4cde4e09467671a`.
- consumable.still_air: cloth, 360 Hz, 0.60 s, layers at 0 s, peak -6.745 dBFS, RMS -19.907 dBFS. SHA256 `852b7bc0834cf0ef3dab52f89bd56c24c5a0a503dd64423a225a2bf3f54f6663`.
- pin.echo: glass, 1320 Hz, 0.40 s, layers at 0/0.1 s, peak -6.745 dBFS, RMS -24.449 dBFS. SHA256 `ab67b3f0802a82bf0ca192cb4ad1b270d3284b68f8c1588fe6875a56df9a7aaa`.
- charm.choir: glass, 523 Hz, 0.70 s, layers at 0/0.05/0.1/0.15 s, peak -6.745 dBFS, RMS -25.073 dBFS. SHA256 `b2b70d99ddf1ad6be7e62e842f7af045095de74b8351b7b7604e5ce350440f81`.
- charm.bell_tower: metal, 1250 Hz, 0.50 s, layers at 0/0.12/0.24 s, peak -6.745 dBFS, RMS -21.594 dBFS. SHA256 `93ea9080a22517d1be4a1ca0d65fc7ebf562ec4149f93cecce7b455fc6ccefc3`.
- ball_mod.second_echo: glass, 760 Hz, 0.55 s, layers at 0/0.14/0.28 s, peak -6.745 dBFS, RMS -22.292 dBFS. SHA256 `dcbd93fbc9260dca56a8ef6e93215b31c6f8cd5a358642902d5a1d25b79f2fd2`.
- charm.vow_of_silence: cloth, 300 Hz, 0.55 s, layers at 0/0.2 s, peak -6.745 dBFS, RMS -19.427 dBFS. SHA256 `1f790ee439328459462a7cff977d67a08d1e7563cbc8f00d550863737292d3c6`.
- charm.stillness: glass, 1760 Hz, 0.60 s, layers at 0 s, peak -6.745 dBFS, RMS -25.232 dBFS. SHA256 `4e40fc77771b2a8d1512fd9aca1e360fad6f60bdebc5145cd97c0f22f09e6d7f`.
- ball.ghost: swish, 480 Hz, 0.55 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -21.644 dBFS. SHA256 `cf0535c2fe3a48b1da051c5bf5ac801f9eefeb88ddc93cfeaf6d9b6de836b541`.
- charm.ember: wood, 900 Hz, 0.45 s, layers at 0/0.06/0.12 s, peak -6.745 dBFS, RMS -24.503 dBFS. SHA256 `203509af855b87820f7f2a8253de14be3adf654d006fcc9b54578b542a26dce4`.
- charm.wick: wood, 640 Hz, 0.50 s, layers at 0/0.15 s, peak -6.745 dBFS, RMS -26.103 dBFS. SHA256 `6e55cf8baeaa9212aa5be3ad852d1aa0d34bd9ee7469068a98c522d48846e56c`.
- consumable.apparition: swish, 300 Hz, 0.70 s, layers at 0/0.1/0.2 s, peak -6.745 dBFS, RMS -22.166 dBFS. SHA256 `13e5804ce18da5c6ab67223ab466a58fd3b263a37a168a0ce83903d662653631`.
- charm.ouija_ball: wood, 420 Hz, 0.60 s, layers at 0/0.18/0.36 s, peak -6.745 dBFS, RMS -24.524 dBFS. SHA256 `820bb94864e256c7fbdb162844e8001bdf86481996d931f76df6fd00431063b6`.
- shop_upgrade.clairvoyance: glass, 1400 Hz, 0.60 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -25.248 dBFS. SHA256 `aceca514b42b7b7552b5c84fb5060a0a8519d179f8867dfb497710035d1760ae`.
- shop_upgrade.wake_the_dead: wood, 180 Hz, 0.70 s, layers at 0/0.25/0.5 s, peak -6.745 dBFS, RMS -23.249 dBFS. SHA256 `2f0d79f4cd265271847e932f65462874247daaab8ef644251089545679c903d1`.

## W19-10a — Spectral League celebrations and stings (Claude, 2026-12-12)

Eighteen original code-drawn alley-screen storyboards on the UI-A9-H contract (252 × 90; play, skip, duration, finished; reduced motion holds the final tableau; reduced flash keeps every light steady, with no shake), in a haunted winter manor at midnight: an indigo panelled hall, two arched windows with snow falling past the moon, flagstones under a teal mist, and a silver frame with frost crystals.
- **Strikes:** Poltergeist (the pins rise and hang in the air), Séance (a candle ring turns teal and the pins' spirits rise), Phase (the ball passes through the standing rack before it falls), Blizzard, Midnight (a third of the rack falls on each chime).
- **Spares:** Echo (the pins' echoes fall after them), Lantern, Mirror (the reflection falls the other way), Candles (snuffed out), Footsteps.
- **Rivals,** each turning the rival's rule on them:
  - the Hush: Bell (the felt slips and it rings), Echoes (his silence fills);
  - the Winter Widow: Thaw, Charm (the frozen Charm breaks free);
  - Wisp: Lantern (it goes out), Fade (she fades and the pins shine on);
  - the Winter Widow, Spectral Champion: Crown (it shatters into snow), Dawn, with a frost flourish.

Geometry and motion are authored in `assets/ui/alley_screen/spectral/{spectral_kit,celebration}.gd`; each `.tscn` selects its variant from the script's `VARIANTS`. No external reference image, stock animation, borrowed gag layout or sample. Pixelify Sans and the RivalArt portraits are reused unchanged under their existing entries; Spectral's portraits are cut and wired in W19-11, and until then the frame shows a "?". Names come from context. The scene list (`celebrations.json`) is copied into Spectral's manifest when its theme is bound (W19-11).

Three original deterministic PCM stings from `python3 tools/author_spectral_celebration_stings.py`: 44.1 kHz mono, signed 16-bit, peak at most -6 dBFS.
- **Voices:** a glass harmonica, a small icy celesta, a soft wordless choir, a breath of filtered-noise wind and the manor clock's deep toll.
- **Durations:** strike 0.85 s, spare 0.65 s, boss 1.25 s, the same as the other four sets.
- **Loudness:** each -20.5 dBFS RMS after the Royal set's soft clip (peaks -8.1, -7.0, -7.8 dBFS).
- **Not auditioned** by Claude (no listening); the owner reviews in play.

| Source/output | SHA-256 |
|---|---|
| `assets/ui/alley_screen/spectral/spectral_kit.gd` | `714ce9f93dab95d29243e476911beeea533f3ac8db5597ba84ad63a721c223e0` |
| `assets/ui/alley_screen/spectral/celebration.gd` | `4b68669b4984e7c519f1377f95bd7408084a0f56b9b7a2c45399c520c189f7ad` |
| `assets/ui/alley_screen/spectral/celebrations.json` | `aea44fb6b8bd0d2f7d9e060411479aaa34a808d33b5f0f703d93cf92bbdb81b1` |
| `tools/author_spectral_celebration_stings.py` | `1dacfa3f22d4088a581760116a12cd35245f1f26521152fd530154ae96223b3b` |
| `assets/ui/alley_screen/spectral/strike.wav` | `88e63362fa3d3d4f5cb8611e4ac8b90d05f3fcf7bf2218e79f0c266e4928437c` |
| `assets/ui/alley_screen/spectral/spare.wav` | `2dd8c8384d7a00e30750358845976b6d2d3c9b1ef281aa822b603c22cd092cf6` |
| `assets/ui/alley_screen/spectral/boss_defeated.wav` | `541052c0415344938fe63f854dc98875e5fe8f815d24d4cd7761361e847d8d2c` |

## W19-11 — Spectral League pack-1 art: rivals, plaques, trophy, rooms and six items (Claude, 2026-12-14)

Generated by the owner in Google AI Studio with Nano Banana Pro (Gemini 3 Pro Image) from
Claude's prompts (docs/art/briefs/SPECTRAL-NANO-prompts.md, with the corrective prompts
C1 to C6), 2026-12-11 and 2026-12-12; the reference images were the game's own art. **Wisp's
sheet is the exception:** Nano twice drew her lantern apart from its pole (C1, C6), so the
owner supplied a one-off sheet from Codex (2026-12-14), drawn from the Nano sheet's
character and the C1 and C6 poses. It is 1140 × 760, so its cells are upscaled about 1.35×
and the figure sits smaller in its cell than the other rivals'. No external donor image.
The generators' terms apply; no exclusive copyright or independent legal clearance is
claimed. Google's visible corner sparkle is cut away; the invisible SynthID watermark stays.

Raw outputs, kept intact as lossless WebP in `assets/leagues/spectral/sources/` (ignored by
Godot, so never in a build), file SHA-256:
- `SPECTRAL-NANO-hush.webp` `9b274a83472535667e405b8a2a67e270841528a3c6d80c5c28a538abaae95366`
- `SPECTRAL-NANO-winter_widow.webp` `b74fd807406cf13a9bd53d83dd1ffdab4e5c551aa7d6c4ce170a4cc6a6156347`
- `SPECTRAL-NANO-winter_widow_champion.webp` `d61ebaa71981005007ed232f4aa6cd4d2677b24a6cedd4d1d1d0d8800d7150ef`
- `SPECTRAL-CODEX-wisp.webp` `365ee28a48b37c15f185c42dabd6b88e1c81380295b2af50ce329f00cc17e51d`
- `SPECTRAL-NANO-plaques.webp` `3f847bea0d952a615945a9b234650e4193251f602e3b11424f167121bcf65197`
- `SPECTRAL-NANO-trophy.webp` `9a299592a67cba66d05c15dabcc61e9e386e4c9dadd728e4f252ce7714a7c657`
- `SPECTRAL-NANO-rooms.webp` `4955d50f8eaac2c9da51aa91e2a3ff16d00278a2cf3057542faf8be6f920a21f`
- `SPECTRAL-NANO-items_a.webp` `516efcfbc0beb320d56f73f130a994cb3cde8c7b2b4dfdb060e743c668f3908d`

Runtime files, all made by `tools/author_spectral_art.py` from those (magenta keyed to
alpha, cut out, scaled; each has a provenance .txt beside it), SHA-256:
- `assets/rivals/hush.png` `fabda1595fb0da32211704751012049e50cd4f5f2008cbb1fc8b3153fb7cc59b` (six poses)
- `assets/rivals/winter_widow.png` `5391e3ed5bcd9231a39a6e10f6277fe7758e2fe20f321ea1c8c4d0cf311f0d78` (six poses)
- `assets/rivals/wisp.png` `9067dfb297943afd05a47eeda270402355f91d501b1c5dd61008f0b12eb7b85b` (six poses)
- `assets/rivals/winter_widow_champion.png` `088418c28bcea94339eedbb945e1b71a980db41cbd240b37b968f90305dbb3e8` (six poses)
- `assets/clubhouse/plaque.hush.png` `0155765d0d2c33a185f1409c1430abc671524c0516c07789c133cc8a42f02d65`
- `assets/clubhouse/plaque.winter_widow.png` `9e276a68a410b00f037315e5472bbb935f464125552fad81f13c364c84611b3b`
- `assets/clubhouse/plaque.wisp.png` `921e8174065b5e6143abec58e49e812089d05f441b183e7d6d58fcf2485c7a12`
- `assets/clubhouse/plaque.winter_widow_champion.png` `dc19819f0b4f44bc825388f615b5cb90e454849801cfbc7210db555baeaeaa5e`
- `assets/clubhouse/trophy.spectral.png` `34c760bb945ab4cabd1ac150316d42f246756739297066d2aadc7c777976cfae`
- `assets/leagues/spectral/source.environment.png` `0603f56c00299e4e873879de1845f57de617fc93dca24a2825d6c6c9525276f5`, the nine rooms as an atlas; `backdrop.*`, `environment.*` and `signage.*` bind each region.
- `assets/items/spectral/source.spectral_items.png` `fe0f13b775e8f345bb7d5dacb6db60f866e262ccab2e84a05994bb3edf0356e4`, the six unlock-spine items (Revenant, Spectre, Requiem, Frost, Phantom, Bell); icon, card and reduced_motion AtlasTextures; `rarity_treatment` a teal StyleBoxFlat frame.

Drawn in code by Claude (original, no generated pixels): the five pins' and balls' in-play
looks (`assets/items/spectral/spectral_identity.gdshader`, static), the House Oil finish
on Spectral's boards (the Mirror Line and Ghost Line finishes are W19-3's; W19-13 adds
the Mirror Line's silvered back lane and its crossing flash, `mirror_flash`, G13), the pin deck
(`assets/leagues/spectral/pin_deck.gdshader`), the manor flank backdrop
(`assets/ui/backdrops/spectral_manor.gd`), the Division sign style (4) and the alley's
silver-and-indigo palette. The celebrations and stings are W19-10a's, above; the music is
the owner's track, above.

Art flags on for the six items. Not in this pack: the other 24 items and the three mastery
ribbons (they showed the "art to come" mark until pack 2, W19-13, below), and the kits' art
(moved to pack 2).
The Ghost Ball and the Echo Pin keep E17-D01's art. WebP 0.9 import (PACK-A rule).

## W19-13 — Spectral League Nano art, pack 2: 22 items, three mastery ribbons and two kits (Claude, 2026-12-17)

Original Nano Banana Pro (Gemini 3 Pro Image) art, generated by the owner 2026-12-16 from
docs/art/briefs/SPECTRAL-NANO-pack2-prompts.md (images 9 to 14), with references cut from
the game's own art. One try each, all used. No external donor image. The generators'
terms apply; no exclusive copyright or independent legal clearance is claimed. Google's
visible corner sparkle is cut away; the invisible SynthID watermark stays.

Raw outputs (PNG, 2K), kept intact as lossless WebP (pixel-identical, checked) and ignored
by Godot, so never in a build; file SHA-256:
- `assets/leagues/spectral/sources/SPECTRAL-NANO-items_b.webp` `0dccb9c54ad22e2559e21adc5370721689576b6ab1b4ca4f5329a99465e2d246` (image 9, sheet B, 4 × 2)
- `assets/leagues/spectral/sources/SPECTRAL-NANO-items_c.webp` `f0d53c830db0fc42f1d96332eb1d60c1acfd21e05c5fe7a55cc8cda2b59c48f4` (image 10, sheet C, 4 × 2)
- `assets/leagues/spectral/sources/SPECTRAL-NANO-items_d.webp` `f3331e0ca9a3921426259ccf6e057818a41d1d8543ee37305954209ab46e4f4b` (image 11, sheet D, 3 × 2)
- `assets/leagues/spectral/sources/SPECTRAL-NANO-ribbons.webp` `5a75245b584b91524d45b691950ca5053d5861b3be7c15f0ecd2cfd0747ba887` (image 12)
- `assets/items/kits/sources/SPECTRAL-NANO-kit_spectral.webp` `21bfd0b0386127f218b79d2a6a8d883f3a7f4ca52ecf1d86c1676f3087062a97` (image 13)
- `assets/items/kits/sources/SPECTRAL-NANO-kit_seance.webp` `4f1bb45e28d24b4c8b264cc879538488913a6c5e32bbff79e0f61ce89dce6164` (image 14)

Runtime files, SHA-256:
- `assets/items/spectral/source.spectral_items_2.png` `8e73a23412778cb3c80afd3781cfbab24f95a5ef65639e938ed4e4f695c75ce4`: the 22 items, 4 × 6 cells of 512 (sheets B, C and D in order; `tools/author_spectral_art.py --pack2`, provenance .txt beside it); icon, card and reduced_motion AtlasTextures; `rarity_treatment` pack 1's teal frame.
- `assets/clubhouse/ribbon.echo_chamber.png` `370cb4a69f76c335aae7274bedfe7b2b39cb36bd7cc0080c712f9164413b790b`, `ribbon.unbroken_silence.png` `fb544863f12cb907473b852964240eb32e1c746d6909a896490a206300e22e9e`, `ribbon.last_light.png` `30ae317421e7aa38aee93ed3e2655876c39587e1bf8ade956d2f36ff70665f1f` (768 px, as Royal's; provenance in `assets/clubhouse/sources/`).
- `assets/items/kits/kit.spectral.png` `a0edf4dde733e5d65db659da4b95621ee0323fa98033b174ec1e6c1dcc37ed43` and `kit.seance.png` `91a09116eb6002ff20c6e0782b6392d069a4bb62892cf073318b9fef2b3a0ce5` (1024 px; `tools/author_kit_art.py`), with icon, card and reduced_motion AtlasTextures and Spectral's frame. Nano drew the Séance cabinet on a wooden floor; the tool's `floor_cut` takes the floor and its cast shadows out.

Drawn in code by Claude: the Wraith Ball's in-play look (`spectral_identity.gdshader`,
identity 5: midnight indigo, a faint violet swirl and a frost-white rim, static).

Art flags on for the 22 items and both kits. Every Spectral item now has its art; the
Ghost Ball and the Echo Pin keep E17-D01's art. WebP 0.9 import (PACK-A rule); the Web
pack grows 1.16 MB (index.pck 44.68 MB of the 50 MB soft limit).

## W20-11 — Foundry League celebrations and stings (Claude, 2026-12-21)

Twenty original code-drawn alley-screen storyboards on the UI-A9-H contract (252 × 90; play, skip, duration, finished; reduced motion holds the final tableau; reduced flash keeps every light steady, with no shake or flash), on a foundry floor on the night shift: a soot-dark brick wall warmed from below by the furnaces, a riveted girder with two cage lamps (left out behind a rival's name), riveted steel floor plates, embers drifting up, and a riveted steel frame with a hazard-striped plate at each corner.
- **Strikes:** Drop Forge (the drop hammer's ram slams down on the rack), White Hot (the pins glow, then cool and smoke), Rolling Mill (a mill roller leaves every pin rolled flat), Steam Whistle, Blast (a powder keg blows the rack clear and leaves a scorch).
- **Spares:** Sparks (the ball grinds in throwing sparks), Quench (red-hot pins hiss out in a water trough), Anvil (a sledgehammer rings twice on the anvil), Time Clock (a punch card is stamped, ka-chunk), Fuse.
- **Rivals,** each turning the rival's rule on them:
  - Gauge: Redline (his gauge runs off the dial and its glass cracks), Needle (it never moves at all);
  - Iron Mae: Scale (outweighed by the ball), Drop (her own heavy pin is too heavy to hold);
  - Glassjaw: Shatter, Wood (her glass pin cools into plain Wood);
  - Foreman Kole: Door (his blast door shuts him out), Inspection (he fails his own);
  - Iron Mae, Foundry Champion: Crown (her iron crown melts), Cast (a ladle pours, and the mould opens on a gold trophy), with a molten flourish.

Geometry and motion are authored in `assets/ui/alley_screen/foundry/{foundry_kit,celebration}.gd`; each `.tscn` selects its variant from the script's `VARIANTS`. No external reference image, stock animation, borrowed gag layout or sample. Pixelify Sans and the RivalArt portraits are reused unchanged under their existing entries; Foundry's portraits are cut and wired in W20-12, and until then the frame shows a "?". Names come from context. The scene list (`celebrations.json`) is copied into Foundry's manifest when its theme is bound (W20-12).

Three original deterministic PCM stings from `python3 tools/author_foundry_celebration_stings.py`: 44.1 kHz mono, signed 16-bit, peak at most -6 dBFS.
- **Voices:** a drop hammer's thud, a struck anvil, a jet of steam, the works' steam whistle and the shift bell.
- **Durations:** strike 0.85 s, spare 0.65 s, boss 1.25 s, the same as the other five sets.
- **Loudness:** each -20.5 dBFS RMS after the Royal set's soft clip (peaks -6.1, -6.1, -6.2 dBFS).
- **Not auditioned** by Claude (no listening); the owner reviews in play.

| Source/output | SHA-256 |
|---|---|
| `assets/ui/alley_screen/foundry/foundry_kit.gd` | `cebcbe58a9b65c98a773b49b198dc3960fe88c5b680144f650028e084607e78f` |
| `assets/ui/alley_screen/foundry/celebration.gd` | `f048678bc07779ff9cc800d6667048b5790ebf20acd0a5bff54379528575a9da` |
| `assets/ui/alley_screen/foundry/celebrations.json` | `83d070d35117e50c0392f8a818d2cb572c085cf31173a3f224ffbd155465b813` |
| `tools/author_foundry_celebration_stings.py` | `3be529cbe486f8e993eb135e423e8d50bab1efaeea485a0aa817412ebca50159` |
| `assets/ui/alley_screen/foundry/strike.wav` | `c5aaed63f3a9df6f66d7e18a5e6a575f55d69a6519cfe9d5c95839621981399a` |
| `assets/ui/alley_screen/foundry/spare.wav` | `b03643f795f6211e855e0df851dca157678a1559c23a55b352d5ae99af1323cc` |
| `assets/ui/alley_screen/foundry/boss_defeated.wav` | `514001af2e3bf9cc4f3f7fa5d07410cf56ffb0c12dc84289c0656cb0e444ad97` |

## W20-12 — Foundry League pack-1 art: rivals, plaques, trophy, rooms and six items (Claude, 2026-12-22)

Generated by the owner in Google AI Studio with Nano Banana Pro (Gemini 3 Pro Image) from
Claude's prompts (docs/art/briefs/FOUNDRY-NANO-prompts.md, with its corrective prompts),
2026-12-18; the reference images were the game's own art. No external donor image. The
generators' terms apply; no exclusive copyright or independent legal clearance is claimed.
Google's visible corner mark is cut away; the invisible SynthID watermark stays. What
Claude fixed on the received images in W20-4 (the corner mark on every image; Gauge's
steam, Iron Mae's extra arm, Glassjaw's breath and Kole's cell lines; the Crucible Pin's
stray bar; room 9 (C2) set into the rooms sheet; Gauge's plaque (C3) set on the shared
frame) is recorded in that brief. **Foreman Kole's sheet** is Claude's pixel pass of Nano's
C1 sheet (a quarter-size box downscale, a 128-colour median cut, a nearest-neighbour ×4
upscale on magenta; the owner left the call to Claude, 2026-12-18).

Sources, the cleaned images kept losslessly as WebP in `assets/leagues/foundry/sources/`
(a `.gdignore`'d folder, so never in a build), file SHA-256:
- `FOUNDRY-NANO-gauge.webp` `605161bc716a020832c371c209305daa6f1d074727c0e0c1251cc6787c50185a`
- `FOUNDRY-NANO-iron_mae.webp` `958149ae0e555babda26080dd35f4fd5a69c181d0a3ef8c84a9fd7a686893358`
- `FOUNDRY-NANO-glassjaw.webp` `1eff8b9061d1e7aec9847f5e1e7826dddfe747be5df0f1e5ea206d73819d12b4`
- `FOUNDRY-NANO-foreman_kole.webp` `35e1a998b0932194c3880ea852d694b9ee0f170d1add09cf1ea64a5e11fb44dd` (Claude's pixel pass)
- `FOUNDRY-NANO-iron_mae_champion.webp` `09eb064dbf97e49023cf355c7de049250e4ee13601d8a2bf35fdf94e676daf5e`
- `FOUNDRY-NANO-plaques.webp` `74c74b4fac1dafac632674af7e9309ced6a6441698898076dc5c95ec5c86762d`
- `FOUNDRY-NANO-plaque_champion.webp` `46eb0fcdd9fde3e5410fbc5aef9d5fe5da9960967ca7732d38f4dc2a210170b0`
- `FOUNDRY-NANO-trophy.webp` `c3ebe616d60f02b7652b93e5071ee52a6a029ab0757165fe49904c64d1f993a8`
- `FOUNDRY-NANO-rooms.webp` `4b9fddc671e3fadbb6e6128a0fed3d3d341dcc0bd2f52618b67b3da50ad53807`
- `FOUNDRY-NANO-items_a.webp` `2a6dbf58ad976c1b55bcc7feca79b8e14285a3d1b60f14ddecc30fc1242f7fd0`

Runtime files, all made by `tools/author_foundry_art.py` from those (magenta keyed to
alpha with tools/author_royal_art.py's `key`, cut out, scaled; each has a provenance .txt
beside it), SHA-256:
- `assets/rivals/gauge.png` `00aae7a2f2fca6d60a17e9e8df3910bddde556942bc5ed72b825e1e0cb65272a` (six poses)
- `assets/rivals/iron_mae.png` `a1470de37f7b26a4c50aa81e56d9d479cfda847ed35feca1aa9834d1c5eafd82` (six poses)
- `assets/rivals/glassjaw.png` `2c471f29a96db2e5373de58163457aa72c14677298c9ff1580d5b8d16c17beb5` (six poses)
- `assets/rivals/foreman_kole.png` `ea0f52a17079e1a16dccfed16c469b308fa8b49a062d277ffbaa2b9f636fb680` (six poses)
- `assets/rivals/iron_mae_champion.png` `e19cdd77e72249f174e7e08bc8b8b1ec623fe072327ac7d6a0d50e9d662a3d19` (six poses)
- `assets/clubhouse/plaque.gauge.png` `08a20dffe4d03e31a04ca0985c2a1ab45972df10a29b6db803c88c29e680762e`
- `assets/clubhouse/plaque.iron_mae.png` `d36691dd2fe21665078e9b7eee658afb43dfc9e9e8f08c7395ffe28066d2e2e7`
- `assets/clubhouse/plaque.glassjaw.png` `e3032b468955c4d80bb0fa577df2bed3d1d3561efea1d6cd375c482e0fc2c8ed`
- `assets/clubhouse/plaque.foreman_kole.png` `d2c1c2747868d9e3ec21510b0f47e8db1dc176ec1906f6fd7ef4fabbe77c6ac5`
- `assets/clubhouse/plaque.iron_mae_champion.png` `7feded909f88077ee4083dd2507c9e9584f938ca0090557cf2001a6e57d9846f`
- `assets/clubhouse/trophy.foundry.png` `149c9809d8fc968f463b25d28e7bd948ef816a08e45893823ecab6354094deb4`
- `assets/leagues/foundry/source.environment.png` `ffbb5fec07505a07b656f442c32f7e9d1a8c5b5adf2e2c7e79dda1afcf710b2a`, the nine rooms as an atlas (2016 px; room 9 has no corner mark and is not de-blended); `backdrop.*`, `environment.*` and `signage.*` bind each region.
- `assets/items/foundry/source.foundry_items.png` `297b8a47fe6fa8575ec8848afc2b53bdcaffda45338f7fdd767fa2b9cdcb5f33`, the six unlock-spine items (Counterweight, Tempered, Detonator, Boiler, Molten Core, Crucible), 4 × 2 cells of 512; icon, card and reduced_motion AtlasTextures; `rarity_treatment` an ember StyleBoxFlat frame.

Drawn in code by Claude (original, no generated pixels): the four pins' and the
Counterweight's in-play looks (`assets/items/foundry/foundry_identity.gdshader`, static),
the House Oil finish on Foundry's boards (the Rolling Mill and Slag Heap finishes are
W20-3's), the pin deck (`assets/leagues/foundry/pin_deck.gdshader`), the iron-works flank
backdrop (`assets/ui/backdrops/foundry_works.gd`), the Division sign style (5) and the
alley's soot-and-ember palette. The celebrations and stings are W20-11's, above; the music
is the owner's track, above.

Art flags on for the six items. Not in this pack: the other 27 items without art, the
three mastery ribbons and the two kits (W20-14 and W20-15). The Spark Ball, the Splitter
and the Fuse Pin keep E17-D01's art. WebP 0.9 import (PACK-A rule, `tools/web_textures.py`);
the Web pack grows 2.35 MB (index.pck 44.13 MB of the 50 MB soft limit, from 41.78 MB at
CI #990).

## W20-15 — Foundry League Nano art, pack 2: 27 items, three mastery ribbons and two kits (Claude, 2026-12-23)

Original Nano Banana Pro (Gemini 3 Pro Image) art, generated by the owner 2026-12-22 (ET) from
docs/art/briefs/FOUNDRY-NANO-pack2-prompts.md (images 11 to 15), with references cut from
the game's own art. One try each, all used. No external donor image. The generators'
terms apply; no exclusive copyright or independent legal clearance is claimed. The
invisible SynthID watermark stays.

Claude fixed small faults on the received images before cutting (the brief, "Received and
reviewed", lists each one); the owner saw every piece before and after, then in the real
game ("Yes, use it", 2026-12-22 ET). The corrected images, as lossless WebP ignored by Godot, so
never in a build; file SHA-256:
- `assets/leagues/foundry/sources/FOUNDRY-NANO-items_b.webp` `28f6a82092fad0c74df20d74a75c205ef6142f6021550da0ae30251799b8f333` (image 11, sheet B, 3 × 3)
- `assets/leagues/foundry/sources/FOUNDRY-NANO-items_c.webp` `4272d899d56aab2c8a9c03b9fd8c7fba453086a4d8b56345aac3300ea3f49aa0` (image 12, sheet C, 3 × 3)
- `assets/leagues/foundry/sources/FOUNDRY-NANO-items_d.webp` `1782c344599aca16cb1ffbc766899255bc435c1145bac63dbabb7cddc1ac7d56` (image 13, sheet D, 3 × 3)
- `assets/leagues/foundry/sources/FOUNDRY-NANO-ribbons.webp` `5e352962fc508c8d5ef77abaa6d41ef71fd8adc3aa282e00be3f068134fd047b` (image 14)
- `assets/items/kits/sources/FOUNDRY-NANO-kits.webp` `994b9eae7eb0f47669e9df5b1455a2c6f19f91df6d75ceddf2e2cf30e95d65a0` (image 15, both kits)

Runtime files, SHA-256:
- `assets/items/foundry/source.foundry_items_2.png` `5d85bbdc2ff026bf0a5a3a03ae78b5e299b641294eaeb4cfdc87e7fc8ab63aa0`: the 27 items, 4 × 7 cells of 512 (sheets B, C and D in order; `tools/author_foundry_art.py --pack2`, provenance .txt beside it); icon, card and reduced_motion AtlasTextures; `rarity_treatment` pack 1's frame.
- `assets/clubhouse/ribbon.heavy_hitter.png` `cf21767095669eae06ce464e7150e67c793d8b7d92d24badb165a6be941bf3f6`, `ribbon.demolition.png` `74665351256c1b74e539934c48be2c6c1f097cc3d5c1a88ac345e21a0d9cab17`, `ribbon.under_pressure.png` `ee0e3fb20247e05105290445076a8a12d48473cf1f8a33eeae31b99992f70042` (768 px, as Spectral's; provenance in `assets/clubhouse/sources/`).
- `assets/items/kits/kit.foundry.png` `7500b2a84c8fb8b0454e546e32c37417c91611de63151cde612f34f15fd187d1` and `kit.forge.png` `c34eac1bf644f14d0a3e2b06d5089dde28e300944ba8beb34153303712e95a40` (1024 px; `tools/author_kit_art.py`, its "edges" key), with icon, card and reduced_motion AtlasTextures and Foundry's frame. The Iron and Tempered Pins, the Counterweight and the Forge Kit's Wrecking Balls are the game's own art, set into Nano's kits.

Drawn in code by Claude, all still (no reduced-motion change):
- the Wrecking Ball's and the Cannonball's in-play looks (`foundry_identity.gdshader`, identities 5 and 6);
- Hot Iron's glowing brand on the ball (`hot_iron_brand.gd`), once above the grip and once behind;
- the shader's painted finger holes are gone, also from the live Counterweight: the lane's ball has its own, so they showed twice.
- BALL-LOOKS (2026-12-24): the Spark Ball's and the Splitter Ball's in-play looks (`foundry_identity.gdshader`, identities 7 and 8) and the Ghost Ball's (`assets/items/spectral/spectral_identity.gdshader`, identity 6), after their E17-D01 card art; E17-D01's in-play scenes for them are no longer used.

Art flags on for the 27 items and both kits. Every Foundry item now has its art; the
Splitter keeps E17-D01's. WebP 0.9 import (PACK-A rule); the Web pack grows 1.26 MB
(index.pck 45.76 MB of the 50 MB soft limit).

## W20-16 — Foundry items' effects and sounds (AV-FO3, Claude, 2026-12-23)

Foundry's 36 items cue where they act: 22 on the score, 10 on the lane, 4 when played or
in the shop. Nine have their art (six from pack 1); the other 27 leave the icon slot empty
until pack 2 (W20-15). Original code-drawn cues (`src/presentation/foundry_glyph.gd`, warm forge
ink; a cost or an overheat in cold steel and without a sound), each showing the resolver's or
the lane's count or fact, never the animation's: a weight that settles (Counterweight, Lead
Core, Cannonball, Lead Weight; "MASS ×n" on the lane), a tipped beam (Dead Weight), a mark
per counted thing (Wrecking Ball, Heavy Duty, Hot Iron, Pressure Cooker, Powder Room), a ring
of scorch marks (Blast Radius, Crucible Pin), a burst ("BLAST": Spark Ball, Shrapnel Coat,
Fuse Pin, Powder Keg; two for "CHAIN"), two lines parting ("SPLITS"), a skid over a bump
("HOLDS", Flux Coat), sparks to the pins ("DIRECT", Detonator Pin), a dial (Boiler Pin, Redline,
Safety Valve, Blowdown), steam (Quench), struck steel (Tempered Pin), "n PULLS m" (Rivet), a
crack that widens ("CRACKED", Hairline Crack), fins (Heat Sink), a glowing core (Molten Core),
a tick (Clean Hit), a flywheel (Momentum), "BOSS" or "NO BOSS" (Overtime Shift), a hat's brim
(Hard Hat), a ladle ("POURED", Smelter) and a mould and its copy ("CAST", Pattern Shop).
Counted spots are ringed on the score rack. On the lane itself (`foundry_lane.gd`): a blast's
ring at its real radius, the Detonator's sparks, the split ball's trails, the Flux Coat's skid,
a hard hat on each braced pin, the Powder Keg's lit fuse and the Rivet's strap. Static under
reduced motion or flash.

Original deterministic foley from `tools/author_foley.py` and `tools/author_foundry_audio.py`,
no donor recordings (mono 22050 Hz); manifest `assets/audio/foundry_sources.json`:
- ball.counterweight: metal, 130 Hz, 0.60 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -22.915 dBFS. SHA256 `5025b28da91b144ce570a583c81d814a81e3a5c8b8b2f96300bc4667ea347636`.
- pin.tempered: metal, 1040 Hz, 0.45 s, layers at 0/0.04 s, peak -6.745 dBFS, RMS -23.687 dBFS. SHA256 `dd74c25d48adb21357729827c0c269b6905f056213818147508ebdd698bd5cf8`.
- pin.detonator: crack, 900 Hz, 0.35 s, layers at 0/0.08 s, peak -6.745 dBFS, RMS -25.154 dBFS. SHA256 `7d6eae544def1f57aa9598ce18b2d243b6f0822b87c4ab5e332d12d12aa9e809`.
- pin.boiler: swish, 220 Hz, 0.60 s, layers at 0/0.08 s, peak -6.745 dBFS, RMS -21.851 dBFS. SHA256 `72552d894b8cfb5410fb47148cfb2142f1b50a9e41196647a1800963fef0feea`.
- charm.molten_core: metal, 98 Hz, 0.75 s, layers at 0/0.1/0.2 s, peak -6.745 dBFS, RMS -23.165 dBFS. SHA256 `11b54b298d29f4d6799dd1e3f398a4718a7ebdf3a130333e2666e8510b30be55`.
- ball.splitter: crack, 420 Hz, 0.45 s, layers at 0/0.07 s, peak -6.745 dBFS, RMS -25.968 dBFS. SHA256 `7216cb32500be31d8a2e4c78eb83eaf9528bd8b13e7013a92763346f43968f52`.
- pin.crucible: glass, 300 Hz, 0.60 s, layers at 0/0.12/0.24 s, peak -6.745 dBFS, RMS -24.946 dBFS. SHA256 `407f4ce38bfb20c27588c65c8cfc4d360c53fe76d48184bce1a724fd71d85d76`.
- ball.spark: crack, 1500 Hz, 0.40 s, layers at 0/0.05/0.1 s, peak -6.745 dBFS, RMS -27.507 dBFS. SHA256 `24cdf5932d71735041d2bed8b8b023cf28f0e56e2fc905414023360a60ab39a7`.
- ball.wrecking: metal, 170 Hz, 0.60 s, layers at 0/0.03 s, peak -6.745 dBFS, RMS -21.758 dBFS. SHA256 `9e0a55d4352a6ba9e0be8c05a085351f7da39ac7e6f04662d6451f3dd3b4ae9b`.
- ball_mod.lead_core: rubber, 95 Hz, 0.45 s, layers at 0/0.05 s, peak -6.745 dBFS, RMS -18.871 dBFS. SHA256 `ac7850a9e9b2d7fe5ae478a60021e99d366a89c8238c6ef194e196d189092099`.
- ball_mod.hot_iron: swish, 760 Hz, 0.45 s, layers at 0/0.05 s, peak -6.745 dBFS, RMS -22.905 dBFS. SHA256 `1ce98d208fec926ed05fe278e54871a8f1b3e9a9f028261355dfeeb9b2a8a133`.
- ball_mod.flux_coat: cloth, 520 Hz, 0.45 s, layers at 0/0.1 s, peak -6.745 dBFS, RMS -19.632 dBFS. SHA256 `efd3b7c57d2d5bed37c6d270a2954f9e9b0a57a7d6ba80a2b85fff6bf6945e2b`.
- ball_mod.shrapnel_coat: crack, 680 Hz, 0.50 s, layers at 0/0.06/0.13 s, peak -6.745 dBFS, RMS -26.594 dBFS. SHA256 `1175710928211aa1a6c312030b7262cb6d064ba62da40882f272ab9478063ed6`.
- pin_mod.lead_weight: metal, 210 Hz, 0.40 s, layers at 0 s, peak -6.745 dBFS, RMS -24.415 dBFS. SHA256 `31e3ff44d13ddd2da0b339dd2af8c3341693f38918942db8cdb50d0a6a1c6232`.
- pin_mod.rivet: metal, 640 Hz, 0.45 s, layers at 0/0.11 s, peak -6.745 dBFS, RMS -21.999 dBFS. SHA256 `bcf53bf3f7524a5b85e9318830148a75bca8f3da4cd6f2ff4e598369625d4b67`.
- pin_mod.hairline_crack: crack, 2100 Hz, 0.35 s, layers at 0 s, peak -6.745 dBFS, RMS -28.355 dBFS. SHA256 `9c3f9395f6a8ba5ac76b9e8676dd73608506bcef04c4f307a7b877ad930551d3`.
- pin_mod.heat_sink: metal, 1480 Hz, 0.40 s, layers at 0/0.05/0.1 s, peak -6.745 dBFS, RMS -21.593 dBFS. SHA256 `a8a339e3142982a6385c9c1a1c69bcd7383e77e8af7bab32ccbb59580171f8e6`.
- charm.blast_radius: wood, 90 Hz, 0.60 s, layers at 0/0.09 s, peak -6.745 dBFS, RMS -24.716 dBFS. SHA256 `f4180832df8c27af7da70e42323cb22f00e46c0bc1acf67251bd48e93a783048`.
- charm.dead_weight: wood, 125 Hz, 0.50 s, layers at 0/0.16 s, peak -6.745 dBFS, RMS -25.239 dBFS. SHA256 `1667d01329585e2a438f07a5b8707e91e0f47b4bc0e1250270a2218d05346b5e`.
- charm.clean_hit: wood, 780 Hz, 0.40 s, layers at 0 s, peak -6.745 dBFS, RMS -26.510 dBFS. SHA256 `f2d3d6eee62928d9b429aee475b2ac66489b7389deef85189a578a0a319e8aaf`.
- charm.safety_valve: swish, 540 Hz, 0.65 s, layers at 0/0.05 s, peak -6.745 dBFS, RMS -21.594 dBFS. SHA256 `f36e61271b1195986d1d05ba72b1dfb3d54c172144552ca8952c10a6a1b02c10`.
- consumable.powder_keg: wood, 72 Hz, 0.70 s, layers at 0/0.05/0.14 s, peak -6.745 dBFS, RMS -22.761 dBFS. SHA256 `0b8b15e01b41b4fa8256b8be8c8555b4e7af05173e888e10c9784ea8b3bb13b7`.
- consumable.quench: swish, 960 Hz, 0.70 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -21.529 dBFS. SHA256 `d9f2ddee0e8437b42cf3f2cf9f28db7184e7cefd9562ad7b2ce677c0c2106e2f`.
- consumable.hard_hat: rubber, 260 Hz, 0.40 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -19.216 dBFS. SHA256 `776f5ee06c31e7b5a3e5d064586aeba0b8a2d5e251de74a16b45f0f64236d8aa`.
- consumable.blowdown: swish, 330 Hz, 0.75 s, layers at 0/0.03/0.25 s, peak -6.745 dBFS, RMS -20.685 dBFS. SHA256 `3dea2bd031fe97a91e8455ba9a74652493ca1dc1c553d389b994668bb2a8b08a`.
- shop_upgrade.smelter: glass, 175 Hz, 0.75 s, layers at 0/0.2/0.4 s, peak -6.745 dBFS, RMS -22.886 dBFS. SHA256 `1678bc3baeddd7623c9dd967aaaa87a3b913dc90478f3dc68f0a9a646e0f2dea`.
- shop_upgrade.pattern_shop: wood, 340 Hz, 0.55 s, layers at 0/0.2 s, peak -6.745 dBFS, RMS -24.840 dBFS. SHA256 `114d1f4e5f8e319d9244a09a609df16052ce47356362800b990763e232b75bc1`.
- ball.cannonball: metal, 82 Hz, 0.70 s, layers at 0/0.02 s, peak -6.745 dBFS, RMS -22.089 dBFS. SHA256 `a0f81bbd886a7d215d7f6ca43383350b9c3d1e565e1b33ba12a66de9f5801784`.
- pin.fuse: crack, 1150 Hz, 0.40 s, layers at 0/0.04/0.12 s, peak -6.745 dBFS, RMS -23.798 dBFS. SHA256 `b9a1bd2c5a40c5ae70fbc401a5ac0d24172a20186dc146fc1cc1b7abeba40184`.
- charm.momentum: metal, 260 Hz, 0.60 s, layers at 0/0.1/0.2 s, peak -6.745 dBFS, RMS -23.789 dBFS. SHA256 `313528deb6e3ce0c1cb5f8f313c75b32926d0e02f62391142c3b8bc86af60934`.
- charm.heavy_duty: metal, 150 Hz, 0.50 s, layers at 0/0.13 s, peak -6.745 dBFS, RMS -22.645 dBFS. SHA256 `58d8743259f301b8f5effd57f793ae3c04d9e197098de9cffc258a501ed13c56`.
- charm.chain_reaction: crack, 520 Hz, 0.60 s, layers at 0/0.1/0.2 s, peak -6.745 dBFS, RMS -27.388 dBFS. SHA256 `5c6f66c3d4a29d662afa15529348dbc0cbc06471d7a128e93b9e274ea776974e`.
- charm.powder_room: wood, 110 Hz, 0.55 s, layers at 0/0.12/0.24 s, peak -6.745 dBFS, RMS -23.537 dBFS. SHA256 `ba68be101f477c7fe67c5de93bc6a2f3e8506aa27347067a28ecb42bdf312c37`.
- charm.redline: metal, 1320 Hz, 0.55 s, layers at 0/0.08/0.16 s, peak -6.745 dBFS, RMS -22.494 dBFS. SHA256 `30b2c5cf154c7c254de9aca086c8d244704ed34ad02cd6a11571100158e40420`.
- charm.pressure_cooker: metal, 900 Hz, 0.50 s, layers at 0/0.06/0.12/0.18 s, peak -6.745 dBFS, RMS -19.602 dBFS. SHA256 `e4c6a372bf4c7e0c28f13c211fb95a00248217e41cef285658c829398ebc0b88`.
- charm.overtime_shift: metal, 520 Hz, 0.55 s, layers at 0/0.18 s, peak -6.745 dBFS, RMS -21.808 dBFS. SHA256 `182c517ad044580b40a1c4789e0c7f3f85a302447458eaf5629657065e647ae6`.

## CHA-CHING, the Pro Shop's cash register (Claude, 2026-12-24)

Original and procedural (`tools/author_shop_sounds.py`; mono 22.05 kHz 16-bit), no
recordings or samples: a key's clack, ratchet and drawer, then the drawer's thump and
a deep brass bell struck twice with a few coins. Peak -6.5 dBFS, RMS -24.7 dBFS. The
owner approved it by ear (2026-12-24), after a first version judged too long and bright.

| Output | Length | SHA-256 |
|---|---|---|
| `tools/author_shop_sounds.py` | | `68a7164901a5780db73b03cf8e3fa6fbb3d4e320ef381c1a2f311aa73467c272` |
| `assets/audio/shop_purchase.wav` | 750 ms | `3aa7f271e0854b4395f0ae13ef1564dcdd4bd167f6b9be56accdb3d8546319bb` |

## GOALS-CARDS, the Goals page's small pictures (Claude, 2026-12-24)

69 files (Nature's added in W21-15 and W21-17) in `assets/clubhouse/goals/`: `ribbon.<goal>.png` (within 220 x 300) and
`card.<item>.png` (within 176 x 176), each the shipped ribbon or item card listed above,
trimmed and scaled down by `tools/author_goal_art.py`. No new artwork; the sources'
provenance applies. `--check` names any that is missing or left over.

| Output | SHA-256 |
|---|---|
| `tools/author_goal_art.py` | `00bfa161dbc4e6a87a044857599a5038a2fdda8782673f7cfe45d4b23221ec9d` |
| `assets/clubhouse/goals/*.png`, joined in name order | `f23a3efab7c9ea115b9b13291a1ad1f29f11820be475277684426594095a0b5a` |

## TEXT-2, the Larger Text setting's letters (Claude, 2026-12-25)

`assets/ui/fonts/PixelifySansClear.ttf` is `PixelifySans.ttf` with a redrawn B and 7
(`docs/art/ui/patch_letters.py`), used only while Larger Text is on. The two outlines are
original for Roguewood, on the font's own pixel grid with the same widths, under the
font's own licence (OFL 1.1).

| Output | SHA-256 |
|---|---|
| `docs/art/ui/patch_letters.py` | `1912becfb85e2d3ee34132fbdb1bfb9cccd6b3ce9d401a071a33e6515c9b8078` |
| `assets/ui/fonts/PixelifySansClear.ttf` | `c79b0a03cc222003d1f46321dc06fe83a21a092715a9c935124ff8c780c7198b` |

## W21-14 — Nature League celebrations and stings (Claude, 2026-12-25)

Twenty original code-drawn alley-screen storyboards on the UI-A9-H contract (252 × 90; play, skip, duration, finished; reduced motion holds the final tableau; reduced flash keeps every light steady, with no shake or flash), in a clearing of the wood that has grown through the old alley: trunks and slanting light, a ragged canopy, a mossy floor and a bark frame with a sprig at each corner, in four seasons with petals, fireflies, falling leaves or snow adrift.
- **Strikes:** In Full Bloom, High Summer, Swept Away, Snowed Under, Timber!
- **Spares:** Squirreled Away, Sprung Up, Knock on Wood, Made a Splash, Tied Together.
- **Rivals,** each turning the rival's rule on them: Wren (Flown South, Moved Along), Briar (Overgrown, Cut Back), Queenie (Stuck Fast, The Bees Moved Out), Burl (Out Until Spring, Rude Awakening), and Briar, Nature Champion (The Crown Comes Down, The Wood Is Yours).

Geometry and motion are authored in `assets/ui/alley_screen/nature/{nature_kit,celebration}.gd`; each `.tscn` selects its variant from the script's `VARIANTS`. No external reference image, stock animation, borrowed gag layout or sample. Pixelify Sans and the RivalArt portraits are reused unchanged under their own entries; Nature's portraits are cut and wired in W21-15, and until then the frame shows a "?". Names come from context. The scene list (`celebrations.json`) is copied into Nature's manifest when its theme is bound (W21-15).

Three original deterministic PCM stings from `python3 tools/author_nature_celebration_stings.py`: 44.1 kHz mono, signed 16-bit, peak at most -6 dBFS.
- **Voices:** a hollow log, wooden bars, small birds, dry leaves and a woodland horn, all synthesised.
- **Durations:** strike 0.85 s, spare 0.65 s, boss 1.25 s, the same as the other sets.
- **Loudness:** each -20.5 dBFS RMS after the Royal set's soft clip (peaks -6.8, -8.7, -6.5 dBFS).
- **Not auditioned** by Claude (no listening); the owner's preview clip carries them.

| Source/output | SHA-256 |
|---|---|
| `assets/ui/alley_screen/nature/nature_kit.gd` | `05c29011eefec804f232b1a6bc305205ffb65ba1f0a3244db2dc248856f845d6` |
| `assets/ui/alley_screen/nature/celebration.gd` | `c0a7bcab6e8b771a804ef34072733580b2fdb97204d0c17b35a945c2cf2d3caa` |
| `assets/ui/alley_screen/nature/celebrations.json` | `4e9b650e7afe595832a3f7e09c38d269fe1bb69da9caeaf2076e3ec283c028eb` |
| `tools/author_nature_celebration_stings.py` | `84231c1bf0bc1fecdaf4f2eca5fec2a1fbd05b899dcf5b0be3743803e37febae` |
| `assets/ui/alley_screen/nature/strike.wav` | `05903bcea21c465d1a8da3009e52e37aec925f17d708fc61ec3e79772e77fbc4` |
| `assets/ui/alley_screen/nature/spare.wav` | `159698022d717989b0d35991ef4d07ec360ae66fafc8522b667f045237bc752c` |
| `assets/ui/alley_screen/nature/boss_defeated.wav` | `eea27f37e8c3a58cd98dbd835883325066342f448227eda3948f622bb869d7ff` |

## W21-15 — Nature League pack-1 art: rivals, plaques, trophy, rooms and six items (Claude, 2026-12-25)

Generated by the owner in Google AI Studio with Nano Banana Pro (Gemini 3 Pro Image) from
Claude's prompts (docs/art/briefs/NATURE-NANO-prompts.md), received 2026-12-23; the
reference images were the game's own art. No external donor image. The generators' terms
apply; no exclusive copyright or independent legal clearance is claimed. What Claude
cleaned on the received images (Wren's sheet had pieces of the sample image, among others)
is recorded in that brief; the invisible SynthID watermark stays.

Sources, the cleaned images kept losslessly as WebP in `assets/leagues/nature/sources/`
(a `.gdignore`'d folder, so never in a build), file SHA-256:
- `NATURE-NANO-briar.webp` `8c9350f2000c159b02e254113b96d105b93b1521adeb1370365875261dca2038`
- `NATURE-NANO-briar_champion.webp` `f55123e56923d8e23c5c03ff966dab8c15b99e2bc7056d801dd4531c22fff420`
- `NATURE-NANO-burl.webp` `b71eb67a38f576cb37910629bc24f2d9fcd619374b6c1d11cd6c8fd62bfb4cb2`
- `NATURE-NANO-items_a.webp` `d4f62b64f33bcce5033897d56de00038ca450ef468ec8a7cedb910b2faa66e54`
- `NATURE-NANO-plaque_champion.webp` `ec8c0554b5362f0d02f1c528f70557cd5f210b1d808b147fa6c6ab7ed04a7c02`
- `NATURE-NANO-plaques.webp` `8abd81a8ad06541b989ab7b9827ca6d0ad10ee38cf6b986a0840fa12276a168c`
- `NATURE-NANO-queenie.webp` `b50430fa897ffb2e774e9019380fb0e43c1902d315ed9e70b85c64e7889210b3`
- `NATURE-NANO-rooms.webp` `adec720e01c944a2c0fecb4dcec6666405533a8c10290408773364d6bf497a9c`
- `NATURE-NANO-trophy.webp` `875d99d04aec0b083887a8060e8bc99fd29c844b760415c291a8171c40401d1c`
- `NATURE-NANO-wren.webp` `ef96f5e5160da6c90ec7761f0ad4327411880594d0fd8bf04b666fe71bfcae7e`

Runtime files, all made by `tools/author_nature_art.py` from those (magenta keyed to alpha
with tools/author_royal_art.py's `key`, cut out, scaled; each has a provenance .txt), SHA-256:
- `assets/rivals/wren.png` `f2d142293120cc770af6485e95b46538388df357966b8b77c29385db3498bf5f` (six poses)
- `assets/rivals/briar.png` `71caef6486a0d49646bc71659b7e8f485304f4cf6e54f4d2520c41c51b54312f` (six poses)
- `assets/rivals/queenie.png` `7bc65c291d33ba9920549844acdddf760a4cea2687a369f4469023bfd98b1b56` (six poses)
- `assets/rivals/burl.png` `702e3fe1e3afd56be7c84df4c3517d02b1990bed89dc67c495c8f2dcb75f91a4` (six poses)
- `assets/rivals/briar_champion.png` `df9671899a0692674f3e4c0d4d2ab2ac4138257e6b0ff83b9d27202659017cc8` (six poses)
- `assets/clubhouse/plaque.wren.png` `dce06cb9bd9dbea74baf4d981682a7e8b0287177336cfb3c519652bf7f1e14d9`
- `assets/clubhouse/plaque.briar.png` `6f4710eb6aec8cc363ba3e05cebf7ca3d392a760b72adae0a50d3b1b99fd2e38`
- `assets/clubhouse/plaque.queenie.png` `c5f9d4dbcee84f3e74783933479fe7299cd20e5ce1dda863c644ca509233b856`
- `assets/clubhouse/plaque.burl.png` `a32235a56f5a8e453bb2c49df079af4fb7b3d388ffd9814f10f673865f855326`
- `assets/clubhouse/plaque.briar_champion.png` `09fd925c9fbfe2d8354e60f5e73815a9ed035f13fdb139beec672d9be1238b05`
- `assets/clubhouse/trophy.nature.png` `afa5b6d22d97726821b84c26dc31432cd8e64ca022d103686a9df5e0db240d33`
- `assets/leagues/nature/source.environment.png` `4ab68bcde5a1396e2429d4bfaaf024eece148083d9ee653bdb0c527b34d02f80`, the nine rooms as an atlas; `backdrop.*`, `environment.*` and `signage.*` bind each region.
- `assets/items/nature/source.nature_items.png` `f90c76e541a8f45326222c0a7b6eea6e41402e5d80d238e18883e45fdc88f4c3`, the six unlock-spine items (Goose Pin, Mushroom Pin, Hive Ball, Winter Store, Wildwood, Heartwood Ball); icon, card and reduced_motion AtlasTextures.

The three goal ribbons were stand-ins until art pack 2 (W21-17, below) replaced them.

Drawn in code by Claude (original, no generated pixels): the in-play looks of the Goose and
Mushroom Pins and the Hive, Heartwood, Acorn and Homing Balls
(`assets/items/nature/nature_identity.gdshader`, static); honey, vines and new growth on the
pins (`src/presentation/nature_growth.gd`); House Oil on Nature's boards (the Thorns, Wind
and Moss finishes are W21-8's); the pin deck (`assets/leagues/nature/pin_deck.gdshader`); the
wood behind the match (`assets/ui/backdrops/nature_wood.gd`); the Division sign style (6) and
the alley's palette. The celebrations and stings are W21-14's, above; the music is the
owner's track.

Art flags on for the six items. Not in this pack: the other 25 items and the two kits, which
say "Art to come", and the painted ribbons (W21-17). WebP 0.9 import (PACK-A rule,
`tools/web_textures.py`); the Web pack is 50.86 MB, from 47.31 MB, of a soft limit now 55 MB.

## W21-17 — Nature League Nano art, pack 2: 25 items and three goal ribbons (Claude, 2026-12-26)

Original Nano Banana Pro (Gemini 3 Pro Image) art, generated by the owner 2026-12-25 (ET) from
docs/art/briefs/NATURE-NANO-pack2-prompts.md (images 11 to 14), with references cut from the
game's own art. One try each, all used. No external donor image. The generators' terms
apply; no exclusive copyright or independent legal clearance is claimed. The invisible
SynthID watermark stays.

Claude took the generator's corner mark off all four and one loose puff of smoke off the
Smoker (the brief, "Received and reviewed"). The cleaned images, as lossless WebP ignored by
Godot, so never in a build; file SHA-256:
- `assets/leagues/nature/sources/NATURE-NANO-items_b.webp` `c2795cbb8ef8346cabd5f2b6632795df77155fdaa842d72f7de2404d1f8a231e` (image 11, sheet B, 3 × 3)
- `assets/leagues/nature/sources/NATURE-NANO-items_c.webp` `722b6f252ff92931f0948373ff6a67c459eb4ce4e4df751d08727fbc830bdd16` (image 12, sheet C, 4 × 2)
- `assets/leagues/nature/sources/NATURE-NANO-items_d.webp` `cafbb8d5e3ef8882e927e41e5ae1d0634dc03a89ebc2780ec864f150a3c8618e` (image 13, sheet D, 4 × 2)
- `assets/leagues/nature/sources/NATURE-NANO-ribbons.webp` `effb25b69d15cbab368d1a818e1eaa45479c389fd46cf131937792b4e1e441c3` (image 14)

Runtime files, SHA-256:
- `assets/items/nature/source.nature_items_2.png` `119c5608ec2ed87ee37093c2de268f69a5e68ae33e125066904926c7004203d7`: the 25 items, 4 × 7 cells of 512 (sheets B, C and D in order; `tools/author_nature_art.py --pack2`, provenance .txt beside it); icon, card and reduced_motion AtlasTextures; `rarity_treatment` pack 1's frame.
- `assets/clubhouse/ribbon.beekeeper.png` `6c44923b6d62812b1ca0dab16efff70c15d43903cdbceb04a8eee2a8b1c371f7`, `ribbon.second_growth.png` `571bf8c3b1e279ea0b0e903f1c125721668b140fcfc977570ac7bab0e65d040d`, `ribbon.four_seasons.png` `0db17f4386d4f9113d6bf5d7b24e367fff0ee022af4568b51318427db913bea8` (768 px, as the other Leagues'; provenance in `assets/clubhouse/sources/`). They replace W21-15's stand-ins, whose tool is gone.

Drawn in code by Claude, all still (no reduced-motion change), in `nature_identity.gdshader`:
the Honeycomb, Orchard, Clover and Cicada Pins on the lane (identities 6 to 9), and the Acorn
and Homing Balls (4 and 5) recoloured to their painted cards.

Art flags on for the 25 items: every Nature item now has its art. The two kits' pictures
follow their loadouts (W21-16). WebP 0.9 import (PACK-A rule).

## KIT-NA — Nature's Meadow and Grove Kits (W21-16; Claude, 2026-12-26)

Original Nano Banana Pro (Gemini 3 Pro Image) art, generated by the owner 2026-12-25 (ET) from
docs/art/briefs/NATURE-NANO-kits-prompts.md (images 15 and 16), with references cut from the
game's own art. One try each, both used. No external donor image. The generators' terms
apply; no exclusive copyright or independent legal clearance is claimed. The invisible
SynthID watermark stays.

As lossless WebP ignored by Godot, so never in a build; file SHA-256:
- `assets/items/kits/sources/NATURE-NANO-kit_meadow.webp` `d076433c394829f5b2c670ef0156bc40b25c823e9f03046f5a1381e88bb43446` (image 15, as received)
- `assets/items/kits/sources/NATURE-NANO-kit_grove.webp` `8ef9f1c45f9edbc4f4a521d5635dc9808e785529fab501df6375e4a5fa405f24` (image 16; the Heartwood and Homing Balls are the game's own art, set in by Claude)

Runtime files, SHA-256: `assets/items/kits/kit.meadow.png` `a380b46e2ba36dc538cd0c1dff6b3675f89d9b5a2065516d541d1820f135fec1` and `kit.grove.png`
`2ff7be78c6e5ab5208f6926ae2f7d750f7ebad562b645ec8a9ff4a4206d7951c` (1024 px; `tools/author_kit_art.py`, its "edges" key), with icon, card
and reduced_motion AtlasTextures and Nature's frame. Art flags on for both kits: every Nature
item and kit now has its art. WebP 0.9 import (PACK-A rule).

## W21-18 — Nature items' effects, sounds and looks (AV-NA3, Claude, 2026-12-26)

Nature's 31 items cue where they act: 23 on the score, 3 on the lane alone, 5 when played,
back in the hand or in the shop. The owner saw them in a clip and a sheet of stills before
they were committed ("Yes, use them all"). Original code-drawn cues
(`src/presentation/nature_glyph.gd`; a cost or an unpaid count in cold steel and without a
sound), each showing the resolver's or the lane's count or fact, never the animation's: bees,
one for each honeyed pin (Hive Ball, Honeycomb Pin, Busy Bees, Queen Bee with a crown); honey
drops (Honey Jar, Beeswax); a ring for each year (Heartwood Ball); an acorn with its mass
(Acorn Ball); an arrow home (Homing Ball); a level line through thorns (Moss Wrap); a blade
(Harvest Edge); webbed feet (Goose Pin); a sprout (Mushroom Pin, Wildwood, Replant), one for
each regrown pin (Second Crop, Compost); the season's own sign (Orchard Pin, Evergreen,
Almanac, Leap Year); three leaves, or four when lucky (Clover Pin); four marks (Cicada Pin); a
join (Graft); climbing leaves (Ivy); a jar filling (Winter Store); a growing chain (Food
Chain); a bud (Late Bloomer); a vine between two ends (Tanglevine); steam (Smoker); glass over
a sprout (Greenhouse). Counted spots are ringed on the score rack.

On the lane itself (`src/presentation/nature_items.gd`): bees fly from the cue to each pin
they honey, whose coat shows as its bee lands; a regrown pin rises from turned earth; a Goose
Pin waddles to its next spot; the Smoker's drift; the Homing Ball's card on its way back. None
of it moves under reduced motion or flash. Still looks (`nature_growth.gd`,
`nature_identity.gdshader`, `assets/items/nature/nature_mark.gd` and `.gdshader`, seven
`in_play.<modification>.tscn`): the Orchard Pin in each season, the Cicada Pin's husk, the
Heartwood Ball's rings, the Acorn Ball's colour, and a mark for each modification (Ivy as high
as it has climbed, the Honey Jar empty or full, the Evergreen's sprig, the Graft's tag, Moss
Wrap, Beeswax, and Harvest Edge glowing in Autumn). No collision.

Original deterministic foley from `tools/author_foley.py` (a new "buzz") and
`tools/author_nature_audio.py`, no donor recordings (mono 22050 Hz); manifest
`assets/audio/nature_sources.json`:
- ball.hive: buzz, 236 Hz, 0.70 s, layers at 0/0.09/0.18 s, peak -6.745 dBFS, RMS -19.260 dBFS. SHA256 `cfffa72d5274d81bb03cda18f16323bdc616f3ffa0a28930ba08ed8e71b1f03f`.
- ball.heartwood: wood, 148 Hz, 0.60 s, layers at 0/0.13 s, peak -6.745 dBFS, RMS -26.183 dBFS. SHA256 `86bb6e9eba90d04d814fd8aa0550832f07bc01055b99500c815dfad18eba7b17`.
- pin.goose: rubber, 392 Hz, 0.35 s, layers at 0/0.1 s, peak -6.745 dBFS, RMS -18.209 dBFS. SHA256 `4c22c9f28f7ef25215e54e03763b17c6352fe705fd237fd9e785d68f4de1801b`.
- pin.mushroom: rubber, 620 Hz, 0.30 s, layers at 0 s, peak -6.745 dBFS, RMS -22.975 dBFS. SHA256 `0a896248edb4b2483bd5f20667c6881faceb064cbf3141f889e74670efb716d5`.
- charm.winter_store: wood, 430 Hz, 0.60 s, layers at 0/0.09/0.17/0.27 s, peak -6.745 dBFS, RMS -23.142 dBFS. SHA256 `4f264fc492a5d19dde34e95eea1b8f1af162514bfbaa05453bb702aa995ffe8c`.
- charm.wildwood: crack, 360 Hz, 0.60 s, layers at 0/0.12/0.26 s, peak -6.745 dBFS, RMS -26.492 dBFS. SHA256 `f59889ebbcabbd649a2b4b7c8b18ed0835dab466c4811d99a8512820ef3c2675`.
- ball.acorn: wood, 690 Hz, 0.35 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -26.146 dBFS. SHA256 `6f78b456fc7613f0ae6bfccb228e8e39178316277a9faff3a78c606a674bc11d`.
- ball.homing: cloth, 640 Hz, 0.60 s, layers at 0/0.11/0.22/0.33 s, peak -6.745 dBFS, RMS -19.182 dBFS. SHA256 `799fe391eb08f76ee3ffb684ee44e10967b8cfadd03973eb7cc89eba470afcf5`.
- pin.honeycomb: glass, 210 Hz, 0.50 s, layers at 0/0.08 s, peak -6.745 dBFS, RMS -24.362 dBFS. SHA256 `df9a6f7f56ad315c82d0d4b62a532bec3a78809fbc437b37535d6604e0259c82`.
- pin.orchard: wood, 270 Hz, 0.40 s, layers at 0/0.08 s, peak -6.745 dBFS, RMS -25.950 dBFS. SHA256 `646a55e2bb3fd9da037e58d58f4d9d61926916e7b7c313051aeb6f20860e7767`.
- pin.clover: glass, 880 Hz, 0.50 s, layers at 0/0.08/0.16 s, peak -6.745 dBFS, RMS -23.520 dBFS. SHA256 `eb6b5580903d7a1c59a021005b033148a66e661de369a9957b2d7b2e8a2acd8f`.
- ball_mod.moss_wrap: cloth, 210 Hz, 0.55 s, layers at 0/0.12 s, peak -6.745 dBFS, RMS -19.053 dBFS. SHA256 `697561a5a85862404fff5365e6188bfa7117340a3cdbb723797999bcc59753fd`.
- ball_mod.beeswax: swish, 420 Hz, 0.45 s, layers at 0/0.1 s, peak -6.745 dBFS, RMS -20.388 dBFS. SHA256 `5711ed2912ff9b520437f0dd2288357fde9fdfb453bcc8777a5ed521148f0435`.
- ball_mod.harvest_edge: metal, 780 Hz, 0.50 s, layers at 0/0.05 s, peak -6.745 dBFS, RMS -23.479 dBFS. SHA256 `aa61c9b0d759a15accedabf352d5c9f443fcaea3290c6b2cc6fbca5c51da75db`.
- pin_mod.graft: cloth, 760 Hz, 0.40 s, layers at 0/0.14 s, peak -6.745 dBFS, RMS -18.487 dBFS. SHA256 `b3b33d7bdde9cc3a4d4b91f42a40456452f4e40b550a540053614b6db2506c53`.
- pin_mod.honey_jar: glass, 540 Hz, 0.45 s, layers at 0/0.1 s, peak -6.745 dBFS, RMS -25.200 dBFS. SHA256 `d69d7dae673d2a17dadcd519159acb9931c6ca09a768f0f0dc8e8d270a31fdf1`.
- pin_mod.ivy: paper, 420 Hz, 0.45 s, layers at 0/0.1/0.2 s, peak -6.745 dBFS, RMS -25.059 dBFS. SHA256 `99cb82ade4458bcd6913f10af75901f5b89a9ab3bce9af54295e362487e5ff39`.
- charm.almanac: paper, 260 Hz, 0.50 s, layers at 0/0.17 s, peak -6.745 dBFS, RMS -24.510 dBFS. SHA256 `fbba484c156d084573e6ad7f73d65189302bec530617d53b3e7e81384c764932`.
- charm.busy_bees: buzz, 290 Hz, 0.55 s, layers at 0/0.06/0.12 s, peak -6.745 dBFS, RMS -19.446 dBFS. SHA256 `92d88868816c244cdc975700b733b170b6ffb61da6dd1121b0fe94a99f5382fd`.
- charm.food_chain: rubber, 180 Hz, 0.55 s, layers at 0/0.11/0.24 s, peak -6.745 dBFS, RMS -19.925 dBFS. SHA256 `46c7bd7faa8582e713ee74dea720068fd8655c74cb7aa49ff7ea4db74ee4f354`.
- charm.second_crop: rubber, 500 Hz, 0.50 s, layers at 0/0.1/0.2 s, peak -6.745 dBFS, RMS -19.213 dBFS. SHA256 `9ba01b0c4484410beb486b5854bebea49247864be42a5848a9c2dd739a7055f1`.
- charm.late_bloomer: glass, 392 Hz, 0.75 s, layers at 0/0.12/0.24/0.36 s, peak -6.745 dBFS, RMS -24.922 dBFS. SHA256 `9e01ad56b02742f2abf8ac3c75f1d44e959e4266afc056cf24bdd9366a75bf32`.
- consumable.smoker: swish, 130 Hz, 0.75 s, layers at 0/0.3 s, peak -6.745 dBFS, RMS -20.619 dBFS. SHA256 `b18307a1e8f1d25aac7902e2342b0327a00e4762ba6d7082e7aad92a032824c4`.
- consumable.leap_year: paper, 330 Hz, 0.60 s, layers at 0/0.1/0.2/0.3 s, peak -6.745 dBFS, RMS -23.327 dBFS. SHA256 `536b4cee37a439e4cf2c95e8f2ec902f4a4d6ce637f1ff31c5c9ce16b3758741`.
- consumable.replant: cloth, 150 Hz, 0.55 s, layers at 0/0.2/0.33 s, peak -6.745 dBFS, RMS -20.301 dBFS. SHA256 `7e5ab03c0dae318a6461e7e788964273278fb4891d3fa4995a88a99e9db0b772`.
- consumable.tanglevine: cloth, 540 Hz, 0.50 s, layers at 0/0.08/0.2 s, peak -6.745 dBFS, RMS -19.592 dBFS. SHA256 `d87489604902784330b65bdaa73eb2a165445104d956b4de7bbebf71bbf90551`.
- shop_upgrade.greenhouse: glass, 1240 Hz, 0.65 s, layers at 0/0.09/0.2 s, peak -6.745 dBFS, RMS -23.464 dBFS. SHA256 `beca71150e9b6667cf6fdae9b8c46e94c8ad7acbf7e5e4cf84bc1b632bf7f2d2`.
- pin.cicada: crack, 2600 Hz, 0.60 s, layers at 0/0.05/0.1/0.15/0.2/0.25 s, peak -6.745 dBFS, RMS -23.139 dBFS. SHA256 `d6b5e24418df4c00f83c4a30c18ebd937679f4863ab950260446ebd9542db8bd`.
- pin_mod.evergreen: glass, 1560 Hz, 0.45 s, layers at 0/0.1 s, peak -6.745 dBFS, RMS -23.838 dBFS. SHA256 `31fd79af48d191599946297dc21b43174ab8037aded89cf59f24e706a9cb1cef`.
- charm.queen_bee: buzz, 152 Hz, 0.80 s, layers at 0/0.1/0.2 s, peak -6.745 dBFS, RMS -20.349 dBFS. SHA256 `33b23e7bbdaa3897cd478729f81c12b700a4abb0f74b028af3935b3f6ab191ac`.
- charm.compost: cloth, 95 Hz, 0.60 s, layers at 0/0.16 s, peak -6.745 dBFS, RMS -18.912 dBFS. SHA256 `2113d57b05e18b3105e5f50564197476f5bfaec8c9cc8776a610c5ceba050450`.
