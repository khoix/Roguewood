extends RefCounted
## W21-18 (AV-NA3): read-only projection of the Nature items' resolver events, as AV-FO3
## did for Foundry's. The resolver emits an event only when its condition holds, so a
## projected cue is always a real payment, cost or fact; nothing here rescores or reads
## the inventory.
## - A payment cues its own item, by effect index or Charm slot; a regrown pin's second
##   fall is a payment of its own. A repeat is cued by what repeated the pin, not here.
## - Honey pays as its pin falls: the Hive Ball or the Honeycomb Pin whose bees it was, or
##   the Queen Bee's when it was kept from an earlier frame.
## - An Evergreen is cued for its pin's payment when the season alone would not have made
##   it; a Graft when an effect of this frame counted its pin as its neighbour's kind.
## - Beeswax's −1 Mult is cued as `lost`, without a sound; a Cicada Pin's count, which pays
##   nothing, as an explained zero.
## Cued from scored events (the score header and its rack rings).
const IDS = ["ball.heartwood", "ball.hive", "pin.goose", "pin.mushroom", "pin.honeycomb", "pin.orchard", "pin.clover", "pin.cicada", "ball_mod.beeswax",
	"ball_mod.harvest_edge", "pin_mod.graft", "pin_mod.honey_jar", "pin_mod.ivy", "pin_mod.evergreen", "charm.winter_store", "charm.wildwood", "charm.almanac",
	"charm.busy_bees", "charm.food_chain", "charm.second_crop", "charm.late_bloomer", "charm.queen_bee", "charm.compost"]
## Cued on the lane alone, as the ball is thrown or rolls (nature_items, which also shows
## the bees, new growth, the kept honey, the wax and the vine).
const PHYSICAL = ["ball.acorn", "ball_mod.moss_wrap", "consumable.smoker"]
## Cued when played, back in the hand or in the shop.
const ELSEWHERE = ["ball.homing", "consumable.leap_year", "consumable.replant", "consumable.tanglevine", "shop_upgrade.greenhouse"]
const Mods = preload("res://src/presentation/modification_events.gd")
const AbilityEvents = preload("res://src/presentation/ability_events.gd")
const CICADA_FALLS := 4

## `events` are the frame's own, all of them: a Graft reads what counted it.
static func project(frame: Dictionary, event: Dictionary, owners: Dictionary, events: Array = []) -> Array:
	if int(event.get("repeat", 0)) > 0: return []
	var source: String = event.get("source", "")
	var index := int(event.get("effect_index", -1))
	var phase: String = event.get("phase", "")
	var out: Array = []
	if index < 0 or float(event.get("amount", 0)) <= 0: return out
	var pin := _pin(frame, int(source.get_slice(":", 1))) if source.begins_with("pin:") else {}
	var id := ""
	if source.begins_with("charm:"):
		id = AbilityEvents.owner(frame, source)
	elif not pin.is_empty() and index == Mods.bare(pin).size():
		id = honey_owner(frame, pin)
	else:
		var ids: Array = owners.get(source, [])
		if index < ids.size(): id = ids[index]
		if bool(event.get("evergreen", false)) and pin.get("season", "") != frame.get("context", {}).get("season", ""): id = "pin_mod.evergreen"
	if id in IDS:
		var cue := event.duplicate(true)
		cue.id = id
		cue.key = "na3:%s:%s:%s:%d%s" % [id, source, phase, index, ":again" if event.get("regrown", false) else ""]
		cue.position = int(pin.get("position", 0))
		cue.count = int(event.get("count", 0))
		cue.lost = event.get("op", "") == "lose_mult"
		cue.season = String(pin.get("season", "")) if id == "pin_mod.evergreen" else String(frame.get("context", {}).get("season", ""))
		cue.positions = positions(id, frame, int(cue.position))
		var amount := float(event.amount)
		match String(event.get("op", "")):
			"multiply_mult": cue.caption = "×%s MULT" % String.num(amount, 2).trim_suffix(".0")
			"payout": cue.caption = "+$%d" % int(amount)
			"grow_value": cue.caption = "+%d GROWN" % int(amount)
		if phase == "share": cue.caption = "BANKS +%d" % int(amount)
		elif id == "pin.clover" and event.get("condition", {}).has("chance"):
			cue.lucky = true
			cue.caption = "LUCKY +%d" % int(amount)
		elif id == "pin.cicada" and event.get("op", "") == "grow_value":
			cue.count = (int(pin.get("growth", 0)) + (2 if event.get("regrown", false) else 1)) % CICADA_FALLS
			cue.zero = true
			cue.caption = "FALL %d OF %d" % [cue.count, CICADA_FALLS]
			if cue.count == 0: return out # the fourth, which paid
		out.append(cue)
	if not pin.is_empty() and phase == "fallen":
		for kind in pin.get("also", []):
			if counted(events, String(kind)):
				out.append({"id": "pin_mod.graft", "key": "na3:graft:%s" % source, "phase": phase, "position": int(pin.position), "positions": [int(pin.position)],
					"kind_of": String(kind), "amount": 0.0, "op": "", "caption": "ALSO %s" % String(kind).get_slice(".", 1).replace("_", " ").to_upper()})
	return out

## Whose honey a falling pin pays: this frame's bees reach only the pins roll 1 left, so a
## pin down on roll 1 fell with honey the Queen Bee kept.
static func honey_owner(frame: Dictionary, pin: Dictionary) -> String:
	var rolls: Array = frame.get("rolls", [])
	var spot := int(pin.get("position", 0))
	if rolls.is_empty() or _down(rolls[0]).has(spot): return "charm.queen_bee"
	if String(rolls[0].get("ball_id", "")) == "ball.hive": return "ball.hive"
	if _down(rolls[0]).any(func(p): return _pin(frame, p).get("item_id", "") == "pin.honeycomb"): return "pin.honeycomb"
	return "charm.queen_bee"

## Whether an effect of this frame that paid counts or names pins of this kind.
static func counted(events: Array, kind: String) -> bool:
	return events.any(func(e): return float(e.get("amount", 0)) > 0 and (String(e.get("per", "")) in ["fallen:" + kind, "materials"]
		or String(e.get("condition", {}).get("last_fallen", "")) == kind or String(e.get("condition", {}).get("first_fallen", "")) == kind))

## The rack spots a cue counts, for the score rack's rings: always the resolver's facts,
## never the animation's.
static func positions(id: String, frame: Dictionary, position: int) -> Array:
	var rolls: Array = frame.get("rolls", [])
	var out: Array = []
	match id:
		"charm.busy_bees":
			for roll in rolls: out.append_array(_down(roll).filter(func(p): return _pin(frame, p).has("honey") and p not in out))
		"charm.second_crop", "charm.compost", "charm.wildwood":
			if rolls.size() > 1:
				var back: Array = Array(rolls[1].get("regrown", [])).map(func(p): return int(p))
				out = _down(rolls[1]).filter(func(p): return p in back)
		"charm.food_chain":
			for roll in rolls:
				var own: Array = Array(roll.get("direct", [])).map(func(p): return int(p))
				out.append_array(_down(roll).filter(func(p): return p not in own and p not in out))
		_:
			if position > 0: out = [position]
	out.sort()
	return out

static func _pin(frame: Dictionary, position: int) -> Dictionary:
	for pin in frame.get("pins", []):
		if int(pin.position) == position: return pin
	return {}

static func _down(roll: Dictionary) -> Array:
	return Array(roll.get("fallen_positions", [])).map(func(p): return int(p))
