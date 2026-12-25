extends RefCounted
## W21-2 (E18-C48, Nature's primitives): what grows and what turns sticky between a
## frame's two rolls. Pure: the lab calls it once roll 1 has left pins standing, saves
## what it returns with the frame, racks the regrown pins and hands both to the lane and
## to FrameBuilder. Nothing here runs after a strike, which ends the frame.
## - Honey: a pin with `honeys` that fell on roll 1, and a ball with `honeys` that threw
##   it, each honey every pin left standing. The Values add up; the stickiness does not. A
##   rule's honey (Honeytrap) sticks and pays nothing.
## - Regrowth: a pin with `regrows` that fell on roll 1 stands up again before roll 2, clean
##   of honey. A rule or a Charm may add some at random.
## W21-9 (E18-C50): honey a Charm keeps from earlier frames (Queen Bee: `kept`, what the
##   frame began with) stays under what this frame's bees add, and pays as its pin falls on
##   either roll. Replant stands one more fallen pin back up, by the player's choice.
const HONEY_MAX := 1000 # as FrameRules.HONEY_MAX

## loadout: the frame's, as the rules in force leave it. report: roll 1's. more: what the
## rules and Charms add: `honey` ([Value per source]), `regrow` (how many more fallen
## pins a rule grows back, drawn with `draw`(n) -> 0..n-1 from the spots in order) and
## `charm_regrow` (how many a Charm does, drawn after them), and `kept` {spot: Value}.
## Returns {honey: {spot: Value}, regrown: [spots], drawn: [those `regrow` added], kept},
## each only when there is any.
static func between(loadout: Dictionary, item_of: Callable, report: Dictionary, more: Dictionary = {}, draw: Callable = Callable()) -> Dictionary:
	var out := {}
	var kept: Dictionary = more.get("kept", {})
	if not kept.is_empty():
		out = {"honey": kept.duplicate(), "kept": kept.duplicate()}
	var fallen: Array = report.roll_result.fallen_positions.map(func(p): return int(p))
	fallen.sort()
	var left: Array = report.knockdown_log.standing.map(func(p): return int(p))
	left.sort()
	if left.is_empty():
		return out
	var bees: Array = more.get("honey", []).duplicate()
	var back: Array = []
	for position in fallen:
		var pin: Dictionary = item_of.call(String(loadout.pins.get(position, loadout.pins.get(str(position), ""))))
		if pin.has("honeys"):
			bees.append(int(pin.honeys))
		if bool(pin.get("regrows", false)):
			back.append(position)
	var ball: Dictionary = item_of.call(String(report.roll_result.ball_id))
	if ball.has("honeys"):
		bees.append(int(ball.honeys))
	if not bees.is_empty():
		var value := 0
		for amount in bees:
			value += int(amount)
		out.get_or_add("honey", {})
		for position in left:
			out.honey[position] = mini(int(kept.get(position, 0)) + value, HONEY_MAX)
	var rest: Array = fallen.filter(func(p): return p not in back)
	var by_rule := mini(int(more.get("regrow", 0)), rest.size())
	for i in mini(by_rule + int(more.get("charm_regrow", 0)), rest.size()):
		var spot := int(rest.pop_at(int(draw.call(rest.size()))))
		back.append(spot)
		if i < by_rule:
			out["drawn"] = out.get("drawn", []) + [spot]
	if not back.is_empty():
		back.sort()
		out["regrown"] = back
	return out

## Replant (E18-C50): `leave` with the fallen pin at `position` standing again.
static func replant(leave: Dictionary, position: int) -> Dictionary:
	var out := leave.duplicate(true)
	var back: Array = out.get("regrown", [])
	if position not in back:
		back.append(position)
		back.sort()
	out["regrown"] = back
	return out

## What `keepers` (the working Charms' items) do between the rolls, and to honey: how many
## pins they grow back (`regrows`, Wildwood) and the Value kept honey gains a frame
## (`keeps_honey`, Queen Bee; 0: honey washes off).
static func charms(keepers: Array) -> Dictionary:
	var out := {"regrow": 0, "keeps": 0}
	for charm in keepers:
		out.regrow += int(bool(charm.get("regrows", false)))
		out.keeps += int(charm.get("keeps_honey", 0))
	return out
