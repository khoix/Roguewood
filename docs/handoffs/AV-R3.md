# Agent task handoff — AV-R3 (Royal's art pack 2: DC-R3, DC-R4 and the mastery ribbons)

## Assignment
- **Objective:** Wave 18, W18-5 (Claude): art for Royal's other 14 items and the three mastery ribbons. Claude writes the Nano prompts, the owner generates them, and Claude integrates them as for pack 1 (E22-L04).
- **Owner decision (2026-12-07):** art is Nano's until 2026-12-10; Claude prompts and integrates.
- **Owner:** Claude. **Reviewer:** the repository owner, by PR.
- **State:** DONE (see "Limitations").
- **Branch:** `claude/roguewood-build`.

## What was done
| Part | State |
|---|---|
| Prompts | docs/art/briefs/ROYAL-NANO-pack2-prompts.md: images 11 (a 4×2 sheet), 12 (3×2) and 13 (three ribbons). Their references are cut from the game's own art: six pack-1 items, Salvage's ribbons, and Royal's trophy. |
| Cutting | `python3 tools/author_royal_art.py --pack2 DIR` (items_c.png, items_d.png, ribbons.png). Nano's magenta varied from cell to cell (about #FF00FF down to #C800C8), so this mode (`key(..., local=True)`) unmixes each edge against its nearest background pixel. The corner sparkle is cleared. Every cell is asserted to hold exactly one piece. |
| Items | `assets/items/royal/source.royal_items_2.png` (4×4 cells of 512) holds the Orb Ball, Signet Pin, Second Audience, Royal Decree, Royal Warrant, Treasury, Chamberlain, Rear Guard, Sentries, Rank and File, Single Combat, Grace, Regalia and Royal Mint. Each has icon, card and reduced-motion AtlasTextures and Royal's plum-and-gilt frame, with `artwork` true. All 27 Royal items now have art. |
| In play | Drawn in code (royal_identity.gdshader):<br>- **6, the Orb Ball:** gold, with a jewelled cross-strap of red and blue stones.<br>- **7, the Signet Pin:** white marble with gold neck rings and a gold signet head bearing a pressed crown.<br>Both are static. Gold here uses a lower metallic than the trim, because a whole gold surface went olive without reflections (seen in the first capture). |
| Ribbons | `assets/clubhouse/ribbon.{head_of_the_table,one_shot,crown_jewels}.png`, 768 px squares with a 2% margin, as Salvage's. The Clubhouse loads them by `ribbon.<goal>`. |
| Web | `tools/web_textures.py` applied: four new imports at WebP 0.9. `--check` passes. |

## W18-5a: the Signet Pin in ivory
Nano's first Signet Pin had a marble body, too close to the Marble Pin. At the owner's request (2026-12-08) it was redrawn from "Fix 1" in the prompts. `python3 tools/author_royal_art.py --signet DIR` keys `signet.png` and replaces atlas cell 1. The in-play look (identity 7) is ivory again, with the gold seal head. Unit, J22L04ART headless and J22L04ART rendered pass. The redraw's pixels are coarser than its neighbours' at full size; at the game's sizes (64 and 160 px) the difference is slight.

## Validation evidence
| Command | Outcome |
|---|---|
| `qa.py unit` | PASS. league_royal_test now requires all 27 items' art slots and flags, the Orb Ball's and Signet Pin's own static looks (identities 6 and 7), and the three ribbons. **Mutation:** setting the Orb Ball's identity to 5 fails "ball.orb's in-play look is its own". Moving a ribbon's PNG away does **not** fail, because Godot's imported copy remains. |
| `qa.py content` | PASS. |
| J22L04ART headless and rendered | PASS. It adds the Signet Pin racked at 6, the Orb Ball armed from the hand, a second items sheet (the 14 at game sizes) and the three ribbons. |
| J22L04, J11, J11ART | PASS. |

## Limitations
- **Effects and sound** for all 27 items are W18-8 (`effects_audio` false).
- **Not tried on a phone.**
