extends SceneTree
## E13 slice build-strategy simulation (ADR 008). Plays whole seeded attempts of the
## production slice (two Divisions, six matches) with the real run inventory, shop,
## equipment deck, League, boss rules, frame builder and resolver. Only pinfall is
## synthetic: a documented, seeded model of an ordinary player (below) in which the
## ball, charged spin, Dead Straight and Anchor mass change the odds. Each strategy
## buys, places, orders and throws towards one build; baselines buy nothing or buy
## at random. It measures whether distinct builds can win the slice and how they
## score, not feel or fun: that needs human play on a device.
## E22-L02: `--content=neon` plays the eight-Division Neon League with its kit, its
## specialist weights and two Neon builds; its rules shift the model as NEON_MODEL
## says. The slice's numbers are unchanged by this.
## E22-L03: `--content=salvage` plays the Salvage League with the Salvage Kit, its
## specialist weights and two Salvage builds (materials; modifications with a Patch);
## SALVAGE_MODEL shifts strikes on Grit and Warped Boards.
## E22-L04: `--content=royal` plays the Royal League with the Royal Kit, its specialist
## weights and two Royal builds (precision; value); ROYAL_MODEL shifts curves on Brass
## Inlay and strikes on the Crowned Lane. Every League's shop now offers Royal's items
## once unlocked, so House, Neon and Salvage numbers move. Scoring now passes the
## rules in force and an item lookup (what resists or is mended stays under Rust),
## and the builds can buy pin modifications. Every League's shop now also offers
## Salvage's items once unlocked (owner, 2026-11-30), so House and Neon numbers move.
## E24a (owner, 2026-12-01: human runs end in Divisions 3-4, at best 6, never a title):
## `--profile=novice|average|accurate` sets the player model (PROFILES; average is the
## E13 model, unchanged); the `smart` strategy buys whatever a real frame says is worth
## most per dollar (the closest stand-in for a thinking player); every report records
## where runs end, the money each source paid and what was bought when.
## E22-L05: `--content=spectral` plays the Spectral League with the Spectral Kit, its
## specialist weights and two Spectral builds (echo; order); SPECTRAL_MODEL shifts curves
## on the Mirror Line and repeats the last first roll on the Ghost Line. Every League's
## shop now offers Spectral's items once unlocked, so the other Leagues' numbers move.
## E18-C41 (W20-3): FOUNDRY_MODEL says how Foundry's lanes and Heavy Set shift the
## model, from the physics measured in handoffs/E18-C41.md (only when they are in play,
## so no other League's numbers move); Brittle Rack cracks pins through the run
## inventory and Blast Doors reads the report's direct hits, as the lab does.
## E22-L06 (W20-12): `--content=foundry` plays the Foundry League with the Foundry Kit
## and its builds (heavy, blast, pressure and the theme buyer). The report carries the
## thrown ball's mass (ball, modification and the Counterweight's rack) and the roll's
## blasts (a Spark Ball's burst, each Fuse Pin that falls; FOUNDRY_MODEL), so the mass
## and blast items pay as in the lab; Heavy Set spares a heavier ball by its mass, and on
## the Rolling Mill and the Slag Heap every build but the random buyer hooks (measured).
## E18-C49 (W21-8): NATURE_MODEL says how Nature's lanes and what grows between the rolls
## shift the model, from the physics measured in handoffs/E18-C49.md (only when they are in
## play). E18-C50: seasons, honey that stays, luck and what Nature's items keep count of are
## played as in the lab.
## E22-L07 (W21-15): `--content=nature` plays the Nature League with the Meadow Kit and its
## builds (beekeeper, harvest, second growth and the theme buyer). Honey a Charm keeps from
## the last frame stops most first-roll strikes, a ball in Beeswax frees more of it, and
## every build but the random buyer hooks in the Wind as on the Thorns (measured). The smart
## buyer's frames now honey and regrow pins, and turn through the year when an item asks.
## G21: each League's shop offers only the Leagues a Career that has just opened it would
## have (`opens`), so an earlier League's numbers no longer see a later one's items.
## KIT-1 (W18-7): `--kit=<kit id>` starts every attempt with that kit, from any live
## League (ContentSet.find_kit), for `qa.py kits`' kit and League pairings.
## Usage: godot --headless --script res://tools/slice_strategies.gd -- [--runs=N] [--out=path] [--unlocked] [--content=neon|salvage|royal|spectral|foundry|nature] [--profile=average] [--kit=kit.neon]
## --compare runs matched-seed kit probes outside E24a (House by default). Example:
## --content=neon --compare --only=house_only,curve_score,curve_house --runs=500
## The first --only policy is the reference. Per-boss success is conditional
## on reaching that boss. Outcomes may diverge after a strategy changes play.
## spare_kit and curve_kit buy for both rolls, leave_kit aims for one survivor,
## echo_kit seeks retriggers, and order_kit and head_last target Last Rites.
## --career=<player-data export> uses that Career's shop gates and checks kit access.
## W20-9 (E18-C46, G17): Foundry's workshop upgrades. smart_smelter and smart_pattern are
## the smart buyer with the Smelter or the Pattern Shop bought at its price at the first
## visit it can afford it; the _d2 arms buy it at the first Division 2 visit, and the
## _free probes are given it at the first visit, so the tool's worth can be told from its
## price's. smart_clearance_d2 and smart_punch_d2 buy a live upgrade the same way, as a
## yardstick. The smart buyer uses either once owned (_smelt, _cast_choice). Compare with
## --compare --only=smart,smart_smelter_d2,smart_pattern_d2,... (--upgrade-price=N
## probes another price); handoffs/E18-C46.md has the measurement.
const ContentSet = preload("res://src/rules/content_set.gd")
const League = preload("res://src/rules/league_run.gd")
const RunInventory = preload("res://src/rules/run_inventory.gd")
const Shop = preload("res://src/rules/shop.gd")
const Deck = preload("res://src/rules/card_deck.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Regrowth = preload("res://src/rules/regrowth.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const UnlockGraph = preload("res://src/career/unlock_graph.gd")
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
## Ordinary-player pinfall model (synthetic, provisional).
const STRIKE := 0.28 # House ball, straight, at the pocket
const BALL_STRIKE := {"ball.hammer": 0.10, "ball.hook": 0.08, "ball.wrecking": 0.10, "ball.spark": 0.03} # Hook's bonus needs spin; W20-14 measured the last two (handoffs/KIT-FO.md)
const MASS_STRIKE := 0.15 # W21-16: the Acorn Ball's strikes per House Ball of mass over (or under) one, from 1,200 paired pocket throws a mass (0.85: 0.472, 1.0: 0.481, 1.15: 0.501, 1.35: 0.537, 1.5: 0.557; handoffs/W21-16.md)
const CURVE_STRIKE := 0.05 # any charged (curved) shot: a better entry angle
const HOOK_OVERCURVE := 0.10 # Hook Ball: chance a charged throw misses the pocket badly
const ANCHOR_STRIKE := -0.03 # per racked Anchor (heavier pins)
const POCKET := 0.75 # the head pin is the first direct knockdown
const SPARE := 0.40
const LEAVE_ONE := 0.50 # an intentional single-pin leave on roll two
const GRADES := ["miss", "clean", "clean", "sweet", "perfect"]
const GRADE_ORDER := ["miss", "clean", "sweet", "perfect"]
## E24a: three players. `average` is the E13 model above. `first` is the uniform range
## of pins a first roll that is not a strike knocks down.
const PROFILES := {
	"novice": {"strike": 0.15, "pocket": 0.55, "spare": 0.25, "first": [4, 8], "grades": ["miss", "miss", "clean", "clean", "sweet"]},
	"average": {"strike": STRIKE, "pocket": POCKET, "spare": SPARE, "first": [6, 9], "grades": GRADES},
	"accurate": {"strike": 0.45, "pocket": 0.9, "spare": 0.6, "first": [7, 9], "grades": ["clean", "sweet", "sweet", "perfect", "perfect"]},
}
static var profile: Dictionary = PROFILES.average
## Strategy: wanted pins (with preferred rack spots), wanted Charms (priority
## order), ball preference, whether it charges spin, and its frame plan.
const STRATEGIES := {
	"strike_chain": {"pins": {"pin.ruby": [1, 2, 3, 5, 4, 6]}, "charms": ["charm.flat_bonus", "charm.finisher", "charm.turkey_club", "charm.last_chance", "charm.spare_change"],
		"balls": ["ball.hammer", "ball.hook", "ball.house"], "spin": true, "plan": "strike"},
	"echo_ruby": {"pins": {"pin.ruby": [1, 3, 2, 5, 4, 6]}, "charms": ["charm.flat_bonus", "charm.encore", "charm.spare_change", "charm.last_chance", "charm.finisher"],
		"balls": ["ball.echo", "ball.hammer", "ball.house"], "spin": false, "plan": "strike"},
	"gold_growth": {"pins": {"pin.grower": [1, 2, 3, 5], "pin.gold": [4, 6, 8, 9, 7, 10]}, "charms": ["charm.gold_rush", "charm.patient_investor", "charm.flat_bonus", "charm.last_chance", "charm.spare_change"],
		"balls": ["ball.hammer", "ball.house"], "spin": false, "plan": "strike"},
	"anchor_survivor": {"pins": {"pin.anchor": [7, 10, 4, 6]}, "charms": ["charm.lone_survivor", "charm.standing_order", "charm.last_chance", "charm.flat_bonus", "charm.spare_change"],
		"balls": ["ball.house", "ball.hammer"], "spin": false, "plan": "leave_one"},
	"hook_artist": {"pins": {"pin.ruby": [1, 2, 3]}, "charms": ["charm.hook_artist", "charm.flat_bonus", "charm.finisher", "charm.last_chance"],
		"balls": ["ball.hook", "ball.hammer", "ball.house"], "spin": true, "plan": "strike"},
	"house_only": {"pins": {}, "charms": [], "balls": ["ball.house"], "spin": false, "plan": "strike"},
	"random_buyer": {"pins": {}, "charms": [], "balls": [], "spin": false, "plan": "strike", "random": true},
}

## W19-12b (owner, 2026-12-16): Neon's and Royal's own items (Charms, pins, balls and
## modifications; the simulation plays no consumable or shop upgrade), for `neon_first`
## and `royal_first`, which follow the League's theme as `spectral_first` does. Their
## named lane and crown builds would need mastery items a fresh Career has not unlocked.
const NEON_THEME := ["ball.oilskin", "ball.laser", "pin.tempo", "charm.neon_sign", "ball_mod.blacklight", "ball.glow", "pin.prism", "ball_mod.grip_tape", "pin_mod.spotlight", "charm.afterimage", "charm.laser_level", "charm.dry_side", "charm.lane_reader", "charm.bounce_back", "charm.straight_money", "ball.comet", "charm.metronome", "pin.compass", "charm.split_pattern", "charm.dry_run", "charm.long_game", "charm.second_chance"]
const ROYAL_THEME := ["pin.page", "pin.throne", "ball.regent", "pin_mod.sash", "charm.bookends", "pin.marble", "pin.coffer", "ball.scepter", "charm.precedence", "charm.heirloom", "charm.coronation", "charm.rear_guard", "charm.sentries", "charm.rank_and_file", "ball.orb", "charm.chamberlain", "charm.single_combat", "charm.grace", "pin.signet", "charm.regalia", "charm.royal_mint"]

## Neon builds, played with the House builds that still apply in the Neon League.
## neon_straight's own ball, the Laser Ball, is a boss reward, so in a fresh Career it buys
## Hammers rather than play the Neon Kit's curving Hook and Glow Balls (W19-12b).
const NEON_STRATEGIES := {
	"neon_curve": {"pins": {"pin.prism": [1, 2, 3, 5, 4, 6]}, "charms": ["charm.afterimage", "charm.flat_bonus", "charm.neon_sign", "charm.hook_artist", "charm.finisher"],
		"balls": ["ball.glow", "ball.hook", "ball.house"], "spin": true, "plan": "strike"},
	"neon_straight": {"pins": {"pin.ruby": [1, 2, 3, 5, 4, 6], "pin.tempo": [4, 6]}, "charms": ["charm.laser_level", "charm.flat_bonus", "charm.finisher", "charm.turkey_club", "charm.last_chance"],
		"balls": ["ball.laser", "ball.hammer", "ball.house"], "spin": false, "plan": "strike"},
	"neon_first": {"theme": NEON_THEME, "pins": {}, "charms": [], "balls": ["ball.comet", "ball.glow", "ball.hook", "ball.house"], "spin": true, "plan": "strike"},
}
const NEON_SHARED := ["strike_chain", "house_only", "random_buyer"]
## How Neon's rules shift the ordinary-player model (synthetic, provisional): Oil
## Slick halves what a curve adds; Narrow Lane costs every first roll some strikes;
## under Strobe a release is graded one step worse.
const NEON_MODEL := {"oil_slick_curve_scale": 0.5, "narrow_lane_strike": -0.05, "strobe_grades": ["miss", "miss", "clean", "clean", "sweet"]}
const NEON_GATES := ["gate.slick_cleared", "gate.laser_lena_cleared", "gate.dj_flicker_cleared", "gate.neon_champion_cleared", "gate.neon_champion"]

## Salvage builds (E22-L03): a material rack, and a modification rack held together by
## a Patch against Rust.
const SALVAGE_STRATEGIES := {
	"salvage_materials": {"pins": {"pin.iron": [1, 2, 3, 5], "pin.chain": [4, 6, 8, 9]}, "charms": ["charm.cast_iron", "charm.tin_tally", "charm.flat_bonus", "charm.finisher", "charm.bare_metal"],
		"balls": ["ball.hammer", "ball.gold", "ball.house"], "spin": false, "plan": "strike"},
	# The materials build with Carbon Copy (the champion's first-clear Charm, so only in
	# --unlocked runs), kept leftmost where it copies the Charm beside it.
	"salvage_copy": {"pins": {"pin.iron": [1, 2, 3, 5], "pin.chain": [4, 6, 8, 9]}, "charms": ["charm.carbon_copy", "charm.cast_iron", "charm.tin_tally", "charm.flat_bonus", "charm.finisher"],
		"balls": ["ball.hammer", "ball.gold", "ball.house"], "spin": false, "plan": "strike"},
	"salvage_mods": {"pins": {}, "mods": {"pin_mod.patch": [5], "pin_mod.copper_coating": [2, 3, 8, 9], "pin_mod.spread": [1, 4, 6]},
		"charms": ["charm.workshop", "charm.flat_bonus", "charm.finisher", "charm.scrap_dealer", "charm.turkey_club"],
		"balls": ["ball.hammer", "ball.house"], "spin": false, "plan": "strike"},
}
const SALVAGE_SHARED := ["strike_chain", "house_only", "random_buyer"]
## How Salvage's lanes shift the ordinary-player model (synthetic, provisional): Grit
## slows the ball (fewer strikes; a heavier Hammer or Gold Ball, or a Ballast card,
## loses half as much); Warped Boards drifts it right (fewer strikes; True Rail holds).
const SALVAGE_MODEL := {"grit_strike": -0.06, "warped_strike": -0.06, "heavy_balls": ["ball.hammer", "ball.gold", "ball.rebuilt"]}
const SALVAGE_GATES := ["gate.miser_moll_cleared", "gate.grimewell_cleared", "gate.scrapjack_cleared", "gate.salvage_champion_cleared", "gate.salvage_champion"]

## Royal builds (E22-L04): a precision rack that wants the head pin first (Scepter,
## Spearhead on the 1, Precedence, Coronation, Rank and File), and a value rack of
## Marble, Coffer and Page Pins with the back-row Charms.
const ROYAL_STRATEGIES := {
	"royal_precision": {"pins": {"pin.marble": [2, 3, 5]}, "mods": {"pin_mod.spearhead": [1]},
		"charms": ["charm.precedence", "charm.coronation", "charm.rank_and_file", "charm.flat_bonus", "charm.finisher"],
		"balls": ["ball.scepter", "ball.hammer", "ball.house"], "spin": false, "plan": "strike"},
	"royal_value": {"pins": {"pin.marble": [1, 2, 3], "pin.coffer": [4, 5, 6], "pin.page": [8, 9]},
		"charms": ["charm.heirloom", "charm.rear_guard", "charm.sentries", "charm.rank_and_file", "charm.flat_bonus"],
		"balls": ["ball.scepter", "ball.hammer", "ball.house"], "spin": false, "plan": "strike"},
	"royal_first": {"theme": ROYAL_THEME, "pins": {}, "charms": [], "balls": ["ball.regent", "ball.scepter", "ball.hammer", "ball.house"], "spin": false, "plan": "strike"},
}
const ROYAL_SHARED := ["strike_chain", "house_only", "random_buyer"]
## How Royal's lanes shift the ordinary-player model (synthetic, provisional): Brass
## Inlay drains side spin on its centre strip (a curve adds half as much); the Crowned
## Lane pushes an off-centre ball toward the gutter (fewer strikes; a straight Scepter
## Ball, thrown down the middle, loses half as much).
const ROYAL_MODEL := {"inlay_curve_scale": 0.5, "crowned_strike": -0.06, "straight_balls": ["ball.scepter"]}
const ROYAL_GATES := ["gate.lord_tally_cleared", "gate.herald_cleared", "gate.duchess_cleared", "gate.royal_champion_cleared", "gate.royal_champion"]

## Spectral builds (E22-L05; corrected in W19-12a, G14): an echo rack that pays for
## repeats (Marble Pins at the front for the Wraith and Echo Balls to repeat, Haunting,
## Reflection, Requiem) and a second-ball rack that pays when a frame is not a strike
## (Second Sight, Vigil), both throwing the kit's Spare Ball on roll 2. The first
## versions (W19-11) put Last Rites, which pays only when the head pin falls last, into
## strike builds, and carried nothing for the repeats to pay on. Named builds buy only
## their own Charms and pins and reroll for them, so they buy little; `spectral_first`
## is the theme as a player follows it: any of Spectral's items it is offered and has
## room for (SPECTRAL_THEME: its Charms, pins, balls and ball mods; the simulation plays
## no consumable or shop upgrade), and otherwise what the random buyer would buy.
const SPECTRAL_THEME := ["ball.revenant", "pin.frost", "pin.phantom", "charm.requiem", "ball.spectre", "pin.bell", "ball.wraith", "ball_mod.phase_coat", "charm.haunting", "charm.reflection", "charm.last_rites", "charm.second_sight", "charm.vigil", "pin.echo", "charm.choir", "charm.bell_tower", "ball_mod.second_echo", "charm.vow_of_silence", "charm.stillness", "ball.ghost", "charm.ember", "charm.wick", "charm.ouija_ball"]
const SPECTRAL_STRATEGIES := {
	"spectral_echo": {"pins": {"pin.marble": [1, 2, 3]}, "charms": ["charm.haunting", "charm.reflection", "charm.requiem", "charm.flat_bonus", "charm.finisher"],
		"balls": ["ball.wraith", "ball.echo", "ball.house"], "roll2_balls": ["ball.spare_ball"], "spin": false, "plan": "strike"},
	"spectral_order": {"pins": {"pin.marble": [1, 2, 3]}, "charms": ["charm.second_sight", "charm.vigil", "charm.flat_bonus", "charm.finisher", "charm.reflection"],
		"balls": ["ball.wraith", "ball.house"], "roll2_balls": ["ball.spare_ball"], "spin": false, "plan": "strike"},
	"spectral_first": {"theme": SPECTRAL_THEME, "pins": {}, "charms": [], "balls": ["ball.spectre", "ball.wraith", "ball.echo", "ball.house"],
		"roll2_balls": ["ball.revenant", "ball.spare_ball"], "spin": false, "plan": "strike"},
}
const SPECTRAL_SHARED := ["strike_chain", "house_only", "random_buyer"]
## How Spectral's lanes shift the ordinary-player model (synthetic, provisional): past
## the Mirror Line the hook turns back (a curve adds nothing); the Ghost Line draws the
## ball to the last line this match (a first roll after a strike strikes more often,
## after a miss less often; the match's first roll has no line).
const SPECTRAL_MODEL := {"mirror_curve_scale": 0.0, "ghost_follow": 0.05}
## How Foundry's lanes and rules shift the ordinary-player model (synthetic, from the
## physics measured in handoffs/E18-C41.md): the Rolling Mill halves a straight ball's
## strikes (a curve hops the grooves); the Slag Heap halves a straight ball's strikes
## and costs a curve a sixth (one in six crossed a lump); Heavy Set leaves a House-weight
## ball 0.45 of its strikes and a heavy one 0.65; under Blast Doors the ball itself fells
## two pins of a roll, three about one roll in three (the rest fall to other pins). A
## ball wearing the Flux Coat (W20-8) meets neither lane's scale.
## W20-12: a blast in the model takes some of the roll's fallen pins as its own (it adds
## none): a Spark Ball's burst five to seven (W20-14: 5.9 over 240 throws, those it moves
## and those they topple; it was one to three, the pins it moves), a Fuse Pin's smaller
## burst none to two of the pins after it (measured 1.0 with the Fuse at the head).
## W20-12 measured it again on 60 seeded pocket throws a cell (handoffs/E22-L06.md): Blast
## Doors' direct hits average 2.7 a strike, and Heavy Set keeps a strike by the thrown
## ball's mass, 0.15 of the House Ball's, 0.65 at x1.15 and 0.94 at x1.35 (straight and
## hooked together; interpolated between, held beyond).
const FOUNDRY_MODEL := {"mill_straight_scale": 0.5, "slag_straight_scale": 0.5, "slag_curve_scale": 0.85,
	"heavy_set_by_mass": [[1.0, 0.15], [1.15, 0.65], [1.35, 0.94]], "blast_direct": 2, "blast_third": 0.7,
	"spark_moves": [5, 7], "fuse_moves": [0, 2], "direct": 2, "direct_third": 0.4, "spark_direct": 1, "spark_second": 0.25}
## How Nature's lanes and rules shift the ordinary-player model (synthetic, from the physics
## measured in handoffs/E18-C49.md and E18-C48.md): the Thorns leave a straight ball almost
## no strikes and a curve nearly all; the Wind costs a straight ball a fifth and a curve
## nothing; on the Moss a player who moves over between frames keeps nearly all their
## strikes and one who doesn't (the random buyer) about half, once the match has a first
## line. Honey on what the first roll left halves the spares, and a pin grown back costs a
## third. Migration and Hibernation are played as the lab plays them.
## W21-15 measured the rest on the same physics (24 pocket throws a cell, straight and
## hooked; handoffs/E22-L07.md): honey kept into a frame (Queen Bee) leaves a first roll 14
## of 480 strikes against 21 of 48 on a clean rack; in Beeswax about half, and nearly all the
## spares. The Acorn Ball's light weight costs no strikes.
const NATURE_MODEL := {"thorns_straight_scale": 0.05, "thorns_curve_scale": 0.95, "wind_straight_scale": 0.8,
	"moss_moved_scale": 0.95, "moss_repeat_scale": 0.5, "honey_spare_scale": 0.48, "regrown_spare_scale": 0.68,
	"kept_strike_scale": 0.07, "waxed_strike_scale": 0.45, "waxed_spare_scale": 0.85}
## W20-14: whether a roll counts the ball's own hits as measured (240 throws a cell, wide
## aim: 2.4 pins, 1.2 for the Spark Ball, whose burst fells most of what it met) or the one
## pin the earlier Leagues' budgets were tuned with. Set by simulate(): Foundry only.
static var MEASURED_HITS := false
## Foundry builds (E22-L06; E17-L06's three committed builds, W20-12): a heavy rack thrown
## straight (heavy balls, Lead Core, Oak and Iron Pins, Dead Weight, Momentum, Heavy Duty);
## a blast rack (the Spark Ball, Fuse and Crucible Pins, Heat Sink, Blast Radius, Chain
## Reaction, Powder Room); and big frames for Pressure Gauge (Hot Iron, Redline, Pressure
## Cooker, Safety Valve, Overtime Shift with the House strike Charms). The mastery and
## boss rewards among them (Counterweight, Cannonball, Momentum, Heavy Duty, Fuse, Crucible,
## Chain Reaction, Powder Room, Redline, Pressure Cooker, Overtime Shift) are bought only
## once unlocked; `foundry_first` is the theme buyer, as `spectral_first`. W20-14 leaves three
## items out of its list, as consumables and upgrades are, because its throws get little or
## nothing from them: the Rivet (the simulator links no pins), the Shrapnel Coat (no ball
## finds a gutter) and the Flux Coat (these players hook over the grooves and past the slag).
const FOUNDRY_THEME := ["ball.counterweight", "pin.tempered", "pin.detonator", "pin.boiler", "charm.molten_core", "ball.splitter", "pin.crucible", "ball.spark", "ball.wrecking", "ball_mod.lead_core", "ball_mod.hot_iron", "pin_mod.lead_weight", "pin_mod.hairline_crack", "pin_mod.heat_sink", "charm.blast_radius", "charm.dead_weight", "charm.clean_hit", "charm.safety_valve", "ball.cannonball", "pin.fuse", "charm.momentum", "charm.heavy_duty", "charm.chain_reaction", "charm.powder_room", "charm.redline", "charm.pressure_cooker", "charm.overtime_shift"]
const FOUNDRY_STRATEGIES := {
	"foundry_heavy": {"pins": {"pin.oak": [1, 2, 3], "pin.iron": [4, 6]}, "ball_mods": ["ball_mod.lead_core"],
		"charms": ["charm.dead_weight", "charm.momentum", "charm.heavy_duty", "charm.flat_bonus", "charm.finisher"],
		"balls": ["ball.cannonball", "ball.counterweight", "ball.wrecking", "ball.hammer", "ball.workhorse", "ball.house"], "spin": false, "plan": "strike"},
	"foundry_blast": {"pins": {"pin.fuse": [2, 3, 5], "pin.crucible": [1]}, "mods": {"pin_mod.heat_sink": [4, 6, 8, 9]},
		"charms": ["charm.blast_radius", "charm.chain_reaction", "charm.powder_room", "charm.flat_bonus", "charm.finisher"],
		"balls": ["ball.spark", "ball.wrecking", "ball.hammer", "ball.house"], "spin": false, "plan": "strike"},
	"foundry_pressure": {"pins": {"pin.ruby": [1, 2, 3]}, "ball_mods": ["ball_mod.hot_iron"],
		"charms": ["charm.redline", "charm.pressure_cooker", "charm.safety_valve", "charm.overtime_shift", "charm.finisher", "charm.flat_bonus"],
		"balls": ["ball.wrecking", "ball.hammer", "ball.workhorse", "ball.house"], "spin": false, "plan": "strike"},
	"foundry_first": {"theme": FOUNDRY_THEME, "pins": {}, "charms": [], "balls": ["ball.wrecking", "ball.spark", "ball.counterweight", "ball.hammer", "ball.house"], "spin": false, "plan": "strike"},
}
const FOUNDRY_SHARED := ["strike_chain", "house_only", "random_buyer"]
const FOUNDRY_GATES := ["gate.gauge_cleared", "gate.iron_mae_cleared", "gate.glassjaw_cleared", "gate.foreman_kole_cleared", "gate.foundry_champion_cleared", "gate.foundry_champion"]
## Nature builds (E22-L07; E17-L07's three committed builds): bees and honey that pay on
## the spare; a rack and Charms that turn with the seasons; and pins that grow back and pay
## twice. What the rivals, the title and the mastery goals unlock among them (the Hive and
## Heartwood Balls, the Mushroom and Cicada Pins, Winter Store, Wildwood, Queen Bee, Compost,
## Evergreen) is bought only once unlocked. `nature_first` is the theme buyer, as
## `foundry_first`; left out of its list, because the simulator's throws get nothing from
## them: Graft (it links no pins), the Moss Wrap (these players hook round the thorns and
## move over on the moss) and the Acorn Ball (weight alone).
const NATURE_THEME := ["pin.goose", "pin.mushroom", "ball.hive", "charm.winter_store", "charm.wildwood", "ball.heartwood", "pin.orchard", "pin.clover", "pin.honeycomb", "charm.almanac", "charm.food_chain", "charm.busy_bees", "charm.late_bloomer", "charm.second_crop", "ball_mod.harvest_edge", "ball_mod.beeswax", "pin_mod.honey_jar", "pin_mod.ivy", "ball.homing", "charm.queen_bee", "charm.compost", "pin.cicada", "pin_mod.evergreen"]
const NATURE_STRATEGIES := {
	"nature_beekeeper": {"pins": {"pin.honeycomb": [1, 2, 3, 5]}, "mods": {"pin_mod.honey_jar": [7, 10, 8, 9]},
		"charms": ["charm.busy_bees", "charm.queen_bee", "charm.late_bloomer", "charm.finisher"],
		"balls": ["ball.hive", "ball.hammer", "ball.workhorse", "ball.house"], "spin": false, "plan": "strike"},
	"nature_harvest": {"pins": {"pin.orchard": [1, 2, 3, 5, 4, 6]}, "mods": {"pin_mod.evergreen": [1, 2, 3]}, "ball_mods": ["ball_mod.harvest_edge"],
		"charms": ["charm.almanac", "charm.winter_store", "charm.late_bloomer", "charm.finisher"],
		"balls": ["ball.heartwood", "ball.hammer", "ball.workhorse", "ball.house"], "spin": false, "plan": "strike"},
	"nature_second_growth": {"pins": {"pin.mushroom": [1, 2, 3, 5]},
		"charms": ["charm.second_crop", "charm.wildwood", "charm.compost", "charm.late_bloomer", "charm.finisher"],
		"balls": ["ball.hammer", "ball.workhorse", "ball.house"], "spin": false, "plan": "strike"},
	"nature_first": {"theme": NATURE_THEME, "pins": {}, "charms": [], "balls": ["ball.heartwood", "ball.hammer", "ball.hive", "ball.workhorse", "ball.house"],
		"spin": false, "plan": "strike"},
}
const NATURE_SHARED := ["strike_chain", "house_only", "random_buyer"]
const NATURE_GATES := ["gate.wren_cleared", "gate.briar_cleared", "gate.queenie_cleared", "gate.burl_cleared", "gate.nature_champion_cleared", "gate.nature_champion"]
const SPECTRAL_GATES := ["gate.hush_cleared", "gate.winter_widow_cleared", "gate.wisp_cleared", "gate.spectral_champion_cleared", "gate.spectral_champion"]

## P1. A probe buys its specified cards and build pieces, then fills from the
## actual deck's possibilities. House controls buy nothing. None are shipped
## balance policies. head_last is a sensitivity bound on order control, not a
## prediction that a human can force an order. No boss changes its accuracy.
static func comparison_strategies() -> Dictionary:
	var spare := STRATEGIES.house_only.merged({"forecast": true, "balls": SMART.balls,
		"roll2_balls": ["ball.spare_ball", "ball.revenant"]}, true)
	var curve := spare.merged({"spin": true, "balls": ["ball.hook", "ball.house"]}, true)
	var leave := STRATEGIES.anchor_survivor.merged({"forecast": true})
	var echo := SPECTRAL_STRATEGIES.spectral_echo.merged({"forecast": true})
	var order := SPECTRAL_STRATEGIES.spectral_order.merged({"forecast": true,
		"charms": ["charm.last_rites", "charm.second_sight", "charm.vigil"]}, true)
	var house := STRATEGIES.house_only.merged({"spin": true, "no_shop": true}, true)
	return {"smart_smelter": SMART.merged({"upgrade": "shop_upgrade.smelter"}), "smart_pattern": SMART.merged({"upgrade": "shop_upgrade.pattern_shop"}), # W20-9 (G17)
		"smart_smelter_free": SMART.merged({"upgrade": "shop_upgrade.smelter", "upgrade_free": true}), "smart_pattern_free": SMART.merged({"upgrade": "shop_upgrade.pattern_shop", "upgrade_free": true}),
		"smart_smelter_d2": SMART.merged({"upgrade": "shop_upgrade.smelter", "upgrade_division": 2}), "smart_pattern_d2": SMART.merged({"upgrade": "shop_upgrade.pattern_shop", "upgrade_division": 2}),
		# the same measure for two live upgrades, as a yardstick
		"smart_clearance_d2": SMART.merged({"upgrade": "shop_upgrade.clearance_tag", "upgrade_division": 2}), "smart_punch_d2": SMART.merged({"upgrade": "shop_upgrade.punch_card", "upgrade_division": 2}),
		"curve_house": house, "curve_score": house.merged({"fixed_pinfall": true}),
		"spare_kit": spare, "curve_kit": curve, "leave_kit": leave, "echo_kit": echo,
		"order_kit": order, "head_last": order.merged({"head_last": true})}

## An optional real Career. Only read the export. Never import a run, settings
## or a player's personal data into the report.
static func career_gates(text: String, set_id: String, kit_id: String) -> Dictionary:
	var data := preload("res://src/persistence/player_data.gd").parse(text,
		preload("res://src/persistence/save_store.gd").create("user://"))
	if not data.ok: return {"error": data.error}
	var graph := ContentSet.career_graph()
	var career: Dictionary = data.career
	preload("res://src/persistence/career_profile.gd").credit_prior_totals(career, graph.objectives)
	var access := UnlockGraph.league_access(graph, career, graph.league_of_set.get(set_id, ""))
	if not access.is_empty(): return {"error": access}
	var kits := preload("res://src/career/kit_carry.gd").picker(set_id, ContentSet.league_kits(set_id), career, graph)
	if not kit_id.is_empty() and not kits.any(func(k): return k.open and k.kit.id == kit_id):
		return {"error": "Kit unavailable to this Career: " + kit_id}
	return {"gates": career.unlocked, "opens": ContentSet.LEAGUES.filter(func(id): return UnlockGraph.league_access(graph, career, graph.league_of_set.get(id, "")).is_empty())}

## G21 (W21-15): the Leagues whose items a simulated shop offers: the House, Neon and
## Salvage, open from the start, and each later one up to the League played, as in a Career
## that has just opened it. A fixture League's shop keeps its whole pool ([]).
static func opens(set_id: String) -> Array:
	var at := ContentSet.LEAGUES.find(set_id)
	return [] if at < 0 else ContentSet.LEAGUES.slice(0, maxi(at + 1, 3))

func _init() -> void:
	var compare := "--compare" in OS.get_cmdline_user_args()
	var career_path := ""
	var runs := 400
	var out := ""
	var unlocked := "--unlocked" in OS.get_cmdline_user_args()
	RETURNING = "--returning" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--runs="): runs = int(arg.get_slice("=", 1))
		if arg.begins_with("--out="): out = arg.get_slice("=", 1)
	var set_id := "house" if compare else "slice"
	var profile_name := "average"
	var only: Array = []
	var targets_path := ""
	var kit_id := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--career="):
			career_path = arg.trim_prefix("--career=")
			if not compare or unlocked or RETURNING or not FileAccess.file_exists(career_path):
				printerr("Use --career with --compare, an existing export and no other unlock flags.")
				quit(1)
				return
		if arg.begins_with("--kit="): kit_id = arg.get_slice("=", 1)
		if arg.begins_with("--content="): set_id = arg.get_slice("=", 1)
		if arg.begins_with("--profile="): profile_name = arg.get_slice("=", 1)
		if arg.begins_with("--only="): only = Array(arg.get_slice("=", 1).split(","))
		if arg.begins_with("--targets="): targets_path = arg.get_slice("=", 1)
		if arg.begins_with("--build-reroll-floor="): BUILD_REROLL_FLOOR = int(arg.get_slice("=", 1)) # probes
		if arg.begins_with("--boss-prep="): PREP_WEIGHT = float(arg.get_slice("=", 1)) # probes: 0 is no preparation
		if arg.begins_with("--first-seed="): FIRST_SEED = int(arg.get_slice("=", 1)) # W19-12b probes: held-out seeds
		if arg.begins_with("--upgrade-price="): UPGRADE_PRICE = int(arg.get_slice("=", 1)) # W20-9 probes
		if arg.begins_with("--route="): ROUTE = arg.get_slice("=", 1) # W20-13: safe, high, random or think
		if arg.begins_with("--think="): THINK = float(arg.get_slice("=", 1))
		if arg.begins_with("--high-targets="): HIGH_TARGETS = Array(arg.get_slice("=", 1).split(",")).map(func(t): return int(t)) # W20-13 probes: High Stakes', one for each Division that has it
		if arg.begins_with("--high-pay="): HIGH_PAY = int(arg.get_slice("=", 1))
	if compare and (runs < 1 or FIRST_SEED < 1 or (RETURNING and unlocked) or set_id not in ContentSet.LEAGUES or not PROFILES.has(profile_name)
			or not only.all(func(n): return strategies(set_id).has(n) or comparison_strategies().has(n))):
		printerr("--compare requires a live League, known profile and policies, positive runs and seed, and at most one unlock option.")
		quit(1)
		return
	var career := {}
	if not career_path.is_empty():
		career = career_gates(FileAccess.get_file_as_string(career_path), set_id, kit_id)
		if career.has("error"):
			printerr(career.error)
			quit(1)
			return
	var report := simulate(runs, unlocked, set_id, profile_name, only, targets_path, kit_id, compare, career)
	if report.is_empty():
		printerr("Simulation incomplete or unknown kit: " + kit_id)
		quit(1)
		return
	print(JSON.stringify(report.summary, "  "))
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		if file == null:
			printerr("Cannot write report to " + out)
			quit(1)
			return
		file.store_string(JSON.stringify(report, "  "))
	print("ROGUEWOOD_SLICE_SIM_OK")
	quit(0)

static func strategies(set_id: String) -> Dictionary:
	if set_id not in ["neon", "salvage", "royal", "spectral", "foundry", "nature"]:
		var house: Dictionary = STRATEGIES.duplicate()
		house["smart"] = SMART
		house["saver"] = SAVER
		return house
	var own: Dictionary = {"neon": NEON_STRATEGIES, "salvage": SALVAGE_STRATEGIES, "royal": ROYAL_STRATEGIES, "spectral": SPECTRAL_STRATEGIES, "foundry": FOUNDRY_STRATEGIES, "nature": NATURE_STRATEGIES}[set_id]
	var out: Dictionary = own.duplicate()
	for name in {"neon": NEON_SHARED, "salvage": SALVAGE_SHARED, "royal": ROYAL_SHARED, "spectral": SPECTRAL_SHARED, "foundry": FOUNDRY_SHARED, "nature": NATURE_SHARED}[set_id]:
		out[name] = STRATEGIES[name]
	out["smart"] = SMART
	out["saver"] = SAVER
	if set_id == "foundry": # W20-14: they throw the League's own heavy ball first, and the Forge Kit's Counterweight before the House Ball
		for name in ["smart", "saver", "strike_chain"]:
			out[name] = out[name].merged({"balls": ["ball.wrecking"] + out[name].balls.filter(func(id): return id != "ball.house") + ["ball.counterweight", "ball.house"]}, true)
	if set_id == "nature": # W21-16: they throw Nature's own balls (and the Workhorse) before the House Ball, and a Hook Ball where the lane fights a straight one
		for name in out:
			if name in ["house_only", "random_buyer"]: continue
			var own_balls := ["ball.workhorse", "ball.acorn", "ball.homing", "ball.house"]
			var order: Array = out[name].balls.filter(func(id): return id not in own_balls and id != "ball.heartwood")
			out[name] = out[name].merged({"balls": ["ball.heartwood"] + order + own_balls, "lane_balls": {Lane.THORNS: ["ball.hook"], Lane.WIND: ["ball.hook"]}}, true)
	return out

## only: run just these strategies. targets_path: a JSON [[opener, feature, boss], …]
## per Division that replaces the content's targets (E24a's curve search).
static func simulate(runs: int, unlocked: bool = false, set_id: String = "slice", profile_name: String = "average", only: Array = [], targets_path: String = "", kit_id: String = "", compare: bool = false, career: Dictionary = {}) -> Dictionary:
	profile = PROFILES.get(profile_name, PROFILES.average)
	MEASURED_HITS = set_id == "foundry"
	var content := ContentSet.load_set(set_id)
	if not kit_id.is_empty():
		content.kit = ContentSet.find_kit(kit_id, set_id)
		if content.kit.is_empty(): return {}
	if not targets_path.is_empty():
		var curve: Array = JSON.parse_string(FileAccess.get_file_as_string(targets_path))
		for d in mini(curve.size(), content.divisions.size()):
			for m in 3:
				content.divisions[d].matches[m].target = int(curve[d][m])
	var stakes: Array = content.divisions.map(func(d): return d.matches[1]).filter(func(m): return m.has("high_stakes")).map(func(m): return m.high_stakes)
	for i in stakes.size(): # W20-13 probes
		if i < HIGH_TARGETS.size(): stakes[i].target = HIGH_TARGETS[i]
		if HIGH_PAY > 0: stakes[i].pay = HIGH_PAY
	var match_count := 0
	for d in content.divisions:
		match_count += d.matches.size()
	var summary := {"runs": runs, "route": ROUTE, "career_unlocks": unlocked, "targets": content.divisions.map(func(d): return d.matches.map(func(m): return int(m.target))),
		"outcome_model": {"strike": STRIKE, "ball_strike": BALL_STRIKE, "curve_strike": CURVE_STRIKE, "hook_overcurve": HOOK_OVERCURVE,
			"anchor_strike": ANCHOR_STRIKE, "pocket": profile.pocket, "spare": profile.spare, "leave_one": LEAVE_ONE, "first_roll_count": "%d-%d uniform" % profile.first, "accuracy": profile.grades},
		"profile": profile_name, "kit": String(content.kit.get("id", "")), "strategies": {}}
	summary.outcome_model.strike = profile.strike
	if set_id == "neon":
		summary["content"] = set_id
		summary["neon_model"] = NEON_MODEL
	if set_id == "salvage":
		summary["content"] = set_id
		summary["salvage_model"] = SALVAGE_MODEL
	if set_id == "royal":
		summary["content"] = set_id
		summary["royal_model"] = ROYAL_MODEL
	if set_id == "spectral":
		summary["content"] = set_id
		summary["spectral_model"] = SPECTRAL_MODEL
	if set_id == "foundry":
		summary["content"] = set_id
		summary["foundry_model"] = FOUNDRY_MODEL
	if set_id.begins_with("nature"):
		summary["content"] = set_id
		summary["nature_model"] = NATURE_MODEL
	var all: Dictionary = strategies(set_id)
	if compare:
		var probes := comparison_strategies()
		all.merge(probes)
		if only.is_empty(): only = ["house_only", "smart"] + probes.keys()
		summary["content"] = set_id
		summary["career_unlocks"] = unlocked or RETURNING or career.has("gates")
		summary["comparison"] = {"first_seed": FIRST_SEED, "last_seed": FIRST_SEED + runs - 1,
			"pool": "export" if career.has("gates") else ("returning" if RETURNING else ("league rewards" if unlocked else "initial")),
			"pinfall": "Synthetic. Strategies share initial seeds. Choices can consume different draws.",
			"curve_score": "Curved scoring with straight House pinfall.",
			"head_last": "Optimistic order control. The head pin goes last in the rack with no change to knockdown counts."}
	if not only.is_empty():
		for name in all.keys():
			if name not in only: all.erase(name)
	for name in all:
		var stats := new_stats(match_count)
		if compare:
			stats["play"] = {"strike": 0, "spare": 0, "open": 0, "left_one": 0, "head_last": 0,
				"retriggers": 0, "freeze_moves": 0, "balls": {}}
			if career.has("gates"):
				stats["gates"] = career.gates
				stats["opens"] = career.opens
		for seed_value in range(FIRST_SEED, FIRST_SEED + runs):
			_attempt(name, all[name], seed_value, content, unlocked, stats)
		if stats.by_seed.size() != runs: return {}
		var bought: Array = stats.bought.keys()
		bought.sort_custom(func(a, b): return stats.bought[a] > stats.bought[b])
		summary.strategies[name] = {"win_rate": snappedf(float(stats.won) / runs, 0.001), "division1_clear_rate": snappedf(float(stats.d1) / runs, 0.001),
			"matches_won_distribution": stats.reached.map(func(n): return snappedf(float(n) / runs, 0.001)),
			"frame_score_mean": snappedf(_mean(stats.frame_scores), 0.1), "strike_frame_mean": snappedf(_mean(stats.strike_scores), 0.1),
			"non_strike_frame_mean": snappedf(_mean(stats.non_strike_scores), 0.1), "money_at_end_mean": snappedf(_mean(stats.money_end), 0.01),
			"top_purchases": bought.slice(0, 6).map(func(id): return "%s×%d" % [id, stats.bought[id]]),
			"ended_at": _sorted_counts(stats.ended, runs), "income_per_run": _per_run(stats.income, runs), "spend_per_run": _per_run(stats.spend, runs),
			"items_bought_by_division": _per_run(stats.bought_by_division, runs),
			# W20-9: the workshop's uses per run (upgrade bought, melts, casts)
			"workshop_per_run": _per_run(stats.workshop, runs),
			"best_frame_mean_by_division": _means(stats.best_frame_by_division),
			# W19-12b: each Division's boss: [runs that reached it, share of those that cleared it, mean score / target]
			"boss_by_division": _boss_table(stats.bosses),
			# item -> [offered, bought, mean gain per dollar as a share of the frame, unaffordable]
			"offers": _offer_table(stats.offers),
			# W19-12b: matches won on each seed, in order, for paired comparisons in tuning
			"matches_won_by_seed": stats.by_seed,
			# W20-13: the features' routes: choice -> [times chosen, features won on it]
			"routes": stats.routes}
		if compare:
			summary.strategies[name]["play"] = stats.play
	if compare:
		var ref: String = only[0]
		summary.comparison["reference"] = ref
		var baseline: Array = summary.strategies[ref].matches_won_by_seed
		for result in summary.strategies.values():
			var matches: Array = result.matches_won_by_seed
			var paired := {"more": 0, "same": 0, "fewer": 0, "delta_mean": 0.0}
			for i in runs:
				var delta := int(matches[i]) - int(baseline[i])
				paired["more" if delta > 0 else ("same" if delta == 0 else "fewer")] += 1
				paired.delta_mean += float(delta) / runs
			paired.delta_mean = snappedf(paired.delta_mean, 0.001)
			result["paired_matches_won"] = paired
			result["opener_clears"] = runs - matches.count(0)
	return {"summary": summary}

static func new_stats(match_count: int) -> Dictionary:
	var stats := {"won": 0, "d1": 0, "matches": [], "frames": 0, "frame_scores": [], "non_strike_scores": [], "strike_scores": [],
		"money_end": [], "bought": {}, "reached": [], "ended": {}, "offers": {}, "income": {}, "spend": {}, "bought_by_division": {}, "best_frame_by_division": {}, "bosses": {}, "by_seed": [], "workshop": {}, "routes": {"safe": [0, 0], "high": [0, 0]}}
	stats.reached.resize(match_count + 1)
	stats.reached.fill(0)
	return stats

## One attempt: shop between matches, deck frames, synthetic pinfall, real scoring.
static func _attempt(name: String, strategy: Dictionary, seed_value: int, content: Dictionary, unlocked: bool, stats: Dictionary) -> void:
	_valued.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "pinfall"]) # the same throws for every strategy on a seed
	var policy := RandomNumberGenerator.new()
	policy.seed = hash([seed_value, name])
	var catalogue: Dictionary = content.catalogue
	if strategy.has("upgrade") and not catalogue.items.any(func(i): return i.id == strategy.upgrade):
		# W20-9: a pending Foundry upgrade joins this run's catalogue (never offered: pool weight 0)
		catalogue = catalogue.duplicate()
		catalogue["items"] = catalogue.items + [_workshop_item(strategy.upgrade)]
	var run = RunInventory.create(catalogue, content.kit.pins, content.kit.deck, int(content.kit.money))
	var shop = Shop.create(catalogue, hash([seed_value, "shop"]))
	shop.specialists = content.get("specialists", {})
	shop.open_leagues = stats.get("opens", opens(String(content.id))).duplicate() # G21
	if RETURNING:
		shop.unlocked = returning_gates(content.divisions)
	if unlocked:
		shop.unlocked = {"neon": NEON_GATES, "salvage": SALVAGE_GATES, "royal": ROYAL_GATES, "spectral": SPECTRAL_GATES, "foundry": FOUNDRY_GATES, "nature": NATURE_GATES}.get(content.id, ["gate.surveyor_cleared", "gate.custodian_cleared"]).duplicate()
	if stats.has("gates"): shop.unlocked = stats.gates.duplicate()
	var deck = Deck.create_with(run.deck_cards(), seed_value)
	var league = League.create(content.divisions)
	var won_matches := 0
	while true:
		var match_frame := 0
		var keep := ""
		var ghost := 0 # the Ghost Line's last first roll this match: 1 a strike, -1 not, 0 none yet
		var asleep := 0 # E18-C49: the Charm slot Hibernation has asleep this match (1-based)
		var banks: Array = [] # E18-C42: this match's banked frames, as the lab's match_points
		while not league.match_over():
			match_frame += 1
			deck.start_frame(keep)
			keep = ""
			var reports: Array = []
			var mods := {} # W20-14: roll -> the ball modification its card wears
			var rack: Array = ALL.duplicate()
			# E18-C50: the honey Queen Bee kept, each Clover's draws and the cards thrown.
			var nature: Dictionary = _nature_charms(run, league.rules(), asleep)
			var kept: Dictionary = run.kept_honey() if nature.keeps > 0 else {}
			var leave := {"honey": kept, "kept": kept.duplicate()} if not kept.is_empty() else {} # E18-C49: what came between the rolls (Overgrowth, Honeytrap)
			var luck := {}
			var thrown := {}
			var season: String = run.season(match_frame)
			for roll_index in [1, 2]:
				var lane := String(league.current_match().get("lane_condition", ""))
				var ball := _pick_ball(strategy, deck, policy, league.rules(), roll_index, lane)
				# W20-12: on Foundry's lanes a thinking player hooks (measured: a hook hops the
				# Mill's grooves and rolls past the Slag Heap's lumps; handoffs/E22-L06.md).
				var foundry_lane: bool = lane in [Lane.ROLLING_MILL, Lane.SLAG_HEAP, Lane.THORNS, Lane.WIND] and not strategy.get("random", false) # E18-C49: and on the Thorns; W21-15: and in the Wind
				var spin: float = 0.6 if (strategy.spin or ball.item_id == "ball.hook" or foundry_lane) else 0.0
				spin = RivalRules.constrain_launch(league.rules(), {"spin": spin}).spin
				if not ball.uid.is_empty():
					deck.play(ball.uid, roll_index)
					thrown[roll_index] = ball.uid
				var plan: String = strategy.plan
				if plan == "leave_one" and not run.charms.any(func(e): return e.item_id == "charm.lone_survivor"):
					plan = "strike" # nothing pays for a leave yet
				if RivalRules.bank(league.rules(), {"score": 1, "category": "open"}).score == 0:
					plan = "strike" # Clean Sweep: a leave banks nothing, so clear the rack
				var card_mod: String = run.card_mod(ball.uid) if not ball.uid.is_empty() else ""
				mods[roll_index] = card_mod
				var model_spin := 0.0 if strategy.get("fixed_pinfall", false) else spin
				if lane in [Lane.ROLLING_MILL, Lane.SLAG_HEAP, Lane.THORNS, Lane.WIND]: # the lanes read the ball's effective spin (a Cannonball cannot hook)
					model_spin *= float(ItemPhysics.ball(run.item(ball.item_id)).get("spin_response", 1.0))
				var fallen := _pinfall(rng, roll_index, rack, ball.item_id, model_spin, plan, run, league.rules(), lane, card_mod, ghost, strategy.get("head_last", false),
					_nature_scale(lane, Lane.is_curved(model_spin), roll_index, match_frame, leave, strategy.get("random", false),
						run.item(card_mod) if not RivalRules.mods_off(league.rules()) else {}),
					own_strike(run, ball.item_id, ball.uid))
				if stats.has("play"):
					stats.play.balls[ball.item_id] = int(stats.play.balls.get(ball.item_id, 0)) + 1
				if roll_index == 1 and lane == Lane.GHOST_LINE:
					ghost = 1 if fallen.size() == ALL.size() else -1
				reports.append(_report(roll_index, fallen, rack, ball.item_id, spin, rng, league.rules(), _thrown_mass(run, ball.item_id, card_mod, league.rules(), rack), _bursts(run, ball.item_id, fallen)))
				luck = run.draw_luck(fallen, luck) # E18-C50
				rack = rack.filter(func(p): return p not in fallen)
				if rack.is_empty() or roll_index == 2 or RivalRules.single_roll(league.rules()): # E18-C29: One and Done
					break
				var more: Dictionary = RivalRules.between_rolls(league.rules()) # E18-C49; E18-C50: and the Charms'
				more["charm_regrow"] = nature.regrow
				more["kept"] = kept
				leave = Regrowth.between(run.loadout(), run.item, reports[0], more, run._draw_effect)
				rack = rack + leave.get("regrown", [])
			var context := {"match_frame": match_frame, "strike_streak": run.strike_streak,
				"match_score": league.match_score, "match_target": league.target(), "rival_rules": league.rules().duplicate(),
				"sold_count": run.ledger.filter(func(row): return row.kind == "sale").size(), "money": run.money,
				"match_banks": banks.duplicate(), "match_kind": String(league.current_match().get("kind", "")), "floor_used": run.floor_used, # E18-C42
				"season": season, "harvest": run.harvest, "luck": luck} # E18-C50
			for key in ["honey", "regrown"]:
				if leave.has(key): context[key] = leave[key]
			var built := _played_frame(run, league.rules(), catalogue, reports, mods, context, asleep,
				thrown.keys().reduce(func(out, r): return out.merged({r: run.card_years(thrown[r])}), {}))
			var result := Rules.resolve(built.frame)
			if not result.ok:
				push_error("slice sim frame refused: %s" % str(result.errors))
				return
			run.credit_frame(RivalRules.paid(league.rules(), result).result, built.frame)
			run.apply_frame(result, built.frame, RivalRules.crack_chance(league.rules())) # E18-C41: Brittle Rack
			var banked: int = RivalRules.bank(league.rules(), result).score
			run.settle_pins(built.frame.rolls, context.get("honey", {}), nature.keeps) # E18-C50
			run.store_harvest(season, banked)
			if result.category == "strike" and thrown.has(1):
				run.card_struck(thrown[1])
				if bool(run.item(String(run.cards[thrown[1]].item_id)).get("returns", false)): deck.recall(thrown[1])
			var dkey := "D%d" % league.division_number()
			stats.best_frame_by_division[dkey] = stats.best_frame_by_division.get(dkey, []) + [banked]
			league.record_frame(banked)
			if match_frame == 1 and RivalRules.sleeps(league.rules()): # E18-C49: Hibernation, Migration
				asleep = int(RivalRules.top_charm(built.frame, int(result.score)).get("slot", 0))
			if RivalRules.shifts(league.rules()) and not league.match_over():
				run.shift_rack()
			if not league.match_over():
				run.wander() # E18-C50
			banks.append(maxi(banked, 0))
			if stats.has("play"):
				stats.play[result.category] += 1
				stats.play.retriggers += int(result.retriggers)
				if rack.size() == 1: stats.play.left_one += 1
				if result.facts.last_fallen == 1: stats.play.head_last += 1
			stats.frames += 1
			stats.frame_scores.append(banked)
			(stats.strike_scores if result.category == "strike" else stats.non_strike_scores).append(banked)
			var hand: Array = deck.options()
			if not hand.is_empty():
				keep = _pick_ball(strategy, deck, policy, league.rules()).uid
		run.restore_rack() # E18-C49
		run.wander() # E18-C50: a Goose Pin's own move stays
		if String(league.current_match().get("kind", "")) == "boss": # W19-12b: survival at each boss
			var bk := "D%d" % league.division_number()
			var row: Array = stats.bosses.get(bk, [0, 0, 0.0])
			row[0] += 1
			row[1] += 0 if league.outcome == "lost" else 1
			row[2] += float(league.match_score) / maxf(1.0, float(league.target()))
			stats.bosses[bk] = row
		if league.outcome == "lost":
			var where := "D%d %s" % [league.division_number(), String(league.current_match().get("kind", "?"))]
			stats.ended[where] = int(stats.ended.get(where, 0)) + 1
			break
		won_matches += 1
		if league.division_cleared() and league.division_number() == 1:
			stats.d1 += 1
		if league.outcome == "won":
			stats.won += 1
			break
		var cleared: bool = league.division_cleared()
		run.drop_consumed(deck.exhausted.duplicate())
		if league.active.match_index == 1 and league.active.feature_route != "": # W20-13: the feature won
			stats.routes[league.active.feature_route][1] += 1
		run.settle_match(int(league.results[-1].frames), RivalRules.frozen(league.rules()), league.active.route_bonus()) # E18-C34: Charm Freeze; W20-13: High Stakes
		league.active.offer_feature_route() # W20-13: before a feature with High Stakes
		if league.active.choose_feature_route(_route_high(strategy, league, seed_value, name)):
			stats.routes[league.active.feature_route][0] += 1
		shop.open_visit(run, league.division_number() + (1 if cleared else 0))
		if stats.has("on_shop"):
			stats.on_shop.call(run, shop)
		var before_buys: int = stats.bought.values().reduce(func(a, n): return a + n, 0)
		var coming: Dictionary = league.upcoming()
		var prep := boss_rules(coming)
		var forecast: Dictionary = strategy if strategy.get("forecast", false) else {}
		if strategy.has("upgrade") and shop.division >= int(strategy.get("upgrade_division", 1)):
			_buy_upgrade(run, String(strategy.upgrade), stats, bool(strategy.get("upgrade_free", false)))
			shop.reprice(run) # a Clearance Tag's dollar off
		if strategy.get("smart", false):
			_smart_shop(run, shop, catalogue, stats, int(strategy.get("reserve", 0)), [], 3, prep, forecast)
		elif not strategy.get("no_shop", false):
			_shop(name, strategy, run, shop, policy, stats)
			if committed(name, strategy): # W19-12b (G15): then the rest as a thinking player would
				_smart_shop(run, shop, catalogue, stats, 0, build_items(strategy), 1, prep, forecast)
		if not forecast.is_empty() and coming.match.kind == "boss" and RivalRules.frozen(prep):
			if _shield_charms(run, catalogue, forecast, prep) and stats.has("play"):
				stats.play.freeze_moves += 1
		var dk := "D%d" % league.division_number()
		stats.bought_by_division[dk] = int(stats.bought_by_division.get(dk, 0)) + stats.bought.values().reduce(func(a, n): return a + n, 0) - before_buys
		league.next_match()
		deck.sync(run.deck_cards())
		deck.start_match()
	if stats.has("on_attempt_end"):
		stats.on_attempt_end.call(run, league)
	stats.reached[won_matches] += 1
	stats.by_seed.append(won_matches)
	stats.money_end.append(run.money)
	if league.outcome == "won":
		stats.ended["title"] = int(stats.ended.get("title", 0)) + 1
	for row in run.ledger:
		var bucket: Dictionary = stats.income if int(row.amount) > 0 and row.kind not in RunInventory.SPEND else stats.spend
		bucket[row.kind] = int(bucket.get(row.kind, 0)) + absi(int(row.amount))

## W20-13 (D11): the route a player takes before a feature with High Stakes. ROUTE (--route=)
## or the strategy's own `route`: "safe" or "high" always; "random" a coin; "think" judges by
## the opener just won: High Stakes when its points a frame, over a whole match, reach THINK
## times its target. A miss ends the run, so a careful player wants room (handoffs/ASTRA-ROUTE.md).
static var ROUTE := "safe"
static var THINK := 2.0 # --think=
static var HIGH_TARGETS: Array = [] # probes: the League's own without them
static var HIGH_PAY := 0
static func _route_high(strategy: Dictionary, league, seed_value: int, name: String) -> bool:
	if league.active.route_preview().is_empty():
		return false
	var policy_name := String(strategy.get("route", ROUTE))
	if policy_name == "random" or (strategy.get("random", false) and not strategy.has("route") and ROUTE == "think"):
		var coin := RandomNumberGenerator.new()
		coin.seed = hash([seed_value, name, "route"]) # its own draw: the buyer's other choices stay as they were
		return coin.randf() < 0.5
	if policy_name == "think":
		var opener: Dictionary = league.results[-1]
		var preview: Dictionary = league.active.route_preview()
		return float(opener.score) / maxf(1.0, float(opener.frames)) * league.active.frames_per_match() >= THINK * float(preview.high)
	return policy_name == "high"

## The strategy's ball for this roll from the hand ({uid, item_id}); House if none.
## W19-12a: a build may name `roll2_balls` for the second ball (a Spare Ball on a spare).
static func _pick_ball(strategy: Dictionary, deck, policy: RandomNumberGenerator, rules: Array, roll_index: int = 1, lane: String = "") -> Dictionary:
	var balls: Array = deck.options().filter(func(o): return o.kind == "ball")
	if strategy.get("random", false) and not strategy.has("theme"):
		balls = balls.filter(func(o): return RivalRules.ball_allowed(rules, o.item_id))
		if balls.is_empty() or policy.randf() < 0.3:
			return {"uid": "", "item_id": "ball.house"}
		return balls[policy.randi_range(0, balls.size() - 1)]
	var order: Array = (strategy.get("roll2_balls", []) + strategy.balls if roll_index == 2 else strategy.balls).duplicate().filter(func(b): return RivalRules.ball_allowed(rules, b))
	if roll_index == 1 and strategy.has("lane_balls"): # W21-16
		order = strategy.lane_balls.get(lane, []) + order
	if RivalRules.spin_disabled(rules):
		order = order.filter(func(b): return b != "ball.hook") # a Hook Ball cannot hook under Dead Straight
	for wanted in order:
		if wanted == "ball.house":
			return {"uid": "", "item_id": "ball.house"}
		for b in balls:
			if b.item_id == wanted:
				return b
	return {"uid": "", "item_id": "ball.house"}

## W21-16: what the Acorn Ball's own mass, grown by the strikes this card has thrown, adds to
## (or takes from) its strike odds. 0 for every other ball: BALL_STRIKE speaks for them.
static func own_strike(run, ball: String, uid: String) -> float:
	var item: Dictionary = run.item(ball)
	if not item.get("physics", {}).has("strike_mass"):
		return 0.0
	return MASS_STRIKE * (float(item.physics.mass_scale) * ItemPhysics.strike_growth(item, run.card_strikes(uid)) - 1.0)

## Seeded pinfall for one roll: which racked pins fall, first direct hit first.
static func _pinfall(rng: RandomNumberGenerator, roll_index: int, rack: Array, ball: String, spin: float, plan: String, run, rules: Array = [], lane: String = "", card_mod: String = "", ghost: int = 0, head_last: bool = false, nature: float = 1.0, own_strike: float = 0.0) -> Array:
	var order: Array = rack.duplicate()
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = order[i]
		order[i] = order[j]
		order[j] = swap
	# Anchor pins are heavier: they are the last to go.
	order.sort_custom(func(a, b): return _anchor(run, a) < _anchor(run, b))
	if head_last and 1 in order:
		order.erase(1)
		order.append(1)
	if roll_index == 1:
		if rng.randf() < float(profile.pocket) and not head_last:
			order.erase(1)
			order.push_front(1)
		var anchors := 0
		for p in ALL:
			anchors += _anchor(run, p)
		var curved := Lane.is_curved(spin)
		var curve_scale: float = NEON_MODEL.oil_slick_curve_scale if "boss_rule.oil_slick" in rules else 1.0
		if lane == Lane.INLAY:
			curve_scale *= ROYAL_MODEL.inlay_curve_scale
		if lane == Lane.MIRROR:
			curve_scale *= SPECTRAL_MODEL.mirror_curve_scale
		var hook_bonus: float = BALL_STRIKE.get(ball, 0.0) * (curve_scale if ball == "ball.hook" else 1.0)
		var chance: float = float(profile.strike) + (hook_bonus if ball != "ball.hook" or curved else 0.0) + (CURVE_STRIKE * curve_scale if curved else 0.0) + ANCHOR_STRIKE * anchors + own_strike
		if "boss_rule.narrow_lane" in rules:
			chance += NEON_MODEL.narrow_lane_strike
		var mods_on: bool = not RivalRules.mods_off(rules)
		if lane == Lane.GRIT:
			var heavy: bool = ball in SALVAGE_MODEL.heavy_balls or (card_mod == "ball_mod.ballast" and mods_on)
			chance += SALVAGE_MODEL.grit_strike * (0.5 if heavy else 1.0)
		if lane == Lane.WARPED_BOARDS and not (card_mod == "ball_mod.true_rail" and mods_on):
			chance += SALVAGE_MODEL.warped_strike
		if lane == Lane.CROWNED:
			chance += ROYAL_MODEL.crowned_strike * (0.5 if ball in ROYAL_MODEL.straight_balls and not curved else 1.0)
		if lane == Lane.GHOST_LINE:
			chance += SPECTRAL_MODEL.ghost_follow * ghost
		var flux: bool = card_mod == "ball_mod.flux_coat" and mods_on # W20-8: the Flux Coat rides over both
		if lane == Lane.ROLLING_MILL and not curved and not flux: # E18-C41: Foundry's lanes and Heavy Set
			chance *= FOUNDRY_MODEL.mill_straight_scale
		if lane == Lane.SLAG_HEAP and not flux:
			chance *= FOUNDRY_MODEL.slag_curve_scale if curved else FOUNDRY_MODEL.slag_straight_scale
		if "boss_rule.heavy_set" in rules: # W20-12: any ball heavier than the House Ball (its modification and the Counterweight's rack too)
			chance *= _heavy_set_scale(_thrown_mass(run, ball, card_mod, rules, rack))
		chance *= nature # E18-C49
		if ball == "ball.hook" and curved and rng.randf() < HOOK_OVERCURVE:
			return order.slice(0, rng.randi_range(3, 6))
		if plan == "strike" and rng.randf() < chance:
			return order
		return order.slice(0, rng.randi_range(int(profile.first[0]), int(profile.first[1])))
	if plan == "leave_one" and order.size() >= 2 and rng.randf() < LEAVE_ONE:
		return order.slice(0, order.size() - 1)
	if rng.randf() < (float(profile.spare) + (0.05 if ball == "ball.hammer" else 0.0)) * nature:
		return order
	return order.slice(0, rng.randi_range(0, order.size() - 1))

static func _anchor(run, position: int) -> int:
	return 1 if run.rack[position].item_id == "pin.anchor" else 0

## E18-C49: what Nature's lanes leave of a first roll's strike odds, and what lies on the
## lane between the rolls of a second roll's spare odds (NATURE_MODEL). 1.0 elsewhere.
## E18-C52: a card's Moss Wrap (`mod`) rolls through the Thorns and the moss as on House Oil.
static func _nature_scale(lane: String, curved: bool, roll_index: int, match_frame: int, leave: Dictionary, careless: bool, mod: Dictionary = {}) -> float:
	var waxed: bool = Dictionary(mod.get("physics", {})).has("honey_reach") # Beeswax
	if roll_index == 2:
		return ((NATURE_MODEL.waxed_spare_scale if waxed else NATURE_MODEL.honey_spare_scale) if leave.has("honey") else 1.0) * (NATURE_MODEL.regrown_spare_scale if leave.has("regrown") else 1.0)
	return _nature_lane_scale(lane, curved, match_frame, careless, mod) \
		* ((NATURE_MODEL.waxed_strike_scale if waxed else NATURE_MODEL.kept_strike_scale) if leave.has("honey") else 1.0) # W21-15: honey kept from the last frame

static func _nature_lane_scale(lane: String, curved: bool, match_frame: int, careless: bool, mod: Dictionary) -> float:
	var holds: Variant = mod.get("physics")
	if holds is Dictionary and bool(holds.get({Lane.THORNS: "thorn_hold", Lane.MOSS: "moss_hold"}.get(lane, ""), false)):
		return 1.0
	match lane:
		Lane.THORNS: return NATURE_MODEL.thorns_curve_scale if curved else NATURE_MODEL.thorns_straight_scale
		Lane.WIND: return 1.0 if curved else NATURE_MODEL.wind_straight_scale
		Lane.MOSS: return 1.0 if match_frame == 1 else (NATURE_MODEL.moss_repeat_scale if careless else NATURE_MODEL.moss_moved_scale)
	return 1.0

## W20-12: what Heavy Set leaves of a ball's strike odds, by its thrown mass (FOUNDRY_MODEL).
static func _heavy_set_scale(mass: float) -> float:
	var points: Array = FOUNDRY_MODEL.heavy_set_by_mass
	if mass <= float(points[0][0]):
		return float(points[0][1])
	for i in range(1, points.size()):
		if mass <= float(points[i][0]):
			return lerpf(float(points[i - 1][1]), float(points[i][1]), (mass - float(points[i - 1][0])) / (float(points[i][0]) - float(points[i - 1][0])))
	return float(points[-1][1])

## W20-12: the thrown ball's mass against the House Ball's, as LaneWorld reports it: the
## ball's, its modification's (unless rules turn modifications off) and, for the
## Counterweight, ×(1 + per_heavy) for each standing pin heavier than Wood (all_wood when
## every one is Wood's weight).
static func _thrown_mass(run, ball: String, card_mod: String, rules: Array, rack: Array) -> float:
	var profile := ItemPhysics.ball(run.item(ball))
	var mass := float(profile.mass_scale)
	if not card_mod.is_empty() and not RivalRules.mods_off(rules):
		mass *= float(run.item(card_mod).get("physics", {}).get("mass_scale", 1.0))
	if profile.has("rack_mass"):
		var heavy := 0
		var wood := not rack.is_empty()
		for position in rack:
			var scale := float(ItemPhysics.pin(run.item(run.rack[position].item_id), run.item(String(run.rack[position].mod)) if not String(run.rack[position].mod).is_empty() else {}).mass_scale)
			heavy += 1 if scale > 1.0 + 1e-6 else 0
			wood = wood and absf(scale - 1.0) <= 1e-6
		mass *= float(profile.rack_mass.get("all_wood", 1.0)) if wood else 1.0 + float(profile.rack_mass.get("per_heavy", 0.0)) * heavy
	return mass

## W20-12: what can blast this roll: the ball's contact burst (the Spark Ball) and the
## racked pins that burst as they fall (the Fuse Pin).
## A played frame as the lab builds it: the rivals' rules on the loadout and the context,
## and (W20-14) the effects of the ball modifications the thrown cards wear.
static func _played_frame(run, rules: Array, catalogue: Dictionary, reports: Array, mods: Dictionary, context: Dictionary, asleep: int = 0, years: Dictionary = {}) -> Dictionary:
	var extras := {}
	for roll in mods:
		if not String(mods[roll]).is_empty() and RivalRules.mod_plays(rules, run.item(mods[roll])):
			extras[roll] = [mods[roll]]
	var loadout: Dictionary = RivalRules.frame_loadout(rules, run.loadout(), run.item)
	if asleep > 0: # E18-C49: Hibernation
		loadout["charm_asleep"] = range(loadout.charms.size()).map(func(i): return i == asleep - 1)
	if not years.is_empty(): # E18-C50
		loadout["roll_years"] = years
	return Builder.build(loadout, catalogue, reports, extras, RivalRules.frame_context(rules, context))

## E18-C50: what the working Charms do between the rolls and to honey, as the lab reads it.
static func _nature_charms(run, rules: Array, asleep: int) -> Dictionary:
	return Regrowth.charms(range(run.charms.size()).filter(func(i): return i != asleep - 1 and not (i == 0 and RivalRules.frozen(rules))).map(func(i): return run.item(run.charms[i].item_id)))

static func _bursts(run, ball: String, fallen: Array) -> Dictionary:
	return {"contact": ItemPhysics.ball(run.item(ball)).has("contact_burst"),
		"pins": fallen.filter(func(p): return ItemPhysics.pin(run.item(run.rack[p].item_id)).has("burst"))}

static func _report(roll_index: int, fallen: Array, racked: Array, ball: String, spin: float, rng: RandomNumberGenerator, rules: Array = [], mass: float = 1.0, bursts: Dictionary = {}) -> Dictionary:
	var id := "sim-%d-%d" % [roll_index, fallen.size()]
	var knockdowns: Array = []
	var direct := 1
	if MEASURED_HITS and bool(bursts.get("contact", false)):
		direct = int(FOUNDRY_MODEL.spark_direct) + (1 if rng.randf() < float(FOUNDRY_MODEL.spark_second) else 0)
	elif MEASURED_HITS and "boss_rule.blast_doors" not in rules:
		direct = int(FOUNDRY_MODEL.direct) + (1 if rng.randf() < float(FOUNDRY_MODEL.direct_third) else 0)
	elif "boss_rule.blast_doors" in rules: # E18-C41: the ball's own hits, as measured
		direct = int(FOUNDRY_MODEL.blast_direct) + (1 if rng.randf() < float(FOUNDRY_MODEL.blast_third) else 0)
	for i in fallen.size():
		knockdowns.append({"position": fallen[i], "sequence": i + 1, "tick": 100 + i, "cause": "ball" if i < direct else "pin",
			"source_position": 0 if i < direct else fallen[0], "chain_depth": 1 if i < direct else 2, "reason": "tilt"})
	# W20-12: the roll's blasts take pins the ball did not hit itself (FOUNDRY_MODEL).
	var blasts: Array = []
	var sources: Array = ([["contact", int(fallen[0]), FOUNDRY_MODEL.spark_moves]] if bool(bursts.get("contact", false)) and fallen.size() > direct else []) \
		+ fallen.filter(func(p): return p in bursts.get("pins", [])).map(func(p): return ["fall", int(p), FOUNDRY_MODEL.fuse_moves])
	for source in sources: # the Spark's burst at the pin it met first; a Fuse Pin's where it fell
		var moves := rng.randi_range(int(source[2][0]), int(source[2][1]))
		var moved: Array = []
		for entry in knockdowns:
			if moved.size() >= moves: break
			if entry.cause != "pin" or entry.has("blast") or int(entry.position) == int(source[1]): continue
			entry.cause = "blast"
			entry.source_position = int(source[1])
			entry.chain_depth = 1
			entry["blast"] = blasts.size() + 1
			moved.append(int(entry.position))
		blasts.append({"kind": source[0], "source_position": int(source[1]), "moved": moved})
	var accuracy: String = profile.grades[rng.randi_range(0, profile.grades.size() - 1)]
	if "boss_rule.strobe" in rules: # one step worse under Strobe
		accuracy = GRADE_ORDER[maxi(GRADE_ORDER.find(accuracy) - 1, 0)]
	var out := {"launch": {"schema_version": 1, "launch_id": id, "ball_id": ball, "roll_index": roll_index, "start_x": 0.0, "direction_x": 0.0,
			"direction_forward": 1.0, "power": 0.5, "spin": spin, "target_x": 0.11, "ring_radius": 0.3},
		"roll_result": {"schema_version": 1, "launch_id": id, "ball_id": ball, "roll_index": roll_index, "fallen_positions": fallen, "accuracy": accuracy},
		"knockdown_log": {"schema_version": 1, "launch_id": id, "ball_id": ball, "roll_index": roll_index, "knockdowns": knockdowns, "mass": mass,
			"standing": racked.filter(func(p): return p not in fallen), "gutter": false, "voided_positions": [], "target_crossed": true,
			"target_offset": 0.05, "settle": "settled", "ticks": 500}}
	if not blasts.is_empty(): # the contract wants a roll's blasts listed only when it had any
		out.knockdown_log["blasts"] = blasts
	return out

## Buys towards the build: wanted Charms (into free slots), wanted pins (onto their
## preferred Wood spots), then one reroll if nothing wanted was on offer. Charms are
## kept with additions before multipliers.
static func _shop(name: String, strategy: Dictionary, run, shop, policy: RandomNumberGenerator, stats: Dictionary) -> void:
	for attempt in 2:
		var bought := false
		var progress := true
		while progress:
			progress = false
			var indices: Array = range(shop.offers.size())
			if strategy.has("theme"): # W19-12a: the League's own items first
				indices.sort_custom(func(a, b): return int(shop.offers[a].item_id in strategy.theme) > int(shop.offers[b].item_id in strategy.theme))
			for index in indices:
				var offer: Dictionary = shop.offers[index]
				if offer.item_id.is_empty() or offer.sold or offer.price > run.money:
					continue
				var target := _target(strategy, run, offer.item_id, policy)
				if target.is_empty() or not shop.buy(index, target, run).is_empty():
					continue
				stats.bought[offer.item_id] = int(stats.bought.get(offer.item_id, 0)) + 1
				bought = true
				progress = true
		if strategy.get("random", false) or strategy.has("theme") or bought or run.money < shop.reroll_cost(run) + (BUILD_REROLL_FLOOR if committed(name, strategy) else 4):
			break
		shop.reroll(run)
	_order_charms(run)

static func _target(strategy: Dictionary, run, item_id: String, policy: RandomNumberGenerator) -> String:
	var options: Array = run.placements(item_id)
	if options.is_empty():
		return ""
	var category: String = run.item(item_id).category
	if item_id in strategy.get("theme", []):
		# W19-12a: a theme build takes any of its League's items it has room for
		for o in options:
			if category == "pin" and String(o.target).begins_with("rack:") and run.rack[int(String(o.target).trim_prefix("rack:"))].item_id == "pin.wood":
				return o.target
			if category != "pin" and o.replaces.is_empty():
				return o.target
		return ""
	if strategy.get("random", false):
		var free: Array = options.filter(func(o): return o.replaces.is_empty())
		return "" if free.is_empty() or policy.randf() < 0.5 else free[policy.randi_range(0, free.size() - 1)].target
	if category == "ball": # W19-12b (owner, 2026-12-16): a build buys its own balls too, to the copy limit,
		# but only one it prefers to every ball its deck holds: a lesser ball would only crowd its
		# best out of the hand (a 4-card hand; buying the kit's second choices cost spectral_echo a match).
		for order in [strategy.balls, strategy.get("roll2_balls", [])]:
			var rank: int = order.find(item_id)
			if item_id == "ball.house" or rank < 0:
				continue
			if run.cards.values().any(func(entry): return order.find(entry.item_id) in range(0, rank)):
				continue
			for o in options:
				if o.replaces.is_empty():
					return o.target
		return ""
	if category == "charm":
		if item_id not in strategy.charms:
			return ""
		if options.any(func(o): return o.target == "charm:new"):
			return "charm:new"
		for o in options: # W19-12b: a full row gives up a Charm that is not the build's
			if not String(o.replaces).is_empty() and run.entry_at(o.replaces).item_id not in strategy.charms:
				return o.target
		return ""
	if category == "ball_mod" and item_id in strategy.get("ball_mods", []): # W20-12: on the build's best ball without one
		var hosts: Array = options.map(func(o): return o.target).filter(func(ref): return run.entry_at(ref).item_id in strategy.balls)
		hosts.sort_custom(func(a, b): return strategy.balls.find(run.entry_at(a).item_id) < strategy.balls.find(run.entry_at(b).item_id))
		return "" if hosts.is_empty() else hosts[0]
	if category == "pin_mod" and strategy.get("mods", {}).has(item_id):
		for spot in strategy.mods[item_id]:
			for o in options:
				if o.target == "rack:%d" % spot and o.replaces.is_empty() and String(run.rack[spot].mod).is_empty():
					return o.target
		return ""
	if category == "pin" and strategy.pins.has(item_id):
		for spot in strategy.pins[item_id]:
			if strategy.pins.has(run.rack[spot].item_id): # W19-12b: any pin but the build's gives way
				continue
			for o in options:
				if o.target == "rack:%d" % spot:
					return o.target
	return ""

## W19-12b (G15): a named build is a committed player, not a purist. Until W19-12b it
## bought only its own short list and rerolled for it ($7–15 of items a run against the
## smart buyer's $65–89), so no build won a title in any League. Now it buys its own
## items first (a build Charm or pin may displace one that is not the build's), then
## spends what is left as the smart buyer would, never displacing the build's items and
## without a further reroll. The shared house_only and random_buyer stay as they were.
## A committed build rerolls for its items only with this much more than the reroll in hand.
static var BUILD_REROLL_FLOOR := 15 # the interest cap: below it a reroll costs interest too

static func committed(name: String, strategy: Dictionary) -> bool:
	return name != "house_only" and not strategy.get("smart", false) and not strategy.get("random", false)

static func build_items(strategy: Dictionary) -> Array:
	return strategy.get("charms", []) + strategy.get("pins", {}).keys() + strategy.get("mods", {}).keys() + strategy.get("ball_mods", []) + strategy.get("theme", [])

## Additions (+Value, +Mult) before multipliers, as the design's 3360 vs 2800 shows.
static func _order_charms(run) -> void:
	for pass_number in run.charms.size():
		for slot in range(2, run.charms.size() + 1):
			if _multiplies(run, slot - 2) and not _multiplies(run, slot - 1):
				run.move_charm_left(slot)
	# E22-L03: a copy Charm goes leftmost, copying the Charm beside it.
	for pass_number in run.charms.size():
		for slot in range(2, run.charms.size() + 1):
			if run.charms[slot - 1].item_id == "charm.carbon_copy":
				run.move_charm_left(slot)

static func _multiplies(run, index: int) -> bool:
	return run.item(run.charms[index].item_id).effects.any(func(e): return e.op == "multiply_mult")

## E24a: the smart buyer. Every offer is tried in each place it can go and valued by
## what it adds to a real frame (FrameBuilder and the resolver): a strike, and a frame
## of eight then one more, weighted by the profile's strike rate. It buys the best gain
## per dollar while any gain is left, rerolls up to twice when nothing helped, and
## keeps the Charm row with additions before multipliers. Money effects are valued at
## SMART_DOLLAR points per dollar of the current Division's targets. It buys no ball
## cards or upgrades: that is a gap a thinking player does not have.
const SMART := {"smart": true, "pins": {}, "charms": [], "balls": ["ball.hammer", "ball.house"], "spin": false, "plan": "strike"}
## The same buyer, but it never spends below the interest cap ($15 held): the design's
## "does capped interest make saving dominant?" check.
const SAVER := {"smart": true, "reserve": 15, "pins": {}, "charms": [], "balls": ["ball.hammer", "ball.house"], "spin": false, "plan": "strike"}

## W19-12b (owner, 2026-12-15: "Go ahead with boss preparation first"): the game shows
## the Division's boss and its rule before every shop (`upcoming()`), and a thinking
## player buys for it. Until W19-12b no simulated player did, and the bosses that
## counter a style (Royal's Mult Cap, House's House Pins, Spectral's Fading) were walls
## for every player. An offer is now valued PREP_WEIGHT under the boss's rules and the
## rest under ordinary play, through the real rule code (RivalRules: the plain rack,
## the Mult cap, Fading's first roll, Clean Sweep's open frame, Frugal House's
## payouts). Only the shop prepares: how a player throws under a rule (say, a lighter
## first roll under Fading) would need pinfall the model does not have.
## W19-12b: a returning player (`--returning`): a Career that has cleared the League's
## rivals before, its champion aside, so their rewards are in the shop; no title's
## rewards and no mastery items. Royal and Spectral open only to a Career with two and
## three titles, and every attempt clears the first rivals, so no one plays them fresh.
static var RETURNING := false

static func returning_gates(divisions: Array) -> Array:
	var gates := []
	for division in divisions:
		for rival in division.get("rivals", []):
			var id := String(rival.id)
			if not id.ends_with("_champion") and "gate.%s_cleared" % id.trim_prefix("rival.") not in gates:
				gates.append("gate.%s_cleared" % id.trim_prefix("rival."))
	return gates

## W19-12b: the first seed played (`--first-seed=`); tuning probes confirm on seeds the
## tuning did not see. `balance` and `slice` always start at 1.
static var FIRST_SEED := 1
static var PREP_WEIGHT := 0.5

## The previewed boss's rules ([] when nothing follows).
static func boss_rules(coming: Dictionary) -> Array:
	var rival: Dictionary = coming.get("boss_rival", {})
	if rival.is_empty():
		return []
	return [String(rival.get("rule", ""))] + rival.get("extra_rules", [])

## A fixed illustrative deal per collection. The offer and the current build
## see the same four cards, without reading the actual player's next draw.
## Playing the opener discards its copy before the cleanup ball is picked.
static func _deal(run, strategy: Dictionary, rules: Array) -> Dictionary:
	if strategy.is_empty(): return {}
	var deck = Deck.create_with(run.deck_cards(), 1)
	deck.start_frame()
	var chooser := RandomNumberGenerator.new()
	var opener := _pick_ball(strategy, deck, chooser, rules)
	if not opener.uid.is_empty(): deck.play(opener.uid, 1)
	var cleanup := _pick_ball(strategy, deck, chooser, rules, 2)
	return {"first": opener.item_id, "second": cleanup.item_id, "head_last": strategy.get("head_last", false),
		"spin": strategy.spin and not RivalRules.spin_disabled(rules), "leave": strategy.plan == "leave_one"}

## Before a frozen match, try each Charm as the leftmost. Score the full row
## (including copies and growth) under the exact rules. Only move on a gain.
static func _shield_charms(run, catalogue: Dictionary, strategy: Dictionary, rules: Array) -> bool:
	if not RivalRules.frozen(rules) or run.charms.size() < 2: return false
	var deal := _deal(run, strategy, rules)
	var best := -INF
	var winner := 0
	for i in run.charms.size():
		var trial: Dictionary = run.loadout()
		trial.charms.push_front(trial.charms.pop_at(i))
		trial.charm_growth.push_front(trial.charm_growth.pop_at(i))
		var value := _frame_value(run, trial, catalogue, rules, deal)
		if value > best:
			best = value
			winner = i
	return winner > 0 and run.move_charm(winner + 1, 1).is_empty()

static func _prepared_value(run, loadout: Dictionary, catalogue: Dictionary, prep: Array, normal: Dictionary = {}, boss: Dictionary = {}) -> float:
	if prep.is_empty() or PREP_WEIGHT <= 0.0:
		return _frame_value(run, loadout, catalogue, [], normal)
	return (1.0 - PREP_WEIGHT) * _frame_value(run, loadout, catalogue, [], normal) + PREP_WEIGHT * _frame_value(run, loadout, catalogue, prep, boss)

static var _valued := {} # one run's rack and Charms already weighed -> their value

## What a rack and its Charms are worth a frame. The same ones come up again and again in a
## shop (the base before each purchase, an offer still there after another is bought), and
## their value never changes within a run, so each is worked out once (W21-15: Nature's
## smart buyer weighs four seasons, and ran past CI's hour).
static func _frame_value(run, loadout: Dictionary, catalogue: Dictionary, rules: Array = [], deal: Dictionary = {}) -> float:
	var key := var_to_str([loadout, rules, deal])
	if not _valued.has(key): _valued[key] = _weigh_frame(run, loadout, catalogue, rules, deal)
	return _valued[key]

static func _weigh_frame(run, loadout: Dictionary, catalogue: Dictionary, rules: Array, deal: Dictionary) -> float:
	var total := 0.0
	var plays := [[ALL, []], [[1, 2, 3, 4, 5, 6, 7, 8], [9]]]
	var weights := [float(profile.strike), 1.0 - float(profile.strike)]
	var ball := "ball.hammer" if RivalRules.ball_allowed(rules, "ball.hammer") else "ball.house"
	var cleanup := ball
	var spin := 0.0
	if not deal.is_empty():
		ball = deal.first
		cleanup = deal.second
		spin = 0.6 if deal.spin else 0.0
		# Value representative strikes, opens and spares. As in _attempt,
		# only plan a leave when Lone Survivor can pay. These weights are
		# shopping heuristics, not changes to the sampled pinfall distribution.
		var leave: bool = deal.leave and "charm.lone_survivor" in loadout.charms and RivalRules.bank(rules, {"score": 1, "category": "open"}).score > 0
		var strike := 0.0 if leave else float(profile.strike)
		var spare := (1.0 - strike) * float(profile.spare) * ((1.0 - LEAVE_ONE) if leave else 1.0)
		plays.append([plays[1][0], [9, 10]])
		weights = [strike, 1.0 - strike - spare, spare]
		if deal.head_last:
			plays = [[[2, 3, 4, 5, 6, 7, 8, 9, 10, 1], []], [[2, 3, 4, 5, 6, 7, 8, 9], [10]], [[2, 3, 4, 5, 6, 7, 8, 9], [10, 1]]]
	if RivalRules.single_roll(rules):
		plays = [plays[0], [plays[1][0], []]]
		weights = [float(profile.strike), 1.0 - float(profile.strike)]
	var context := {"match_frame": 1}
	if not rules.is_empty():
		loadout = RivalRules.frame_loadout(rules, loadout, run.item)
		context = RivalRules.frame_context(rules, {"match_frame": 1, "rival_rules": rules.duplicate()})
	# W19-12b: FrameBuilder finds each item by scanning the catalogue; valuing offers
	# builds thousands of frames a run, so it gets a catalogue of just this frame's items.
	var ids := {ball: true}
	ids[cleanup] = true
	for id in loadout.pins.values() + loadout.get("pin_mods", {}).values() + loadout.charms:
		ids[id] = true
	catalogue = {"items": ids.keys().map(func(id): return run.item(id)).filter(func(entry): return not entry.is_empty())}
	# W21-15: an item that asks for the season, for luck or for a count of falls is weighed
	# over four frames that meet each once; any other in one, as before.
	var turns := 1
	for item in catalogue.items:
		if _turns(item): turns = Seasons.ORDER.size()
	var clovers: Array = loadout.pins.keys().filter(func(p): return run.item(loadout.pins[p]).effects.any(func(e): return e.get("condition", {}).has("chance")))
	var cicadas: Array = loadout.pins.keys().filter(func(p): return run.item(loadout.pins[p]).effects.any(func(e): return e.get("condition", {}).has("nth_fall")))
	var keepers := Regrowth.charms(loadout.charms.map(func(id): return run.item(id)))
	var harvest := 0.0
	# A frame no item can tell from one already weighed (a season none asks for, a draw that
	# pays or misses alike) is worth the same: it is not weighed again.
	var asked := {}
	var stores: bool = catalogue.items.any(func(i): return i.get("effects", []).any(func(e): return e.op == "bank_share"))
	var seen := {}
	if turns > 1:
		for item in catalogue.items:
			for e in item.get("effects", []):
				for season in e.get("condition", {}).get("season", []): asked[season] = true
	for turn in turns:
		var before := total
		var alike := []
		if turns > 1:
			alike = [Seasons.ORDER[turn] if asked.has(Seasons.ORDER[turn]) else "", int(harvest) if stores else 0, turn if not cicadas.is_empty() else 0,
				clovers.map(func(p): return [(int(p) + turn) % 4, (int(p) + turn + 2) % 4].map(func(d): return run.item(loadout.pins[p]).effects.map(func(e): return 25 * d < int(e.get("condition", {}).get("chance", 0)))))]
			if seen.has(alike):
				total += seen[alike] / turns
				if Seasons.ORDER[turn] == "autumn": harvest = (total - before) * turns
				continue
			context["season"] = Seasons.ORDER[turn]
			context["harvest"] = int(harvest)
			if not cicadas.is_empty(): loadout = loadout.merged({"pin_growth": loadout.pin_growth.duplicate()}, true)
			for p in clovers: context.get_or_add("luck", {})[int(p)] = [25 * ((int(p) + turn) % 4), 25 * ((int(p) + turn + 2) % 4)]
			for p in cicadas: loadout.pin_growth[p] = turn
		var value := _turn_value(run, loadout, catalogue, rules, context, plays, weights, ball, cleanup, spin, keepers.regrow)
		if value < 0.0: return -1.0
		seen[alike] = value
		total += value / turns
		if turns > 1 and Seasons.ORDER[turn] == "autumn": harvest = (total - before) * turns
	return total

## Whether what an item pays changes from frame to frame by itself.
static func _turns(item: Dictionary) -> bool:
	return bool(item.get("evergreen", false)) or item.get("effects", []).any(func(e):
		return ["season", "chance", "nth_fall"].any(func(k): return Dictionary(e.get("condition", {})).has(k)))

static func _turn_value(run, loadout: Dictionary, catalogue: Dictionary, rules: Array, base: Dictionary, plays: Array, weights: Array, ball: String, cleanup: String, spin: float, regrow: int) -> float:
	var total := 0.0
	# CI #805 (2026-12-10): each valuation drew its accuracy grade from a new, randomly
	# seeded generator, so the same seed bought differently from one run to the next
	# (Neon novice smart D1: 0.50, then 0.435, on one commit). A fixed seed per play.
	for i in plays.size():
		var valuing := RandomNumberGenerator.new()
		valuing.seed = hash(["valuation", i])
		var reports: Array = [_report(1, plays[i][0], ALL, ball, spin, valuing, rules)]
		var context := base
		if not plays[i][1].is_empty():
			# W21-15: what grows back or turns sticky between the rolls; a regrown pin falls again.
			var more: Dictionary = RivalRules.between_rolls(rules)
			more["charm_regrow"] = regrow
			var leave := Regrowth.between(loadout, run.item, reports[0], more, func(n): return valuing.randi_range(0, n - 1))
			var back: Array = leave.get("regrown", [])
			for key in ["honey", "regrown"]:
				if leave.has(key): context = context.merged({key: leave[key]}, true)
			reports.append(_report(2, plays[i][1] + back, ALL.filter(func(p): return p not in plays[i][0]) + back, cleanup, spin, valuing, rules))
		Rules.trusted = true # these reports are the ones every played frame checks
		var built := Builder.build(loadout, catalogue, reports, {}, context)
		if not built.ok:
			Rules.trusted = false
			return -1.0
		var result := Rules.resolve(built.frame)
		Rules.trusted = false
		var score := float(result.score)
		var money := 0
		var effects: Array = result.get("future_effects", [])
		if not rules.is_empty():
			score = float(RivalRules.bank(rules, result).score)
			effects = RivalRules.paid(rules, result).result.get("future_effects", [])
		for e in effects:
			if e.op == "payout": money += int(e.amount)
		total += weights[i] * (score + money * SMART_DOLLAR)
	return total

const SMART_DOLLAR := 40.0

## The loadout as it would be with item_id placed at target.
static func _with(run, item_id: String, target: String) -> Dictionary:
	var loadout: Dictionary = run.loadout().duplicate(true)
	var parts := target.split(":")
	var category: String = run.item(item_id).category
	match parts[0]:
		"charm":
			if parts[1] == "new": loadout.charms.append(item_id)
			else: loadout.charms[int(parts[1]) - 1] = item_id
		"rack":
			if category == "pin_mod": loadout.pin_mods[int(parts[1])] = item_id
			else: loadout.pins[int(parts[1])] = item_id
		_:
			return {}
	return loadout

## protect (W19-12b): items it never displaces; attempts: 1 for no reroll; prep: the
## previewed boss's rules, which it prepares for (`_prepared_value`).
static func _smart_shop(run, shop, catalogue: Dictionary, stats: Dictionary, reserve: int = 0, protect: Array = [], attempts: int = 3, prep: Array = [], forecast: Dictionary = {}) -> void:
	var normal := _deal(run, forecast, [])
	var boss := _deal(run, forecast, prep)
	_smelt(run, shop, catalogue, stats, prep, normal, boss)
	for attempt in attempts:
		var bought := false
		var progress := true
		var first := true # offers are counted once per visit
		while progress:
			progress = false
			var base := _prepared_value(run, run.loadout(), catalogue, prep, normal, boss)
			var best := {}
			for index in shop.offers.size():
				var offer: Dictionary = shop.offers[index]
				if offer.item_id.is_empty() or offer.sold:
					continue
				if run.item(offer.item_id).category not in ["charm", "pin", "pin_mod"]:
					continue
				var seen: Array = stats.offers.get(offer.item_id, [0, 0, 0.0, 0])
				if first: seen[0] += 1
				if offer.price > run.money - reserve:
					if first: seen[3] += 1 # offered but unaffordable
					stats.offers[offer.item_id] = seen
					continue
				var item_best := 0.0
				for option in run.placements(offer.item_id):
					if not protect.is_empty() and _displaces(run, offer.item_id, option, protect):
						continue
					var loadout := _with(run, offer.item_id, option.target)
					if loadout.is_empty():
						continue
					var gain := _prepared_value(run, loadout, catalogue, prep, normal, boss) - base
					var per_dollar := gain / maxf(1.0, float(offer.price) - float(option.get("sale", 0)))
					item_best = maxf(item_best, per_dollar / maxf(base, 1.0))
					if gain > base * 0.03 and (best.is_empty() or per_dollar > best.per_dollar):
						best = {"index": index, "target": option.target, "per_dollar": per_dollar}
				if first: seen[2] += item_best
				stats.offers[offer.item_id] = seen
			first = false
			if not best.is_empty() and shop.buy(best.index, best.target, run).is_empty():
				var id: String = shop.offers[best.index].item_id
				stats.offers[id][1] += 1
				stats.bought[id] = int(stats.bought.get(id, 0)) + 1
				bought = true
				progress = true
				_order_charms(run)
		if bought or attempt >= attempts - 1 or run.money - reserve < shop.reroll_cost(run) + 4:
			if not bought:
				_cast(run, shop, catalogue, stats, reserve, protect, prep, normal, boss)
			break
		shop.reroll(run)
	_order_charms(run)

## W20-9 (G17): the workshop item from the full catalogue (a pending Foundry item is not
## in a live League's set until W20-12).
static var _workshop_items := {}
static func _workshop_item(item_id: String) -> Dictionary:
	if _workshop_items.is_empty():
		for item in Contracts.read_json("res://content/catalogue.json").items:
			if String(item.category) == "shop_upgrade":
				_workshop_items[item.id] = item
	return _workshop_items.get(item_id, {})

## A committed player's buy: the upgrade at its price, at the first visit it can be
## afforded, before anything else (`free`, a probe: given at the first visit, so the
## tool's worth can be told from its price's).
static var UPGRADE_PRICE := -1 # --upgrade-price=N (probes): the upgrade at N instead of its price
static func _buy_upgrade(run, item_id: String, stats: Dictionary, free := false) -> void:
	if Upgrades.owned(run, Upgrades.kind(item_id)):
		return
	var price := 0 if free else (UPGRADE_PRICE if UPGRADE_PRICE >= 0 else int(run.item(item_id).get("purchase_price", 0)))
	if (price <= 0 and not free) or run.money < price or (price > 0 and not run.pay(price, "purchase", item_id).is_empty()):
		return
	run.place(item_id, price, "upgrade:new")
	stats.bought[item_id] = int(stats.bought.get(item_id, 0)) + 1
	stats.workshop["bought"] = int(stats.workshop.get("bought", 0)) + 1

## The Pattern Shop, as the smart buyer would use it: when the shelf (rerolled as the
## buyer would) has nothing worth buying, the copy of an owned pin or pin modification
## worth most per dollar at its cast price, if it adds CAST_GAIN of the frame.
const CAST_GAIN := 0.05
static func _cast(run, shop, catalogue: Dictionary, stats: Dictionary, reserve: int, protect: Array, prep: Array, normal: Dictionary, boss: Dictionary) -> void:
	var base := _prepared_value(run, run.loadout(), catalogue, prep, normal, boss)
	var copy := _cast_choice(run, shop, catalogue, reserve, protect, prep, normal, boss, base)
	if not copy.is_empty() and shop.cast(copy.item_id, copy.target, run).is_empty():
		stats.workshop["cast"] = int(stats.workshop.get("cast", 0)) + 1
		stats.bought[copy.item_id] = int(stats.bought.get(copy.item_id, 0)) + 1
static func _cast_choice(run, shop, catalogue: Dictionary, reserve: int, protect: Array, prep: Array, normal: Dictionary, boss: Dictionary, base: float) -> Dictionary:
	var best := {}
	for item_id in shop.castable(run):
		if run.item(item_id).category not in ["pin", "pin_mod"]:
			continue
		var price: int = shop.cast_price(item_id, run)
		if price > run.money - reserve:
			continue
		for option in run.placements(item_id):
			if not protect.is_empty() and _displaces(run, item_id, option, protect):
				continue
			var loadout := _with(run, item_id, option.target)
			if loadout.is_empty():
				continue
			var gain := _prepared_value(run, loadout, catalogue, prep, normal, boss) - base
			var per_dollar := gain / maxf(1.0, float(price) - float(option.get("sale", 0)))
			if gain > base * CAST_GAIN and (best.is_empty() or per_dollar > best.per_dollar):
				best = {"item_id": item_id, "target": option.target, "per_dollar": per_dollar}
	return best

## The Smelter, as the smart buyer would use it, once a visit: of the Charms, pins and
## pin modifications it can melt, the SMELT_TRIES whose loss costs least are weighed
## against the pour's mean value (over up to SMELT_SAMPLE of the pool, by pool weight);
## the best melts if it adds SMELT_GAIN of the frame.
const SMELT_TRIES := 4
const SMELT_SAMPLE := 8
const SMELT_GAIN := 0.03
static func _smelt(run, shop, catalogue: Dictionary, stats: Dictionary, prep: Array, normal: Dictionary, boss: Dictionary) -> void:
	var among: Array = shop.meltable(run).filter(func(ref): return run.item(Shop.held(ref, run)).category in ["charm", "pin", "pin_mod"])
	if among.is_empty():
		return
	var base := _prepared_value(run, run.loadout(), catalogue, prep, normal, boss)
	var kept := {}
	for ref in among:
		var without = RunInventory.from_dict(run.to_dict(), catalogue)
		without.melt(ref)
		kept[ref] = _prepared_value(without, without.loadout(), catalogue, prep, normal, boss)
	among.sort_custom(func(a, b): return kept[a] > kept[b] or (kept[a] == kept[b] and a < b))
	var best := {}
	for ref in among.slice(0, SMELT_TRIES):
		var pool: Array = shop.smelt_pool(run, ref)
		pool.sort_custom(func(a, b): return shop.pool_weight(a) > shop.pool_weight(b) or (shop.pool_weight(a) == shop.pool_weight(b) and String(a.id) < String(b.id)))
		var total := 0.0
		var weight := 0.0
		for item in pool.slice(0, SMELT_SAMPLE):
			var after = RunInventory.from_dict(run.to_dict(), catalogue)
			after.melt(ref)
			if not after.put(item.id, ref).is_empty():
				continue
			var w := float(shop.pool_weight(item))
			total += w * _prepared_value(after, after.loadout(), catalogue, prep, normal, boss)
			weight += w
		if weight <= 0.0:
			continue
		var gain := total / weight - base
		if gain > base * SMELT_GAIN and (best.is_empty() or gain > best.gain):
			best = {"ref": ref, "gain": gain}
	if best.is_empty():
		return
	var poured: Dictionary = shop.smelt(best.ref, run)
	if poured.errors.is_empty():
		stats.workshop["smelt"] = int(stats.workshop.get("smelt", 0)) + 1
		stats.bought[poured.item_id] = int(stats.bought.get(poured.item_id, 0)) + 1
		_order_charms(run)

## Whether placing item_id by option would sell, move or cover one of `protect`.
static func _displaces(run, item_id: String, option: Dictionary, protect: Array) -> bool:
	if not String(option.replaces).is_empty() and run.entry_at(option.replaces) != null and run.entry_at(option.replaces).item_id in protect:
		return true
	var target := String(option.target)
	if target.begins_with("rack:"):
		var spot: Dictionary = run.rack[int(target.get_slice(":", 1))]
		if run.item(item_id).category == "pin_mod":
			return String(spot.mod) in protect
		return spot.item_id in protect or String(spot.mod) in protect
	return false

static func _boss_table(bosses: Dictionary) -> Dictionary:
	var out := {}
	for key in bosses:
		var row: Array = bosses[key]
		out[key] = [int(row[0]), snappedf(float(row[1]) / maxf(1.0, float(row[0])), 0.001), snappedf(float(row[2]) / maxf(1.0, float(row[0])), 0.001)]
	return out

static func _offer_table(offers: Dictionary) -> Dictionary:
	var out := {}
	for id in offers:
		var o: Array = offers[id]
		var priced: int = maxi(1, int(o[0]) - int(o[3]))
		out[id] = [int(o[0]), int(o[1]), snappedf(float(o[2]) / priced, 0.0001), int(o[3])]
	return out

static func _sorted_counts(counts: Dictionary, runs: int) -> Dictionary:
	var keys: Array = counts.keys()
	keys.sort_custom(func(a, b): return counts[a] > counts[b])
	var out := {}
	for k in keys:
		out[k] = snappedf(float(counts[k]) / runs, 0.001)
	return out

static func _per_run(counts: Dictionary, runs: int) -> Dictionary:
	var out := {}
	for k in counts:
		out[k] = snappedf(float(counts[k]) / runs, 0.01)
	return out

static func _means(lists: Dictionary) -> Dictionary:
	var keys: Array = lists.keys()
	keys.sort()
	var out := {}
	for k in keys:
		out[k] = snappedf(_mean(lists[k]), 1.0)
	return out

static func _mean(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for v in values:
		total += float(v)
	return total / values.size()
