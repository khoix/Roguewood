extends RefCounted
## Per-item physics profiles (E13, ADR 008): the catalogue's optional `physics`
## block turned into what one roll's LaneWorld needs. Balls scale mass and the side
## spin a charged throw produces; pins scale mass and set their restitution. An item
## without a block keeps the House/Wood values exactly, so lab and fixture rolls
## (and the physics digest) are unchanged. Pure data: no scene access.
const Lane = preload("res://src/simulation/lane_spec.gd")
const BALL_DEFAULT := {"mass_scale": 1.0, "spin_response": 1.0}
const PIN_DEFAULT := {"mass_scale": 1.0, "bounce": Lane.PIN_BOUNCE}
const BALL_KEYS := ["speed_scale", "rack_mass", "contact_burst", "split"]

## W20-6 (E18-C43) adds, each only when the item has it (so every other profile is
## unchanged): a ball's `speed_scale` (its roll's speed, the Cannonball's slower roll),
## `rack_mass` (its mass follows the rack at the launch: ×(1 + per_heavy) for each
## standing pin heavier than Wood, all_wood on a rack of nothing but Wood; the
## Counterweight), `contact_burst` (a blast at the first pin the ball meets; the Spark
## Ball) and `split` (it splits in two at a distance down the lane; the Splitter Ball).
static func ball(item: Dictionary) -> Dictionary:
	var physics: Dictionary = item.get("physics", {})
	var out := {"mass_scale": float(physics.get("mass_scale", 1.0)), "spin_response": float(physics.get("spin_response", 1.0))}
	for key in BALL_KEYS:
		if physics.has(key):
			out[key] = physics[key].duplicate() if physics[key] is Dictionary else float(physics[key])
	return out

## A pin's profile. W20-6 (E18-C43): its modification's `mass_scale` (Lead Weight)
## multiplies the pin's own, and a pin's `burst` (the Fuse Pin) is a blast at it when it
## falls.
static func pin(item: Dictionary, mod_item: Dictionary = {}) -> Dictionary:
	var physics: Dictionary = item.get("physics", {})
	var out := {"mass_scale": float(physics.get("mass_scale", 1.0)), "bounce": float(physics.get("bounce", Lane.PIN_BOUNCE))}
	if mod_item.get("physics", {}).has("mass_scale"):
		out.mass_scale = float(out.mass_scale) * float(mod_item.physics.mass_scale)
	if bool(physics.get("phantom", false)): # E18-C35: the ball passes through it
		out["phantom"] = true
	if physics.has("burst"):
		out["burst"] = physics.burst.duplicate()
	return out

## E18-C14: what the thrown card brings to its own roll, for LaneWorld.rules.
## - a ball with `oil_hold` meets every lane as House Oil;
## - a ball modification with `gutter_rebound` gives the roll one rebound off the
##   gutter edge, unless the frame has used it (`rebound_used`);
## - a ball modification's `spin_response` scales the hook the charge produces;
## - E18-C17: so does a tactical card's played with the throw (Hook Shot), on top.
## - E18-C35: phasing (`phase_first`, from the ball, its modification or the tactical
##   card, on every roll or on its `phase_roll` alone): the ball passes through the
##   first pin it meets; a tactical card's `oil_hold` (Still Air) plays its throw on
##   House Oil. roll_index is the roll being thrown (1 or 2).
## - W19-9a: a tactical card's `float` (Apparition): the ball floats over the lane, so
##   it meets it as House Oil with no lane condition (oil_hold) and runs straight
##   (`float`: LaneWorld gives it no side spin).
## - E18-C50: `strikes`, those the thrown card has bowled, for a ball that grows by them.
## An empty result changes nothing.
static func roll_rules(ball_item: Dictionary, mod_item: Dictionary = {}, rebound_used: bool = false, tactic_item: Dictionary = {}, roll_index: int = 1, strikes: int = 0) -> Dictionary:
	var out := {}
	if bool(ball_item.get("physics", {}).get("oil_hold", false)) or bool(tactic_item.get("physics", {}).get("oil_hold", false)):
		out["oil_hold"] = true
	if bool(tactic_item.get("physics", {}).get("float", false)):
		out["oil_hold"] = true
		out["float"] = true
	for source in [ball_item, mod_item, tactic_item]:
		var phase: Dictionary = source.get("physics", {})
		if bool(phase.get("phase_first", false)) and int(phase.get("phase_roll", roll_index)) == roll_index:
			out["phase_first"] = true
	var mod: Dictionary = mod_item.get("physics", {})
	if bool(mod.get("gutter_rebound", false)) and not rebound_used:
		out["gutter_rebound"] = true
	if mod.has("spin_response"):
		out["spin_scale"] = float(mod.spin_response)
	# E18-C24: a modification's weight (Ballast) and a grip that holds the line against
	# Warped Boards' drift (True Rail).
	if mod.has("mass_scale"):
		out["mass_scale"] = float(mod.mass_scale)
	if bool(mod.get("drift_hold", false)):
		out["drift_hold"] = true
	# W20-8 (E18-C45): the Flux Coat hops the Rolling Mill's grooves and rolls over the
	# Slag Heap's lumps (LaneWorld's mill_hold and slag_hold, E18-C41).
	# E18-C50: and Moss Wrap rolls through the Thorns and over the Moss, but not the Wind.
	for key in ["mill_hold", "slag_hold", "thorn_hold", "moss_hold"]:
		if bool(mod.get(key, false)):
			out[key] = true
	if mod.has("honey_reach"): # W21-2: Beeswax frees honeyed pins on a wider hit
		out["honey_reach"] = float(mod.honey_reach)
	var tactic: Dictionary = tactic_item.get("physics", {})
	if bool(tactic.get("honey_off", false)): # W21-2: Smoker, no pin sticks this roll
		out["honey_off"] = true
	if tactic.has("spin_response"):
		out["spin_scale"] = float(out.get("spin_scale", 1.0)) * float(tactic.spin_response)
	# E18-C27: a tactical card's weight for its one throw (Elbow Grease), on top of a
	# modification's.
	if tactic.has("mass_scale"):
		out["mass_scale"] = float(out.get("mass_scale", 1.0)) * float(tactic.mass_scale)
	# E18-C50: the Acorn Ball's weight, on top of its own profile, for the strikes thrown.
	var grown := strike_growth(ball_item, strikes)
	if grown != 1.0:
		out["mass_scale"] = float(out.get("mass_scale", 1.0)) * grown
	# W20-6 (E18-C43): a modification's blast beside the gutter when its ball drops into
	# one (the Shrapnel Coat).
	if mod.has("gutter_burst"):
		out["gutter_burst"] = mod.gutter_burst.duplicate()
	return out

## E18-C50 (the Acorn Ball): what a ball's `strike_mass` {per, max} makes of its own
## mass_scale after `strikes` strikes thrown with it: per more for each, up to max.
static func strike_growth(ball_item: Dictionary, strikes: int) -> float:
	var physics: Dictionary = ball_item.get("physics", {})
	if strikes <= 0 or not physics.has("strike_mass"):
		return 1.0
	var own := float(physics.get("mass_scale", 1.0))
	return minf(own + float(physics.strike_mass.per) * strikes, float(physics.strike_mass.max)) / own

## W20-6 (E18-C43): what the Charms bring to a roll: a Charm's `chain_blast` (Chain
## Reaction: a blast that fells `min` or more pins sets off one more at the farthest of
## them), unless the frame has had its chain (`chain_used`).
static func charm_rules(charm_items: Array, chain_used: bool = false) -> Dictionary:
	var out := {}
	for charm in charm_items:
		var physics: Dictionary = charm.get("physics", {})
		if physics.has("chain_blast") and not chain_used and not out.has("chain_blast"):
			out["chain_blast"] = physics.chain_blast.duplicate()
	return out

## The profile table for one roll: every catalogue ball by id, and the racked pins
## by position (rack_pins: position -> pin item id), each with its modification's
## weight (pin_mods: position -> pin modification id, W20-6; the modifications that
## play under the rules in force).
static func profiles(catalogue: Dictionary, rack_pins: Dictionary, pin_mods: Dictionary = {}) -> Dictionary:
	var items := {}
	for entry in catalogue.get("items", []):
		items[entry.id] = entry
	var balls := {}
	for id in items:
		if items[id].category == "ball":
			balls[id] = ball(items[id])
	var pins := {}
	for position in rack_pins:
		var id: String = rack_pins[position]
		var mod_id: String = String(pin_mods.get(position, pin_mods.get(str(position), pin_mods.get(int(position), ""))))
		pins[int(position)] = pin(items.get(id, {}), items.get(mod_id, {}) if not mod_id.is_empty() else {})
		pins[int(position)]["item_id"] = id
	return {"balls": balls, "pins": pins}
