extends RefCounted
## W20-16 (AV-FO3): read-only projection of the Foundry items' resolver events, as
## AV-SP3 did for Spectral's. The resolver emits an event only when its condition holds,
## so a projected cue is always a real payment, cost or fact; nothing here rescores or
## reads the inventory.
## - A payment cues its own item, by effect index or Charm slot; a repeat of a pin is
##   cued by what repeated it (the repeating item's League), not again by the pin.
## - A cost (`lose_mult`, `lose_value`, a Mult below ×1) is cued as `lost`: the director
##   shows it without a sound, as Crown's explained zero.
## - The Rivet's pull (phase "linked"), the Safety Valve's floor (phase "floor") and the
##   Boiler Pin's store (op `charge`) have cues of their own. Hairline Crack's draw is
##   cued only when it cracks (ability_director, from the bank's own line).
## Balls' weight, the split, blasts, relayed hits and the Flux Coat's hold cue while the
## ball rolls (foundry_lane), the instant cards when played (tactical_art), the Smelter
## and the Pattern Shop in the shop (foundry_shop).
## Cued from scored events (the score header and its rack rings).
const IDS = ["ball.wrecking", "ball.cannonball", "ball_mod.hot_iron", "pin.tempered", "pin.boiler", "pin.crucible", "pin_mod.lead_weight", "pin_mod.rivet",
	"pin_mod.hairline_crack", "pin_mod.heat_sink", "charm.molten_core", "charm.blast_radius", "charm.dead_weight", "charm.clean_hit", "charm.safety_valve",
	"charm.momentum", "charm.heavy_duty", "charm.powder_room", "charm.redline", "charm.pressure_cooker", "charm.overtime_shift", "consumable.hard_hat"]
## Cued while the ball rolls.
const PHYSICAL = ["ball.counterweight", "ball.splitter", "ball.spark", "ball_mod.lead_core", "ball_mod.flux_coat", "ball_mod.shrapnel_coat", "pin.detonator", "pin.fuse",
	"consumable.powder_keg", "charm.chain_reaction"]
## Cued when played or in the shop.
const ELSEWHERE = ["consumable.quench", "consumable.blowdown", "shop_upgrade.smelter", "shop_upgrade.pattern_shop"]
## A lane item whose cost is on the score: the Shrapnel Coat's −1 Mult off the gutter.
const COSTS = ["ball_mod.shrapnel_coat"]
const HEAVY := 1.0 + 1e-6
const AbilityEvents = preload("res://src/presentation/ability_events.gd")

## `links` are the rack's pin modification links ({spot: its chosen neighbour}).
static func project(frame: Dictionary, event: Dictionary, owners: Dictionary, links: Dictionary = {}) -> Array:
	var phase: String = event.get("phase", "")
	if phase == "linked" and event.has("kind"): return [] # W21-2: a vine's or a regrown pin's, not the Rivet's
	if phase == "linked":
		var spot := int(event.get("spot", 0))
		return [{"id": "pin_mod.rivet", "key": "fo3:rivet:%d" % spot, "phase": phase, "position": spot, "positions": _pair(frame, links, spot), "amount": 0.0, "op": "", "caption": "PULLED"}]
	if int(event.get("repeat", 0)) > 0: return []
	var source: String = event.get("source", "")
	var index := int(event.get("effect_index", -1))
	var id := ""
	if source.begins_with("charm:"):
		id = AbilityEvents.owner(frame, source)
	else:
		var ids: Array = owners.get(source, [])
		if index >= 0 and index < ids.size(): id = ids[index]
	if id not in IDS and id not in COSTS: return []
	var op: String = event.get("op", "")
	if op == "crack" or (phase != "floor" and float(event.get("amount", 0)) <= 0): return []
	var cue := event.duplicate(true)
	cue.id = id
	cue.key = "fo3:%s:%s:%s:%d" % [id, source, phase, index]
	cue.position = int(source.get_slice(":", 1)) if source.begins_with("pin:") else 0
	cue.count = int(event.get("count", 0))
	cue.lost = op in ["lose_mult", "lose_value"] or (op == "multiply_mult" and float(event.amount) < 1.0)
	cue.positions = positions(id, frame, event, int(cue.position))
	if phase == "floor": cue.caption = "BANKS %d" % int(event.score)
	elif op == "charge": cue.caption = "+%d STORED" % int(event.amount)
	return [cue]

## Cues for what scored nothing but should be explained, at the calculation's start: a
## roll whose Hot Iron overheated.
static func unpaid(frame: Dictionary, owners: Dictionary) -> Array:
	var out: Array = []
	for roll in frame.get("rolls", []):
		var source := "roll:%d" % int(roll.roll_index)
		if bool(roll.get("overheat", false)) and "ball_mod.hot_iron" in owners.get(source, []):
			out.append({"id": "ball_mod.hot_iron", "key": "fo3:overheat:" + source, "phase": "overheat", "zero": true, "count": int(roll.heat), "amount": 0.0, "op": "", "positions": [], "caption": "OVERHEAT"})
	return out

## Whose a blast on the lane is (LaneWorld's `blasts`: its kind and the pin at its
## centre). A pin's own fuse comes before the keg's, as LaneWorld reads them.
static func blast_owner(blast: Dictionary, ball_id: String, mod_id: String, rack: Dictionary, keg: int) -> String:
	match String(blast.get("kind", "")):
		"contact": return ball_id
		"gutter": return mod_id
		"chain": return "charm.chain_reaction"
		"fall":
			var spot := int(blast.get("source_position", 0))
			return "consumable.powder_keg" if spot == keg and rack.get(spot, "") != "pin.fuse" else "pin.fuse"
	return ""

## The rack spots a cue counts, for the score rack's rings: always the resolver's
## facts (the frame's rolls and masses), never the animation's.
static func positions(id: String, frame: Dictionary, event: Dictionary, position: int) -> Array:
	var rolls: Array = frame.get("rolls", [])
	var out: Array = []
	match id:
		"pin.crucible", "charm.blast_radius":
			for roll in rolls: out.append_array(roll.get("blasted", []))
		"ball.wrecking", "consumable.hard_hat":
			for roll in rolls:
				if "roll:%d" % int(roll.roll_index) == String(event.get("source", "")): out.append_array(roll.get("direct", []))
		"charm.clean_hit":
			for roll in rolls: out.append_array(roll.get("fallen_positions", []))
		"charm.heavy_duty":
			for roll in rolls:
				if float(roll.get("mass", 1.0)) > HEAVY: out.append_array(Array(roll.get("direct", [])).filter(func(p): return _mass(frame, int(p)) > HEAVY))
		"charm.dead_weight":
			var heavy: bool = event.get("op", "") == "add_mult"
			out = range(1, 11).filter(func(p): return _mass(frame, p) > HEAVY if heavy else _mass(frame, p) < 2.0 - HEAVY)
		_:
			if position > 0: out = [position]
	out = out.map(func(p): return int(p))
	out.sort()
	return out

static func _mass(frame: Dictionary, position: int) -> float:
	for pin in frame.get("pins", []):
		if int(pin.position) == position: return float(pin.get("mass", 1.0))
	return 1.0

## [the pin that fell, the pin its rivet pulled down].
static func _pair(frame: Dictionary, links: Dictionary, spot: int) -> Array:
	var down: Array = []
	for roll in frame.get("rolls", []): down.append_array(roll.get("fallen_positions", []).map(func(p): return int(p)))
	for key in links:
		var from := int(key)
		var to := int(links[key])
		var other := to if from == spot else (from if to == spot else 0)
		if other > 0 and other in down: return [other, spot]
	return [spot]
