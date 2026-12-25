extends RefCounted
## E18-C06 tactical-card primitives, played the moment the card is chosen (before
## the throw) rather than with the launch:
##   tactical.relocate_pin (Nudge): before roll 2, one standing pin moves to an
##     adjacent rack spot whose pin has fallen. The pin keeps its identity (its rack
##     position, material and modification), so reports and scoring credit it.
##   tactical.reserve_swap (Reserve Call): before roll 1, a reserve pin swaps into a
##     rack position for this frame; both return after the frame banks.
##   tactical.waive_rule (Rule Waiver): in a boss match, the rival's rules do not
##     apply for the rest of the frame (launch constraints, scoring loadout, bank).
##   tactical.mend_match (Quick Fix, E18-C26): in a match with Rust, Rust is lifted for
##     the rest of the match (every modification works); the lab keeps it as
##     match_mended, saved with the attempt.
##   tactical.move_mod (Strip and Refit, E18-C27): a pin's modification moves to a pin
##     without one, for the rest of the run (RunInventory.refit).
##   tactical.second_roll (Second Audience, E18-C32): under One and Done, played before
##     roll 1: this frame gets its second roll (One and Done is lifted for the frame).
##   tactical.decree (Royal Decree, E18-C32): before roll 1, a rack pin is chosen; every
##     Value it adds this frame is doubled (FrameRules context `decree`).
##   tactical.swap_charms (Changeling, E18-C38): before any roll, two Charms change
##     places for this frame's scoring (event order, copy targets, and which is leftmost
##     under Charm Freeze); the run's row is untouched. Played once a frame.
## W20-9 (E18-C46, Foundry):
##   tactical.keg (Powder Keg): before roll 1, a standing rack pin is named; this frame
##     it bursts when it falls (LaneWorld `burst_spots`, a Fuse Pin's burst, once a frame
##     with the others) and adds no Value (FrameRules context `keg`).
##   tactical.quench (Quench): no pin cracks for the rest of the match (Brittle Rack,
##     Hairline Crack and a Glass Pin's break draw nothing; RunInventory.apply_frame's
##     `quenched`); the lab keeps it as match_quenched, saved with the attempt.
##   tactical.brace (Hard Hat): before roll 2, that roll's standing pins are braced
##     (LaneWorld `braced`): only the ball knocks one down. Its card's effect pays +10
##     Value for each pin the ball knocks down itself.
##   tactical.blowdown (Blowdown): in a match with Pressure Gauge, $2 paid when played:
##     Pressure Gauge is lifted for the rest of the frame (active_rules). Once a frame.
## W21-12 (E18-C53, Nature; the rules are E18-C48's and E18-C50's):
##   replant (Replant): before roll 2, a pin roll 1 knocked down stands up again on its own
##     spot, as a regrown pin (Regrowth.replant).
##   turn_season (Leap Year): the season moves on by one for the rest of the run
##     (RunInventory.turn_season).
##   tangle (Tanglevine): before either roll, two standing pins are tied for the frame: when
##     one falls so does the other (LaneWorld `vines`).
## Smoker is thrown with a ball instead (physics `honey_off`); `armed_blocked` says when.
## Every play is an action {kind, item_id, roll, ...} kept in the frame's actions and
## saved with the attempt, so a reload neither repeats nor loses one.
const Lane = preload("res://src/simulation/lane_spec.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const KINDS := {"consumable.nudge": "relocate_pin", "consumable.reserve_call": "reserve_swap", "consumable.rule_waiver": "waive_rule",
	"consumable.quick_fix": "mend_match", "consumable.strip_and_refit": "move_mod",
	"consumable.second_audience": "second_roll", "consumable.royal_decree": "decree", # E18-C32
	"consumable.changeling": "swap_charms", # E18-C38
	"consumable.powder_keg": "keg", "consumable.quench": "quench", "consumable.hard_hat": "brace", "consumable.blowdown": "blowdown", # W20-9
	"consumable.replant": "replant", "consumable.leap_year": "turn_season", "consumable.tanglevine": "tangle"} # W21-12
## W20-9: what Blowdown costs when it is played, and the Powder Keg's burst (the Fuse
## Pin's, E17-D01: radius in m, impulse in N·s).
const BLOWDOWN_COST := 2
const KEG_BURST := {"radius": 0.3, "impulse": 0.6}
## Spots are adjacent when they are neighbours in the triangle (one pin spacing).
const ADJACENT := Lane.PIN_SPACING * 1.05

static func kind(item_id: String) -> String:
	return KINDS.get(item_id, "")

## What the card does, for cards and shop offers ("" for other items).
static func describe(item_id: String) -> String:
	match kind(item_id):
		"relocate_pin": return "Before roll 2: Move a standing pin to an adjacent empty spot"
		"reserve_swap": return "Before roll 1: A reserve pin plays at a rack position this frame"
		"waive_rule": return "Boss match: The rival's rules are off for this frame"
		"mend_match": return "Rust match: Rust is lifted for the rest of the match"
		"move_mod": return "Move a pin's modification to a pin without one · Kept"
		"second_roll": return "One and Done: This frame gets its second roll"
		"decree": return "Before roll 1: One rack pin's Value counts double this frame"
		"swap_charms": return "Before a roll: Two Charms change places for this frame"
		"keg": return "Before roll 1: A rack pin bursts when it falls, and adds no Value"
		"quench": return "No pin cracks for the rest of the match"
		"brace": return "Before roll 2: Only the ball knocks pins down"
		"blowdown": return "Pressure Gauge match: This frame banks in full · $%d to play" % BLOWDOWN_COST
		"replant": return "Before roll 2: A fallen pin stands back up, and pays again if it falls"
		"turn_season": return "Before a roll: The season moves on by one, for the rest of the run"
		"tangle": return "Before a roll: Tie two standing pins. When one falls, so does the other"
	return ""

## Why a tactic cannot be played now ("" when it can). at: {roll_index, thrown (rolls
## thrown this frame), boss, rules, rack, run, actions, mended (a Quick Fix this match),
## quenched (W20-9: a Quench this match), reports and leave (W21-12: the frame's rolls so far
## and what came between them)}.
static func blocked(item_id: String, at: Dictionary) -> String:
	match kind(item_id):
		"relocate_pin":
			if int(at.roll_index) != 2:
				return "Nudge is played before roll 2."
			if nudge_options(at.rack).is_empty():
				return "Nudge: No standing pin has an empty neighbouring spot."
		"reserve_swap":
			if int(at.roll_index) != 1 or int(at.thrown) > 0:
				return "Reserve Call is played at the start of a frame, before roll 1."
			if reserve_options(at.run).is_empty():
				return "Reserve Call needs a pin in reserve."
			if at.actions.any(func(a): return a.kind == "reserve_swap"):
				return "Reserve Call: A reserve pin is already in this frame's rack."
		"waive_rule":
			if not at.boss or at.rules.is_empty():
				return "Rule Waiver is only played in a boss match."
			if waived(at.actions):
				return "Rule Waiver: The rules are already waived this frame."
		"mend_match":
			if not RivalRules.mods_off(at.rules):
				return "Quick Fix is played in a match with Rust."
			if bool(at.get("mended", false)):
				return "Quick Fix: Rust is already lifted this match."
			if waived(at.actions):
				return "Quick Fix: The rules are already waived this frame."
		"move_mod":
			if refit_options(at.run).is_empty():
				return "Strip and Refit needs a modified pin and a pin without a modification."
		"second_roll":
			if at.actions.any(func(a): return a.kind == "second_roll"):
				return "Second Audience: This frame already has its second roll."
			if not RivalRules.single_roll(active_rules(at.rules, at.actions, bool(at.get("mended", false)))):
				return "Second Audience is played in a match with One and Done."
			if int(at.roll_index) != 1 or int(at.thrown) > 0:
				return "Second Audience is played at the start of a frame, before roll 1."
		"decree":
			if int(at.roll_index) != 1 or int(at.thrown) > 0:
				return "Royal Decree is played at the start of a frame, before roll 1."
			if decree(at.actions) > 0:
				return "Royal Decree: A pin is already decreed this frame."
		"swap_charms": # E18-C38
			if at.run.charms.size() < 2:
				return "Changeling needs two Charms."
			if at.actions.any(func(a): return a.kind == "swap_charms"):
				return "Changeling: Two Charms already changed places this frame."
		"keg": # W20-9
			if int(at.roll_index) != 1 or int(at.thrown) > 0:
				return "Powder Keg is played at the start of a frame, before roll 1."
			if keg(at.actions) > 0:
				return "Powder Keg: A pin is already primed this frame."
		"quench":
			if bool(at.get("quenched", false)):
				return "Quench: No pin can crack for the rest of this match already."
			if not can_crack(at.run, active_rules(at.rules, at.actions, bool(at.get("mended", false)))):
				return "Quench is played when a pin can crack: Brittle Rack, Hairline Crack or a Glass Pin."
		"brace":
			if int(at.roll_index) != 2:
				return "Hard Hat is played before roll 2."
			if braced(at.actions, 2):
				return "Hard Hat: The pins are already braced this roll."
		"blowdown":
			if not at.rules.any(func(r): return RivalRules.kind(r) == "min_bank"):
				return "Blowdown is played in a match with Pressure Gauge."
			if waived(at.actions):
				return "Blowdown: The rules are already waived this frame."
			if at.actions.any(func(a): return a.kind == "blowdown"):
				return "Blowdown: Pressure Gauge is already lifted this frame."
			if int(at.run.money) < BLOWDOWN_COST:
				return "Blowdown costs $%d to play." % BLOWDOWN_COST
		"replant": # W21-12
			if int(at.roll_index) != 2:
				return "Replant is played before roll 2."
			if replant_options(at.get("reports", []), at.get("leave", {}), at.rack).is_empty():
				return "Replant: No fallen pin can stand back up."
		"tangle":
			if tangle_options(at.rack, at.actions, at.get("reports", [])).is_empty():
				return "Tanglevine needs two standing pins that are not tied yet."
		"turn_season":
			pass
		_:
			return "not an instant tactic"
	return ""

## Standing pins with an adjacent fallen spot: [{position, to: [spots]}].
static func nudge_options(rack: Dictionary) -> Array:
	var standing := {}
	for entry in rack.get("standing", []):
		standing[int(entry.position)] = true
	var out: Array = []
	for p in standing.keys():
		var free: Array = []
		for q in range(1, 11):
			if not standing.has(q) and Lane.spot(p).distance_to(Lane.spot(q)) < ADJACENT:
				free.append(q)
		if not free.is_empty():
			out.append({"position": p, "to": free})
	out.sort_custom(func(a, b): return a.position < b.position)
	return out

## The rack with standing pin `position` set upright on spot `to`.
static func apply_nudge(rack: Dictionary, position: int, to: int) -> Dictionary:
	var out := rack.duplicate(true)
	var spot := Lane.spot(to)
	for entry in out.standing:
		if int(entry.position) == position:
			entry.x = spot.x
			entry.f = spot.y
	return out

## E18-C27: modified rack pins and the pins without a modification they can move to:
## [{position, to: [positions]}].
static func refit_options(run: RefCounted) -> Array:
	var out: Array = []
	if run == null:
		return out
	var free: Array = []
	for q in range(1, 11):
		if run.rack.has(q) and String(run.rack[q].mod).is_empty():
			free.append(q)
	for p in range(1, 11):
		if run.rack.has(p) and not String(run.rack[p].mod).is_empty() and not free.is_empty():
			out.append({"position": p, "to": free.duplicate()})
	return out

## Reserve slots (1-based) holding a pin.
static func reserve_options(run: RefCounted) -> Array:
	var out: Array = []
	for i in run.reserves.size():
		if run.reserves[i] != null:
			out.append(i + 1)
	return out

## Swaps reserve slot `reserve` (1-based) with rack `position`; the same call undoes it.
static func swap_reserve(run: RefCounted, reserve: int, position: int) -> void:
	var held = run.reserves[reserve - 1]
	run.reserves[reserve - 1] = run.rack[position]
	run.rack[position] = held

## Puts every swap of this frame back that has not been put back yet.
static func restore_swaps(run: RefCounted, actions: Array) -> void:
	for action in actions:
		if action.kind == "reserve_swap" and not action.get("restored", false):
			swap_reserve(run, int(action.reserve), int(action.position))
			action.restored = true
			run.tidy_reserves() # PIN-KEEP: a called pin that broke into Wood is not kept

static func waived(actions: Array) -> bool:
	return actions.any(func(a): return a.kind == "waive_rule")

## E18-C32: the rack spot a Royal Decree doubles this frame (0: none).
static func decree(actions: Array) -> int:
	for action in actions:
		if action.kind == "decree":
			return int(action.position)
	return 0

## W20-9: the rack spot a Powder Keg primed this frame (0: none).
static func keg(actions: Array) -> int:
	for action in actions:
		if action.kind == "keg":
			return int(action.position)
	return 0

## W20-9: true when a Hard Hat braced roll `roll` of this frame.
static func braced(actions: Array, roll: int) -> bool:
	return actions.any(func(a): return a.kind == "brace" and int(a.roll) == roll)

## W21-2 (E18-C48): the frame's ties (Tanglevine's `tangle` actions, two standing pins
## each) that still hold: a tie is spent once either pin has fallen, so a pin that grew
## back is free. Only the rolls since the tie was made count, so a pin that grew back can be
## tied before roll 2. `reports`: the frame's rolls so far.
static func vines(actions: Array, reports: Array) -> Array:
	return actions.filter(func(a): return a.kind == "tangle" and not reports.slice(int(a.roll) - 1).any(func(r):
		return r.roll_result.fallen_positions.any(func(p): return a.spots.any(func(q): return int(q) == int(p))))).map(func(a): return a.spots.map(func(p): return int(p)))

## W21-12 (Tanglevine): the standing pins and those each can be tied to, any distance away:
## [{position, to: [positions]}]. A pair already tied is not offered again.
static func tangle_options(rack: Dictionary, actions: Array, reports: Array) -> Array:
	var up: Array = rack.get("standing", []).map(func(s): return int(s.position))
	up.sort()
	var tied := vines(actions, reports)
	return up.map(func(p): return {"position": p, "to": up.filter(func(q): return q != p and not tied.any(func(t): return p in t and q in t))}).filter(func(o): return not o.to.is_empty())

## W21-12: why a card thrown with a ball cannot be armed now ("" when it can): the Smoker
## waits for a pin that honey holds, so it is never wasted.
static func armed_blocked(item: Dictionary, sticky: Array) -> String:
	var physics: Variant = item.get("physics")
	if physics is Dictionary and bool(physics.get("honey_off", false)) and sticky.is_empty():
		return "%s is played while honey holds a standing pin." % item.name
	return ""

## W21-9 (E18-C50, Replant): the pins roll 1 knocked down that can stand back up before roll
## 2: not one that already grew back, nor one whose spot a Nudged pin has taken.
static func replant_options(reports: Array, leave: Dictionary, rack: Dictionary) -> Array:
	if reports.size() != 1:
		return []
	var out: Array = reports[0].roll_result.fallen_positions.map(func(p): return int(p)).filter(func(p):
		return p not in leave.get("regrown", []).map(func(q): return int(q)) and not rack.standing.any(func(s): return Lane.spot(p).distance_to(Vector2(s.x, s.f)) < Lane.PIN_SPACING * 0.5))
	out.sort()
	return out

## W20-9 (Quench): true when a pin of the run's rack can crack under these rules: Brittle
## Rack in force (a fallen pin other than Wood may crack), or a rack pin (or its
## modification) that cracks or breaks into Wood (Hairline Crack, a Glass Pin).
static func can_crack(run: RefCounted, rules: Array) -> bool:
	if run == null:
		return false
	if RivalRules.crack_chance(rules) > 0 and run.rack.values().any(func(e): return e != null and String(e.item_id) != "pin.wood" and not run.uncrackable(String(e.item_id))):
		return true
	for entry in run.rack.values():
		if entry == null:
			continue
		for id in [String(entry.item_id), String(entry.mod)]:
			if id.is_empty() or run.uncrackable(String(entry.item_id)):
				continue
			if run.item(id).get("effects", []).any(func(e): return e is Dictionary and (e.get("op") == "crack" or (e.get("op") == "transform" and e.get("into") == "pin.wood"))):
				return true
	return false

## E18-C38 (Changeling): the frame's scoring loadout with each swap's two Charms (and
## their growth) changed places. The run's own row is never changed.
static func swap_charms(loadout: Dictionary, actions: Array) -> Dictionary:
	var out := loadout.duplicate(true)
	for action in actions:
		if action.kind != "swap_charms":
			continue
		var a := int(action.slots[0]) - 1
		var b := int(action.slots[1]) - 1
		for key in ["charms", "charm_growth", "charm_asleep"]:
			var row: Array = out.get(key, [])
			if a >= 0 and b >= 0 and a < row.size() and b < row.size():
				var held = row[a]
				row[a] = row[b]
				row[b] = held
	return out

## E18-C38: the run's Charm slot (1-based) that scored at frame slot `slot` this frame.
static func run_slot(slot: int, actions: Array) -> int:
	for i in range(actions.size() - 1, -1, -1):
		var action: Dictionary = actions[i]
		if action.kind == "swap_charms":
			if slot == int(action.slots[0]): slot = int(action.slots[1])
			elif slot == int(action.slots[1]): slot = int(action.slots[0])
	return slot

## E18-C38: a resolved frame whose deferred Charm effects name the run's slots again,
## so growth reaches the Charm that earned it after a Changeling swap.
static func run_slots(result: Dictionary, actions: Array) -> Dictionary:
	if not actions.any(func(a): return a.kind == "swap_charms"):
		return result
	var out := result.duplicate(true)
	for event in out.get("future_effects", []):
		var source := String(event.get("source", ""))
		if source.begins_with("charm:"):
			event.source = "charm:%d" % run_slot(int(source.get_slice(":", 1)), actions)
	return out

## The rules in force: a Rule Waiver this frame suspends all of them; a Quick Fix
## this match (mended) lifts Rust; W20-9: a Blowdown this frame lifts Pressure Gauge.
static func active_rules(rules: Array, actions: Array, mended: bool = false) -> Array:
	if waived(actions):
		return []
	var out := rules.filter(func(r): return RivalRules.kind(r) != "no_mods") if mended else rules
	if actions.any(func(a): return a.kind == "second_roll"): # E18-C32: Second Audience
		out = out.filter(func(r): return RivalRules.kind(r) != "single_roll")
	if actions.any(func(a): return a.kind == "blowdown"): # W20-9: Blowdown
		out = out.filter(func(r): return RivalRules.kind(r) != "min_bank")
	return out

## One explanation line per action. names: item id -> name.
static func text(action: Dictionary, names: Dictionary) -> String:
	match action.kind:
		"relocate_pin":
			return "Nudge: Pin %d moved to spot %d before roll 2." % [int(action.position), int(action.to)]
		"reserve_swap":
			return "Reserve Call: %s played at position %d this frame; %s waited in reserve %d." % [
				names.get(action.called, action.called), int(action.position), names.get(action.displaced, action.displaced), int(action.reserve)]
		"waive_rule":
			return "Rule Waiver: %s waived for this frame." % " + ".join(action.rules.map(func(r): return names.get(r, r)))
		"mend_match":
			return "Quick Fix: Rust lifted for the rest of this match."
		"move_mod":
			return "Strip and Refit: %s moved from pin %d to pin %d." % [names.get(action.mod, action.mod), int(action.position), int(action.to)]
		"second_roll":
			return "Second Audience: One and Done lifted, so this frame had its second roll."
		"decree":
			return "Royal Decree: Pin %d (%s) counted double this frame." % [int(action.position), names.get(action.pin, action.pin)]
		"swap_charms": # E18-C38
			return "Changeling: %s and %s changed places this frame." % [names.get(action.charms[0], action.charms[0]), names.get(action.charms[1], action.charms[1])]
		"keg": # W20-9
			return "Powder Keg: Pin %d (%s) was primed to burst as it fell, and added no Value this frame." % [int(action.position), names.get(action.pin, action.pin)]
		"quench":
			return "Quench: No pin cracks for the rest of this match."
		"brace":
			return "Hard Hat: Only the ball could knock pins down on roll %d, +10 Value for each." % int(action.roll)
		"tangle": # W21-2
			return "Tanglevine: Pins %d and %d were tied together this frame." % [int(action.spots[0]), int(action.spots[1])]
		"replant": # E18-C50
			return "Replant: Pin %d was stood back up before roll 2." % int(action.position)
		"turn_season":
			return "Leap Year: The season moved on to %s, and stays one ahead for the rest of the run." % String(action.season).capitalize()
		"blowdown":
			return "Blowdown: Pressure Gauge was lifted for this frame ($%d paid)." % BLOWDOWN_COST
	return ""
