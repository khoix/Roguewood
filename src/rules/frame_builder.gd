extends RefCounted
## Assembles a completed frame for FrameRules from simulation roll reports and the
## rack loadout, hydrating every effect from a catalogue by stable ID (UI never
## supplies effects). Pure: no scene, physics or presentation access.
const Contracts = preload("res://src/contracts/contracts.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const LAB_CATALOGUE := "res://content/fixtures/lab_catalogue.json"

## The throw lab's fixed loadout: ten Wood pins, no Charms. Not a catalogue claim.
static func lab_loadout() -> Dictionary:
	var pins := {}
	for position in range(1, 11):
		pins[position] = "pin.wood"
	return {"pins": pins, "charms": []}

## A frame ends on a first-roll strike or after the second roll; under One and Done
## (`single_roll`, E18-C29) after the first roll, whatever it left.
static func is_complete(reports: Array, single_roll: bool = false) -> bool:
	if reports.size() == 1:
		return single_roll or reports[0].roll_result.fallen_positions.size() == 10
	return reports.size() == 2 and not single_roll

static func item(catalogue: Dictionary, item_id: String) -> Dictionary:
	for entry in catalogue.get("items", []):
		if entry.id == item_id:
			return entry
	return {}

## The first pin a roll's ball knocked down directly (0 if none): Echo's target.
static func first_direct(knockdown_log: Dictionary) -> int:
	var best := 0
	var sequence := 1 << 30
	for entry in knockdown_log.get("knockdowns", []):
		if entry.cause == "ball" and int(entry.sequence) < sequence:
			sequence = int(entry.sequence)
			best = int(entry.position)
	return best

## The pin a roll knocked down first (0 if none): Spearhead's, Court Order's and the
## head-pin items' test (E18-C29). Play note (owner, 2026-12-09: "This says the head pin
## didn't fall first, but it definitely did"): of the pins knocked down, the one struck
## first (`struck`, its first contact), not the first to tip past the fall tilt: a head
## pin driven straight back tips after the 3-pin the ball meets next. A tie, or a log
## without `struck` (saved before), keeps the knockdown order.
static func first_fallen(knockdown_log: Dictionary) -> int:
	var best := 0
	var key := [1 << 30, 1 << 30]
	for entry in knockdown_log.get("knockdowns", []):
		var at := [int(entry.get("struck", entry.get("tick", 0))), int(entry.sequence)]
		if at[0] < key[0] or (at[0] == key[0] and at[1] < key[1]):
			key = at
			best = int(entry.position)
	return best

## E18-C35: a roll's pins in knockdown order (`order`), and those the ball knocked down
## directly (`direct`), in that order; only pins the result counts as fallen.
## E18-C42: `relays` are the rack spots of pins whose topples count as the ball's own
## (`relays_direct`, the Detonator Pin): with direct_only, a pin one of them toppled joins.
static func knockdown_order(knockdown_log: Dictionary, fallen: Array, direct_only: bool = false, relays: Array = []) -> Array:
	var counted := fallen.map(func(p): return int(p))
	var entries: Array = knockdown_log.get("knockdowns", []).filter(func(e): return int(e.position) in counted and (not direct_only or e.cause == "ball"
		or (e.cause == "pin" and int(e.get("source_position", 0)) in relays)))
	entries.sort_custom(func(a, b): return int(a.sequence) < int(b.sequence))
	var out: Array = []
	for entry in entries:
		if int(entry.position) not in out:
			out.append(int(entry.position))
	return out

## W20-6 (E18-C43): the pins of a roll that a blast felled (directly, or through the pins
## it moved: the knockdown's `blast`), in knockdown order; only pins the result counts.
static func blasted(knockdown_log: Dictionary, fallen: Array) -> Array:
	var counted := fallen.map(func(p): return int(p))
	var entries: Array = knockdown_log.get("knockdowns", []).filter(func(e): return int(e.position) in counted and int(e.get("blast", 0)) > 0)
	entries.sort_custom(func(a, b): return int(a.sequence) < int(b.sequence))
	return entries.map(func(e): return int(e.position))

## The pin a roll knocked down last (highest knockdown sequence; 0 if none): Crown's test.
static func last_fallen(knockdown_log: Dictionary) -> int:
	var best := 0
	var sequence := 0
	for entry in knockdown_log.get("knockdowns", []):
		if int(entry.sequence) > sequence:
			sequence = int(entry.sequence)
			best = int(entry.position)
	return best

## Returns {ok, frame, owners} or {ok=false, errors}: a v2 frame (ADR 008). Reports
## are LaneWorld reports ({launch, roll_result, knockdown_log}) in roll order. The
## loadout gives pins by position, ordered Charms, optional pin_mods (position ->
## pin_mod id), whose effects join that pin's, and optional run growth
## (pin_growth: position -> count, charm_growth: [count per Charm slot]). extras
## maps a roll index to the tactical cards and ball modification played with that
## roll; their effects join the roll's. context: {match_frame, strike_streak} and,
## when known, {match_score, match_target} before this frame (target 0 in Practice).
## E18-C21: a modification with `reach: "chosen_neighbour"` (Spread) also works on the
## neighbouring spot the player linked it to (loadout.pin_mod_links: position ->
## neighbour). Its effects join that pin's too, named after the modification in the log.
## A link without such a modification at its spot does nothing (Rust takes the
## modifications away); a link to a spot that is not a neighbour is an error.
## E18-C42 (W20-5): the loadout may also carry `heat` (the run's rolls in a row with a
## heat item before this frame) and `pin_charge` (position -> the store a pin holds).
## W20-10 (E18-C47): and `powder` (the run's blast store before this frame), which
## becomes the frame's context `powder`.
## W21-2 (E18-C48): the context may carry what Regrowth made of the frame between its
## rolls: `honey` (spot -> the Value its honey pays; 0 only sticks) and `regrown` (the
## spots that grew back before roll 2). Honey's Value joins its pin's effects, named Honey
## in the log. A pin a vine pulled down (cause "vine") is listed in its roll's `vined`.
## W21-9 (E18-C50): the context may carry the frame's `season`, the `harvest` the run has
## stored (Winter Store) and `luck` (spot -> a draw 0..99 for each of its falls); the
## loadout, `pin_rooted` (spot -> frames in a row there) and `roll_years` (roll -> the
## thrown card's years in the deck). A modification that `grafts` makes its pin count as its
## linked neighbour's item too (`also`); one that is `evergreen` gives its pin the season its
## effects pay the most in.
const HONEY := "Honey"
static func _spread(loadout: Dictionary, catalogue: Dictionary, pins: Array, owners: Dictionary, errors: Array[String]) -> void:
	var links: Dictionary = loadout.get("pin_mod_links", {})
	var pin_mods: Dictionary = loadout.get("pin_mods", {})
	for key in links:
		var from := int(key)
		var to := int(links[key])
		var mod_id: String = pin_mods.get(from, pin_mods.get(str(from), ""))
		var mod := item(catalogue, mod_id) if not mod_id.is_empty() else {}
		if mod.is_empty() or mod.get("reach", "") != "chosen_neighbour":
			continue
		if to not in Rules.NEIGHBOURS.get(from, []):
			errors.append("pin modification at %d reaches %d, which is not a neighbour" % [from, to])
			continue
		for pin in pins:
			# SPREAD-2: each side pays only with the other down in the same roll.
			if int(pin.position) == from:
				for i in pin.effects.size():
					if owners["pin:%d" % from][i] == mod.id and pin.effects[i].get("condition", {}).has("linked_fallen"):
						pin.effects[i].condition.linked_fallen = to
			if int(pin.position) == to:
				var copies: Array = mod.effects.duplicate(true)
				for effect in copies:
					if effect.get("condition", {}).has("linked_fallen"): effect.condition.linked_fallen = from
				pin.effects.append_array(copies)
				for _e in mod.effects:
					owners["pin:%d" % to].append(mod.id)

## E18-C42 (the Rivet): a pin modification with `rivet` and a chosen neighbour (its
## link) holds the two pins together: when exactly one of them fell this frame, the other
## falls at the frame's end, added to the last roll's `fallen_positions`, the end of its
## `order` and its `riveted`. Never `direct`. A rivet pulled down can pull its own partner
## (a chain); links are read by spot, so the result does not depend on save order.
static func _rivet(loadout: Dictionary, catalogue: Dictionary, rolls: Array) -> void:
	var links: Dictionary = loadout.get("pin_mod_links", {})
	var pin_mods: Dictionary = loadout.get("pin_mods", {})
	var pairs: Array = []
	var spots: Array = links.keys().map(func(k): return int(k))
	spots.sort()
	for from in spots:
		var to := int(links.get(from, links.get(str(from), 0)))
		var mod := item(catalogue, String(pin_mods.get(from, pin_mods.get(str(from), ""))))
		if bool(mod.get("rivet", false)) and to in Rules.NEIGHBOURS.get(from, []):
			pairs.append([from, to])
	if pairs.is_empty():
		return
	var up := Rules.standing_after(rolls) # W21-2: a regrown pin that still stands is up
	var down := {}
	for p in range(1, 11):
		if not up.has(p):
			down[p] = true
	var last: Dictionary = rolls[-1]
	var pulled := true
	while pulled:
		pulled = false
		for pair in pairs:
			if down.has(pair[0]) == down.has(pair[1]):
				continue
			var other: int = pair[1] if down.has(pair[0]) else pair[0]
			down[other] = true
			last.fallen_positions.append(other)
			last["order"] = last.get("order", []) + [other]
			last["riveted"] = last.get("riveted", []) + [other]
			pulled = true

## A value kept by rack spot or roll, whose keys a save turns into strings.
static func _at(by: Dictionary, key: int, otherwise: Variant) -> Variant:
	return by.get(key, by.get(str(key), otherwise))

static func build(loadout: Dictionary, catalogue: Dictionary, reports: Array, extras: Dictionary = {}, context: Dictionary = {}, reference_roll: Dictionary = {}) -> Dictionary:
	var errors: Array[String] = []
	var honey: Dictionary = context.get("honey", {})
	if reference_roll.is_empty() and not is_complete(reports, bool(context.get("single_roll", false))):
		errors.append("frame is not complete")
	var pins: Array = []
	var owners := {}
	var relays: Array = [] # E18-C42: spots whose pin's topples count as the ball's own
	var pin_mods: Dictionary = loadout.get("pin_mods", {})
	for position in range(1, 11):
		var pin_id: String = loadout.pins.get(position, loadout.pins.get(str(position), ""))
		var pin := item(catalogue, pin_id)
		if pin.is_empty() or pin.category != "pin":
			errors.append("unknown pin item at %d: %s" % [position, pin_id])
			continue
		var effects: Array = pin.effects.duplicate(true)
		var effect_owners: Array = pin.effects.map(func(_e): return pin.id)
		var mod_id: String = pin_mods.get(position, pin_mods.get(str(position), ""))
		var weight := {} # W20-6: the modification's physics, for the pin's mass
		if not mod_id.is_empty():
			var mod := item(catalogue, mod_id)
			weight = mod
			if mod.is_empty() or mod.category != "pin_mod":
				errors.append("unknown pin modification at %d: %s" % [position, mod_id])
			else:
				effects.append_array(mod.effects.duplicate(true))
				for _e in mod.effects:
					effect_owners.append(mod.id)
		owners["pin:%d" % position] = effect_owners
		var pin_growth: Dictionary = loadout.get("pin_growth", {})
		var sticky: Variant = honey.get(position, honey.get(str(position)))
		if sticky != null and int(sticky) > 0: # W21-2: a honeyed pin pays as it falls
			effects.append({"op": "add_value", "amount": int(sticky), "trigger": "fallen", "scope": "frame", "condition": {"honeyed": true}})
			effect_owners.append(HONEY)
		pins.append({"position": position, "item_id": pin.id, "effects": effects,
			"growth": int(pin_growth.get(position, pin_growth.get(str(position), 0)))})
		if sticky != null:
			pins[-1]["honey"] = int(sticky)
		var pin_charge: Dictionary = loadout.get("pin_charge", {}) # E18-C42: the Boiler Pin's store
		var stored := int(pin_charge.get(position, pin_charge.get(str(position), 0)))
		if stored > 0:
			pins[-1]["charge"] = stored
		if bool(pin.get("relays_direct", false)): # E18-C42: the Detonator Pin
			relays.append(position)
		if not mod_id.is_empty():
			pins[-1]["modified"] = true
		# E18-C50: the frames it has stood here (Ivy), its falls' draws (Clover), its kinds (Graft).
		var rooted := int(_at(loadout.get("pin_rooted", {}), position, 0))
		if rooted > 0:
			pins[-1]["rooted"] = rooted
		var luck: Array = _at(context.get("luck", {}), position, [])
		if not luck.is_empty():
			pins[-1]["luck"] = luck.map(func(d): return int(d))
		if bool(weight.get("grafts", false)):
			var kin := String(_at(loadout.pins, int(_at(loadout.get("pin_mod_links", {}), position, 0)), ""))
			if not kin.is_empty() and kin != pin.id:
				pins[-1]["also"] = [kin]
		# W20-6 (E18-C43): the pin's mass against Wood's (its material and its modification).
		var mass := float(ItemPhysics.pin(pin, weight).mass_scale)
		if absf(mass - 1.0) > 1e-9:
			pins[-1]["mass"] = snappedf(mass, 0.0001)
		# E18-C22: a pin that resists Dull Pins keeps its full Value.
		if "boss_rule.dull_pins" in pin.get("resists", []):
			pins[-1]["unscaled"] = true
	_spread(loadout, catalogue, pins, owners, errors)
	for pin in pins: # E18-C50: Evergreen, once every effect the pin has is on it
		if bool(item(catalogue, String(_at(pin_mods, int(pin.position), ""))).get("evergreen", false)):
			var own := Seasons.best(pin.effects, String(context.get("season", "")))
			if not own.is_empty():
				pin["season"] = own
	var rolls: Array = []
	if not reference_roll.is_empty(): rolls.append(reference_roll)
	var heat := int(loadout.get("heat", 0)) # E18-C42: rolls in a row with a heat item
	for report in reports:
		var result: Dictionary = report.roll_result
		if not Rules.trusted: # W19-12b
			errors.append_array(Contracts.validate_result_for_launch(report.launch, result))
			errors.append_array(Contracts.validate_log_for_result(result, report.knockdown_log))
		var ball := item(catalogue, str(result.get("ball_id", "")))
		if ball.is_empty() or ball.category != "ball":
			errors.append("unknown ball item: %s" % str(result.get("ball_id")))
			continue
		var effects: Array = ball.effects.duplicate(true)
		var effect_owners: Array = ball.effects.map(func(_e): return ball.id)
		for extra_id in extras.get(int(result.roll_index), []):
			var extra := item(catalogue, extra_id)
			if extra.is_empty() or extra.category not in ["consumable", "ball_mod"]:
				errors.append("unknown tactical item or ball modification: %s" % extra_id)
				continue
			effects.append_array(extra.effects.duplicate(true))
			for _e in extra.effects:
				effect_owners.append(extra.id)
		owners["roll:%d" % int(result.roll_index)] = effect_owners
		rolls.append({"roll_index": int(result.roll_index), "ball_id": ball.id, "fallen_positions": result.fallen_positions.duplicate(),
			"accuracy": result.accuracy, "effects": effects, "first_direct": first_direct(report.knockdown_log), "last_fallen": last_fallen(report.knockdown_log), "first_fallen": first_fallen(report.knockdown_log),
			"curved": Lane.is_curved(float(report.launch.spin)),
			"order": knockdown_order(report.knockdown_log, result.fallen_positions), "direct": knockdown_order(report.knockdown_log, result.fallen_positions, true, relays)})
		# E18-C42: heat. A roll thrown with a heat item (the ball, its modification or a
		# tactical card; `heat` is its overheat limit) counts one more in a row; reaching
		# the lowest limit overheats it and the count starts again. Any other roll ends it.
		var limits: Array = [ball] + extras.get(int(result.roll_index), []).map(func(id): return item(catalogue, id))
		limits = limits.filter(func(i): return int(i.get("heat", 0)) > 0).map(func(i): return int(i.heat))
		if limits.is_empty():
			heat = 0
		else:
			heat += 1
			rolls[-1]["heat"] = heat
			if heat >= limits.min():
				rolls[-1]["overheat"] = true
				heat = 0
		# E18-C22: the thrown card's growth (the modifications it has carried).
		var roll_growth: Dictionary = loadout.get("roll_growth", {})
		var grown := int(roll_growth.get(int(result.roll_index), roll_growth.get(str(int(result.roll_index)), 0)))
		if grown > 0:
			rolls[-1]["growth"] = grown
		var years := int(_at(loadout.get("roll_years", {}), int(result.roll_index), 0)) # E18-C50: the Heartwood Ball's
		if years > 0:
			rolls[-1]["years"] = years
		for flag in ["rebounded", "left_side", "gutter"]: # W20-6: a gutter ball (the Shrapnel Coat's tradeoff)
			if bool(report.knockdown_log.get(flag, false)):
				rolls[-1][flag] = true
		# W20-6 (E18-C43): the thrown ball's mass against the House ball's, the pins blasts
		# felled and how many blasts the roll had.
		if report.knockdown_log.has("mass"):
			rolls[-1]["mass"] = float(report.knockdown_log.mass)
		var blast_felled := blasted(report.knockdown_log, result.fallen_positions)
		if not blast_felled.is_empty():
			rolls[-1]["blasted"] = blast_felled
		var pulled: Array = knockdown_order(report.knockdown_log, result.fallen_positions).filter(func(p): return report.knockdown_log.knockdowns.any(func(e): return int(e.position) == p and e.cause == "vine"))
		if not pulled.is_empty(): # W21-2: the pins a vine pulled down
			rolls[-1]["vined"] = pulled
		if int(result.roll_index) == 2 and not context.get("regrown", []).is_empty(): # W21-2
			rolls[-1]["regrown"] = context.regrown.map(func(p): return int(p))
		if not Array(report.knockdown_log.get("blasts", [])).is_empty():
			rolls[-1]["blasts"] = report.knockdown_log.blasts.size()
		# E18-C25: a roll thrown with a ball modification (for `unmodified`).
		if extras.get(int(result.roll_index), []).any(func(id): return String(item(catalogue, id).get("category", "")) == "ball_mod"):
			rolls[-1]["modified"] = true
	if errors.is_empty() and not rolls.is_empty():
		_rivet(loadout, catalogue, rolls)
	var charms: Array = []
	var charm_growth: Array = loadout.get("charm_growth", [])
	var asleep: Array = loadout.get("charm_asleep", [])
	for i in loadout.charms.size():
		var charm_id: String = loadout.charms[i]
		var charm := item(catalogue, charm_id)
		if charm.is_empty() or charm.category != "charm":
			errors.append("unknown Charm item: %s" % charm_id)
			continue
		charms.append({"item_id": charm.id, "effects": charm.effects.duplicate(true), "growth": int(charm_growth[i]) if i < charm_growth.size() else 0})
		if i < asleep.size() and bool(asleep[i]): # E18-C49: Hibernation
			charms[-1]["asleep"] = true
	var frame_context := {"match_frame": int(context.get("match_frame", 1)), "strike_streak": int(context.get("strike_streak", 0))}
	for key in ["match_score", "match_target"]:
		if context.has(key):
			frame_context[key] = int(context[key])
	if int(context.get("sold_count", 0)) > 0: # E18-C28: Scrap Pile's count
		frame_context["sold_count"] = int(context.sold_count)
	if int(context.get("money", 0)) > 0: # E18-C31: the Coffer Pin's count
		frame_context["money"] = int(context.money)
	if int(context.get("decree", 0)) > 0: # E18-C32: Royal Decree's spot
		frame_context["decree"] = int(context.decree)
	if int(context.get("keg", 0)) > 0: # W20-9: the Powder Keg's spot
		frame_context["keg"] = int(context.keg)
	if int(loadout.get("powder", 0)) > 0: # W20-10: the run's blast store (Powder Room)
		frame_context["powder"] = int(loadout.powder)
	if not String(context.get("season", "")).is_empty(): # E18-C50
		frame_context["season"] = String(context.season)
	if int(context.get("harvest", 0)) > 0:
		frame_context["harvest"] = int(context.harvest)
	if context.has("lane_condition"):
		frame_context["lane_condition"] = String(context.lane_condition)
	if context.has("pin_value_scale") and float(context.pin_value_scale) < 1.0:
		frame_context["pin_value_scale"] = float(context.pin_value_scale)
	if not context.get("rival_rules", []).is_empty():
		frame_context["rival_rules"] = context.rival_rules.duplicate()
	# E18-C42: this match's earlier banks, the kind of match, and a bank floor already used.
	if not context.get("match_banks", []).is_empty():
		frame_context["match_banks"] = Array(context.match_banks).map(func(b): return int(b))
	if not String(context.get("match_kind", "")).is_empty():
		frame_context["match_kind"] = String(context.match_kind)
	for key in ["single_roll", "first_pin_required", "silence", "charm_freeze", "fading", "direct_only", "floor_used"]: # E18-C29: One and Done, Court Order; E18-C34: Spectral's; E18-C41: Blast Doors; E18-C42: a bank floor
		if bool(context.get(key, false)):
			frame_context[key] = true
	if context.has("mult_cap"): # E18-C29: Mult Cap
		frame_context["mult_cap"] = int(context.mult_cap)
	var frame := {"schema_version": 2, "pins": pins, "rolls": rolls, "charms": charms, "context": frame_context}
	if errors.is_empty() and not Rules.trusted:
		errors.append_array(Rules.validate(frame))
	if not errors.is_empty():
		return {"ok": false, "errors": errors}
	# owners: event source ("pin:3", "roll:1") -> item id behind each effect, for the log.
	return {"ok": true, "frame": frame, "owners": owners}
