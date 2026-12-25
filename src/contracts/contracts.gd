extends RefCounted
## JSON-compatible contracts; no scene, physics, presentation or RNG dependencies.
const SCHEMA_ROOT = "res://content/schemas/"

static func read_json(path: String) -> Variant:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return parser.data

## W19-12b: each schema parsed once (a frame built validates its reports against
## three; the balance simulations build millions), read only, never changed.
static var _schemas := {}

static func validate(kind: String, record: Variant) -> Array[String]:
	var errors: Array[String] = []
	if kind not in ["catalogue", "launch", "roll_result", "knockdown_log"]:
		errors.append("Unknown contract: " + kind)
		return errors
	if not _schemas.has(kind):
		_schemas[kind] = read_json(SCHEMA_ROOT + kind + ".schema.json")
	var schema = _schemas[kind]
	if not schema is Dictionary:
		errors.append("Missing or invalid schema: " + kind)
		return errors
	_check(schema, record, "$", errors)
	if not errors.is_empty():
		return errors
	if kind == "catalogue":
		_catalogue(record.items, int(record.schema_version), errors)
	elif kind == "roll_result":
		var seen := {}
		for position in record.fallen_positions:
			if seen.has(int(position)):
				errors.append("Duplicate fallen position: " + str(position))
			seen[int(position)] = true
	elif kind == "knockdown_log":
		_knockdown_log(record, errors)
	elif kind == "launch":
		var length_squared: float = record.direction_x * record.direction_x + record.direction_forward * record.direction_forward
		if absf(length_squared - 1.0) > 0.0001:
			errors.append("Launch direction must be a normalized forward vector")
	return errors

static func validate_result_for_launch(launch: Variant, result: Variant) -> Array[String]:
	var errors := validate("launch", launch)
	errors.append_array(validate("roll_result", result))
	if not errors.is_empty(): return errors
	for key in ["launch_id", "ball_id", "roll_index"]:
		if launch[key] != result[key]: errors.append("Result does not match launch: " + key)
	return errors

## A knockdown log must credit exactly the result's fallen pins for the same roll.
static func validate_log_for_result(result: Variant, knockdown_log: Variant) -> Array[String]:
	var errors := validate("roll_result", result)
	errors.append_array(validate("knockdown_log", knockdown_log))
	if not errors.is_empty(): return errors
	for key in ["launch_id", "ball_id", "roll_index"]:
		if knockdown_log[key] != result[key]: errors.append("Log does not match result: " + key)
	var credited: Array = knockdown_log.knockdowns.map(func(entry): return int(entry.position))
	var fallen: Array = result.fallen_positions.map(func(position): return int(position))
	credited.sort()
	fallen.sort()
	if credited != fallen: errors.append("Log knockdowns differ from result fallen_positions")
	return errors

static func _knockdown_log(record: Dictionary, errors: Array[String]) -> void:
	var seen := {}
	var previous_tick := -1
	for index in record.knockdowns.size():
		var entry: Dictionary = record.knockdowns[index]
		var position := int(entry.position)
		if seen.has(position): errors.append("Pin credited twice: " + str(position))
		seen[position] = true
		if int(entry.sequence) != index + 1: errors.append("Knockdown sequence must count 1..n in order")
		if int(entry.tick) < previous_tick: errors.append("Knockdown ticks must not decrease")
		previous_tick = int(entry.tick)
		var source := int(entry.source_position)
		var depth := int(entry.chain_depth)
		match entry.cause:
			"ball":
				if source != 0 or depth != 1: errors.append("Ball knockdown must be depth 1 without source pin")
			"pin":
				if source == 0 or source == position or depth < 2: errors.append("Pin knockdown needs another source pin and depth >= 2")
			"environment":
				if source != 0 or depth != 0: errors.append("Environment knockdown has no source or depth")
			"blast": # W20-6 (E18-C43): from the pin at the blast's centre, or 0 for a point
				if source == position or depth != 1 or not entry.has("blast"): errors.append("Blast knockdown is depth 1, names its blast, and is not its own source")
			"vine": # W21-2 (E18-C48): from the pin it was tied to
				if source == 0 or source == position or depth < 1: errors.append("A vine's knockdown names the pin it was tied to")
		# W20-6: the blast a pin fell to (directly or through the pins it moved), one of the roll's.
		if entry.has("blast") and int(entry.blast) > record.get("blasts", []).size(): errors.append("Knockdown names a blast the roll did not have")
	for blast in record.get("blasts", []):
		if int(blast.source_position) in blast.moved.map(func(p): return int(p)): errors.append("A blast does not move its own centre pin")
		if blast.kind in ["contact", "fall", "chain"] and int(blast.source_position) == 0: errors.append("A blast at a pin names it")
		if blast.kind == "gutter" and int(blast.source_position) != 0: errors.append("A blast beside the gutter has no centre pin")
	for position in record.standing:
		if seen.has(int(position)): errors.append("Pin both standing and credited: " + str(position))
		seen[int(position)] = true
	for entry in record.knockdowns:
		if int(entry.source_position) > 0 and not seen.has(int(entry.source_position)): errors.append("Knockdown source pin was not racked")
	if record.gutter and record.knockdowns.any(func(e): return not e.has("blast")): errors.append("Gutter ball cannot credit pinfall (only what a blast felled)")
	if not record.gutter and not record.voided_positions.is_empty(): errors.append("Only a gutter ball voids pinfall")
	for position in record.voided_positions:
		if int(position) not in record.standing.map(func(p): return int(p)): errors.append("Voided pins are respotted standing")
	if not record.target_crossed and record.target_offset != 0: errors.append("Uncrossed target has no offset")

static func _check(schema: Dictionary, value: Variant, path: String, errors: Array[String]) -> void:
	# DC-R1: a field of more than one form (first_fallen: an id or a rack spot).
	if schema.has("anyOf"):
		for option in schema.anyOf:
			var trial: Array[String] = []
			_check(option, value, path, trial)
			if trial.is_empty(): return
		errors.append(path + ": matches none of its allowed forms")
		return
	var kind: String = schema.type
	var numeric := typeof(value) in [TYPE_INT, TYPE_FLOAT]
	var valid := false
	match kind:
		"object": valid = value is Dictionary
		"array": valid = value is Array
		"string": valid = value is String
		"boolean": valid = typeof(value) == TYPE_BOOL
		"number": valid = numeric and is_finite(float(value))
		"integer": valid = numeric and is_finite(float(value)) and float(value) == floor(float(value))
	if not valid:
		errors.append(path + ": expected " + kind)
		return
	if schema.has("enum") and not _in_enum(value, schema["enum"]):
		errors.append(path + ": unsupported value " + str(value))
	match kind:
		"object":
			for key in schema.get("required", []):
				if not value.has(key): errors.append(path + ": missing " + key)
			for key in value:
				if not schema.properties.has(key):
					errors.append(path + ": unknown field " + str(key))
				else:
					_check(schema.properties[key], value[key], path + "." + key, errors)
		"array":
			if value.size() < schema.get("minItems", 0) or value.size() > schema.get("maxItems", 1000):
				errors.append(path + ": invalid item count")
			for i in value.size(): _check(schema.items, value[i], path + "[" + str(i) + "]", errors)
		"string":
			if value.length() < schema.get("minLength", 0): errors.append(path + ": empty string")
			if schema.has("pattern"):
				var regex := RegEx.new()
				regex.compile(schema.pattern)
				if regex.search(value) == null: errors.append(path + ": invalid stable ID")
		"number", "integer":
			if value < schema.get("minimum", -INF) or value > schema.get("maximum", INF):
				errors.append(path + ": number outside contract bounds")

## Schemas decode numbers as floats; engine-built records may hold ints. Compare
## numbers by value, everything else by type and value (true never equals 1).
static func _in_enum(value: Variant, options: Array) -> bool:
	var numeric := typeof(value) in [TYPE_INT, TYPE_FLOAT]
	for option in options:
		if numeric and typeof(option) in [TYPE_INT, TYPE_FLOAT]:
			if float(option) == float(value): return true
		elif typeof(option) == typeof(value) and option == value:
			return true
	return false

## Catalogue v2 (E13, ADR 008) adds effect conditions, per-count scaling, the
## first-direct-pin retrigger, match-end growth and item physics profiles; a v1
## catalogue may use none of them.
const V2_TRIGGERS := ["match_end", "sold"]
const V2_OPS := ["retrigger", "transform", "copy_right", "copy_neighbour", "copy_left", "retrigger_bonus", "copy_previous", "toppled_value", "crack", "charge", "bank_floor", "lose_value", "bank_share"] # W20-10: lose_value; E18-C50: bank_share
## E18-C42 (W20-5): Foundry's item keys and each new op's owners, trigger and whole range.
const FOUNDRY_KEYS := ["relays_direct", "uncrackable", "rivet", "heat"]
## W21-2 (E18-C48): Nature's item keys (honey, regrowth); W21-9 (E18-C50): a ball that comes
## back to the hand after a strike, a pin that wanders, a graft, an evergreen modification
## and a Charm that keeps honey; and what NATURE_TRUE ones belong to.
const NATURE_KEYS := ["honeys", "regrows", "returns", "wanders", "grafts", "evergreen", "keeps_honey"]
const NATURE_TRUE := {"regrows": ["pin", "charm"], "returns": ["ball"], "wanders": ["pin"], "grafts": ["pin_mod"], "evergreen": ["pin_mod"]}
const SHAPED := {"toppled_value": [THROWN, "ball", 0, 99], "crack": [["pin", "pin_mod"], "fallen", 1, 100],
	"charge": [["pin", "pin_mod"], "standing", 1, 1000000], "bank_floor": [["charm"], "charm", 1, 100],
	"bank_share": [["charm"], "charm", 1, 100]}
## E18-C35: a retrigger's owner and its targets (the first is the default): what is
## thrown (ball, ball modification, tactical card) on "ball", a pin or its modification
## on "fallen" (the next pin down), a Charm on "charm".
const RETRIGGER_TARGETS := {"ball": ["first_direct", "last_fallen", "direct", "first_roll"], "fallen": ["next_fallen"], "charm": ["first_fallen", "last_fallen"]}
const THROWN := ["ball", "ball_mod", "consumable"]
## E18-C21: neighbour counts and conditions belong to pins and pin modifications.
const NEIGHBOUR_PER := ["fallen_neighbours", "standing_neighbours", "modified_neighbours"]

static func _catalogue(items: Array, version: int, errors: Array[String]) -> void:
	var ids := {}
	for item in items:
		if version < 2:
			var uses_v2: bool = item.has("physics") or item.has("reach") or item.has("resists") or item.has("mends") or (FOUNDRY_KEYS + NATURE_KEYS).any(func(k): return item.has(k)) or item.effects.any(func(e): return e.has("condition") or e.has("per") or e.op in V2_OPS or e.trigger in V2_TRIGGERS)
			if uses_v2: errors.append(item.id + ": conditions, scaling, retriggers, growth and physics need catalogue v2")
		if item.has("physics"):
			# E18-C14: a ball modification may carry what it brings to its ball's roll;
			# E18-C17: a tactical card played with a throw may scale that roll's hook.
			# W19-9a (E18-C40): a Charm's only physics is the Ouija Ball's auto_hook.
			# W20-6 (E18-C43): a pin modification's weight (Lead Weight), and Chain Reaction's blast.
			if item.category not in ["ball", "pin", "ball_mod", "pin_mod", "consumable", "charm"]: errors.append(item.id + ": only balls, pins, modifications, tactical cards and Charms have physics profiles")
			if item.category == "charm" and item.physics.keys() != ["chain_blast"] and (item.physics.keys() != ["auto_hook"] or float(item.physics.auto_hook) <= 0.0 or float(item.physics.auto_hook) > 1.0):
				errors.append(item.id + ": a Charm's physics is auto_hook alone, a spin above 0 and at most 1 (W19-9a), or chain_blast alone (E18-C43)")
			if item.category == "pin_mod" and item.physics.keys() != ["mass_scale"]:
				errors.append(item.id + ": a pin modification's physics is mass_scale alone (E18-C43)")
			if item.category == "ball_mod" and item.physics.keys().any(func(k): return k not in ["gutter_rebound", "spin_response", "mass_scale", "drift_hold", "phase_first", "phase_roll", "gutter_burst", "mill_hold", "slag_hold", "honey_reach", "thorn_hold", "moss_hold"]):
				errors.append(item.id + ": a ball modification's physics is gutter_rebound, spin_response, mass_scale, drift_hold, phasing, gutter_burst, mill_hold, slag_hold, honey_reach, thorn_hold or moss_hold (E18-C24, E18-C35, E18-C43, E18-C45, E18-C48, E18-C50)")
			# W20-6: a ball's speed, rack-following mass, blast at first contact and split; a
			# pin's blast when it falls.
			for key in ["speed_scale", "rack_mass", "contact_burst", "split", "strike_mass"]:
				if item.physics.has(key) and item.category != "ball": errors.append(item.id + ": %s belongs to a ball" % key)
			if item.physics.has("strike_mass") and float(item.physics.strike_mass.max) <= float(item.physics.get("mass_scale", 1.0)): errors.append(item.id + ": strike_mass grows the ball's own mass, up to more than it")
			if item.physics.has("burst") and item.category != "pin": errors.append(item.id + ": a blast when it falls belongs to a pin")
			if item.physics.has("gutter_burst") and item.category != "ball_mod": errors.append(item.id + ": the blast beside the gutter belongs to a ball modification")
			if item.physics.has("chain_blast") and item.category != "charm": errors.append(item.id + ": Chain Reaction's blast belongs to a Charm")
			if item.physics.has("drift_hold") and item.category != "ball_mod": errors.append(item.id + ": the drift hold belongs to a ball modification")
			# W20-8 (E18-C45): the Flux Coat's holds against Foundry's lanes (the Rolling
			# Mill's grooves, the Slag Heap's lumps), as True Rail's against Warped Boards.
			# E18-C50: and Moss Wrap's against Nature's (the Thorns, the Moss).
			for key in ["mill_hold", "slag_hold", "thorn_hold", "moss_hold"]:
				if item.physics.has(key) and (item.category != "ball_mod" or item.physics[key] != true): errors.append(item.id + ": %s is true on a ball modification" % key)
			if item.category == "consumable" and item.physics.keys().any(func(k): return k not in ["spin_response", "mass_scale", "oil_hold", "phase_first", "phase_roll", "float", "honey_off"]):
				errors.append(item.id + ": a tactical card's physics is spin_response, mass_scale, oil_hold, phasing, float or honey_off (E18-C27, E18-C35, W19-9a, E18-C48)")
			# W21-2: Beeswax's reach (a ball modification's) and Smoker's roll without honey (a card's).
			if item.physics.has("honey_reach") and item.category != "ball_mod": errors.append(item.id + ": honey_reach belongs to a ball modification")
			if item.physics.has("honey_off") and (item.category != "consumable" or item.physics.honey_off != true): errors.append(item.id + ": honey_off is true on a tactical card")
			# W19-9a: a floating throw (Apparition) cannot hook, so it scales no hook.
			if item.physics.has("float") and (item.category != "consumable" or item.physics.has("spin_response")): errors.append(item.id + ": only a tactical card floats its throw, and a floating ball has no hook to scale")
			if item.physics.has("oil_hold") and item.category not in ["ball", "consumable"]: errors.append(item.id + ": only a ball, or a tactical card for its throw, plays the lane as House Oil")
			# E18-C35: phasing (the thrown ball passes through the first pin it meets, on
			# every roll or on phase_roll's) and a phantom pin (the ball always passes through).
			if (item.physics.has("phase_first") or item.physics.has("phase_roll")) and item.category not in THROWN: errors.append(item.id + ": phasing belongs to what is thrown")
			if item.physics.has("phase_roll") and not bool(item.physics.get("phase_first", false)): errors.append(item.id + ": phase_roll times a phase_first")
			if item.physics.has("phantom") and item.category != "pin": errors.append(item.id + ": only a pin is a phantom")
			if item.physics.has("gutter_rebound") and item.category != "ball_mod": errors.append(item.id + ": the gutter rebound belongs to a ball modification")
			if item.category == "pin" and item.physics.has("spin_response"): errors.append(item.id + ": pins have no spin response")
			if item.category == "ball" and item.physics.has("bounce"): errors.append(item.id + ": ball bounce is fixed")
		# E18-C21: Spread's reach (its modification also works on one neighbour the player picks).
		if item.has("reach") and item.category != "pin_mod": errors.append(item.id + ": only a pin modification reaches a neighbour")
		# E18-C22: what an item can resist: a pin, Dull Pins; a modification, Rust.
		for rule in item.get("resists", []):
			var ok_rule: bool = (item.category == "pin" and rule == "boss_rule.dull_pins") or (item.category in ["pin_mod", "ball_mod"] and rule == "boss_rule.rust")
			if not ok_rule: errors.append(item.id + ": cannot resist " + str(rule))
			elif not items.any(func(i): return i.id == rule and i.category == "boss_rule"): errors.append(item.id + ": resists unknown rule " + str(rule))
		# E18-C26: what mends a modification through Rust: a pin its own, a pin
		# modification its neighbours' (and then it must itself resist Rust).
		if item.has("mends"):
			if item.mends == "own" and item.category != "pin": errors.append(item.id + ": only a pin mends its own modification")
			elif item.mends == "neighbours" and (item.category != "pin_mod" or "boss_rule.rust" not in item.get("resists", [])):
				errors.append(item.id + ": only a pin modification that resists Rust mends its neighbours'")
			elif item.mends not in ["own", "neighbours"]: errors.append(item.id + ": mends is own or neighbours")
		# E18-C42: relaying hits and never cracking are a pin's; a rivet is a reaching pin
		# modification's (its chosen neighbour is the pin it holds); heat is what is thrown.
		for key in ["relays_direct", "uncrackable"]:
			if item.has(key) and (item.category != "pin" or item[key] != true): errors.append(item.id + ": %s is true on a pin" % key)
		if item.has("rivet") and (item.category != "pin_mod" or item.rivet != true or item.get("reach", "") != "chosen_neighbour"):
			errors.append(item.id + ": a rivet is a pin modification that reaches its chosen neighbour")
		if item.has("heat") and (item.category not in THROWN or not (item.heat is float or item.heat is int) or item.heat != floor(item.heat) or item.heat < 2 or item.heat > 10):
			errors.append(item.id + ": heat is what is thrown's overheat limit, 2-10 rolls in a row")
		# W21-2: what sends bees to the leave (a pin that falls on roll 1, or the ball that threw
		# it), and what grows back before roll 2 (a pin).
		if item.has("honeys") and item.category not in ["pin", "ball"]: errors.append(item.id + ": honeys belongs to a pin or a ball")
		for key in NATURE_TRUE: # E18-C50 (and regrows on a Charm: one fallen pin a frame, Wildwood)
			if item.has(key) and (item.category not in NATURE_TRUE[key] or item[key] != true): errors.append(item.id + ": %s is true on a %s" % [key, " or a ".join(NATURE_TRUE[key])])
		if item.has("grafts") and item.get("reach", "") != "chosen_neighbour": errors.append(item.id + ": a graft reaches its chosen neighbour")
		if item.has("keeps_honey") and item.category != "charm": errors.append(item.id + ": keeps_honey belongs to a Charm")
		if item.effects.any(func(e): return e.op in ["copy_right", "copy_left"]) and (item.category != "charm" or item.effects.size() != 1):
			errors.append(item.id + ": a copy is a Charm's only effect")
		if ids.has(item.id): errors.append("Duplicate item ID: " + item.id)
		ids[item.id] = true
		if not item.id.begins_with(item.category + "."): errors.append(item.id + ": ID prefix must match category")
		if item.resale_price > item.purchase_price: errors.append(item.id + ": resale exceeds purchase")
		if item.rarity == "legendary" and item.pool_weight != 0: errors.append(item.id + ": legendary is reward-only")
		if item.unlock.kind == "initial" and not item.unlock.prerequisites.is_empty(): errors.append(item.id + ": initial unlock cannot have prerequisites")
		if item.unlock.kind != "initial" and item.unlock.prerequisites.is_empty(): errors.append(item.id + ": locked item needs prerequisites")
		for effect in item.effects:
			var allowed := {"pin": ["fallen", "standing", "after_bank"], "ball": ["ball", "after_bank"], "charm": ["charm", "after_bank", "match_end", "sold"]}
			if effect.trigger == "sold" and (effect.op != "payout" or effect.has("per") or effect.has("condition")): errors.append(item.id + ": a sale pays only an unconditional, unscaled payout")
			if allowed.has(item.category) and effect.trigger not in allowed[item.category]: errors.append(item.id + ": effect trigger does not match category")
			if effect.op not in ["payout", "grow_value"] and effect.trigger == "after_bank": errors.append(item.id + ": score mutation cannot follow banking")
			if effect.op == "multiply_mult" and effect.amount <= 0: errors.append(item.id + ": multiplier must be positive")
			if effect.trigger == "match_end" and effect.op != "grow_value": errors.append(item.id + ": only growth happens at match end")
			if effect.op in ["retrigger", "retrigger_bonus"]:
				# E18-C35: from what is thrown, a pin (the next pin down) or a Charm.
				var owner_ok: bool = (item.category in THROWN and effect.trigger == "ball") or (effect.op == "retrigger" and ((item.category in ["pin", "pin_mod"] and effect.trigger == "fallen") or (item.category == "charm" and effect.trigger == "charm")))
				if not owner_ok or effect.amount != floor(effect.amount) or effect.amount < 1 or effect.amount > 8: errors.append(item.id + ": a retrigger is 1-8 repeats from what is thrown, a pin or a Charm")
				if effect.has("per"): errors.append(item.id + ": a retrigger does not scale")
				if effect.op == "retrigger" and effect.trigger == "fallen" and effect.get("target") != "next_fallen": errors.append(item.id + ": a pin's retrigger repeats the next pin down (target next_fallen)")
			if effect.has("target") and (effect.op != "retrigger" or effect.target not in RETRIGGER_TARGETS.get(effect.trigger, [])): errors.append(item.id + ": unknown retrigger target")
			if effect.has("limit") and (effect.op != "retrigger" or effect.get("target") not in ["direct", "first_roll"]): errors.append(item.id + ": limit caps a direct or first_roll retrigger")
			if effect.op == "copy_previous" and (item.category != "pin" or effect.trigger != "fallen" or effect.amount != 1 or effect.has("per")):
				errors.append(item.id + ": copy_previous is a pin's unscaled fallen effect of amount 1")
			if effect.get("condition", {}).has("felled_roll") and (item.category not in ["pin", "pin_mod"] or effect.trigger != "fallen"):
				errors.append(item.id + ": felled_roll belongs to a pin's fallen effects")
			# E18-C42: Foundry's ops, each unscaled on its owners and trigger.
			if SHAPED.has(effect.op):
				var shape: Array = SHAPED[effect.op]
				if item.category not in shape[0] or effect.trigger != shape[1] or effect.amount != floor(effect.amount) or effect.amount < shape[2] or effect.amount > shape[3] or effect.has("per"):
					errors.append(item.id + ": %s is a whole %d-%d on the %s effect of a %s, unscaled" % [effect.op, shape[2], shape[3], shape[1], " or ".join(shape[0])])
			# W20-10 (E18-C47): a Value loss is a Charm's, as Momentum's (its count may scale it).
			if effect.op == "lose_value" and (item.category != "charm" or effect.trigger != "charm" or effect.amount <= 0):
				errors.append(item.id + ": lose_value is a Charm's loss of a positive amount")
			if effect.get("condition", {}).has("felled_direct") and (item.category not in ["pin", "pin_mod"] or effect.trigger != "fallen"):
				errors.append(item.id + ": felled_direct belongs to a pin's fallen effects")
			# W20-6 (E18-C43): a blast's pin, and a pin heavier than Wood, are a pin's facts.
			if effect.get("condition", {}).has("felled_blast") and (item.category not in ["pin", "pin_mod"] or effect.trigger != "fallen"):
				errors.append(item.id + ": felled_blast belongs to a pin's fallen effects")
			if effect.get("condition", {}).has("heavy_pin") and item.category not in ["pin", "pin_mod"]:
				errors.append(item.id + ": heavy_pin belongs to a pin's effects")
			var per_kind := String(effect.get("per", "")).get_slice(":", 0)
			if per_kind == "charge" and item.category not in ["pin", "pin_mod"]: errors.append(item.id + ": charge counts a pin's own store")
			if per_kind == "heat" and item.category not in THROWN: errors.append(item.id + ": heat counts what is thrown's rolls in a row")
			# E18-C50: seasons are anyone's; luck, counted falls and the counts an owner keeps are not.
			var when: Dictionary = effect.get("condition", {})
			var grows: Callable = func(e: Dictionary) -> bool: return e.op == "grow_value" and not e.has("condition") and not e.has("per")
			if when.has("chance") and (item.category != "pin" or effect.trigger != "fallen"): errors.append(item.id + ": chance is a fall's luck, on a pin's fallen effects")
			if when.has("nth_fall") and (item.category != "pin" or effect.trigger != "fallen" or not item.effects.any(func(e): return grows.call(e) and e.trigger == "fallen" and e.amount == 1)):
				errors.append(item.id + ": nth_fall counts the falls of a pin that grows 1 with each")
			if when.has("growth_min") and (item.category not in ["pin", "charm"] or not item.effects.any(func(e): return e.op == "grow_value")): errors.append(item.id + ": growth_min needs growth of its own")
			if per_kind == "years" and item.category != "ball": errors.append(item.id + ": years counts a ball card's time in the deck")
			if per_kind == "rooted" and item.category != "pin_mod": errors.append(item.id + ": rooted counts a pin modification's frames on its spot")
			if per_kind == "spot" and item.category != "pin": errors.append(item.id + ": spot is a pin's own")
			if effect.has("per_step") and (effect.op != "multiply_mult" or effect.amount != 1 or not effect.has("per") or effect.has("per_every")): errors.append(item.id + ": per_step is what each count adds to a ×1 Mult")
			if effect.has("per") and effect.op == "multiply_mult" and not effect.has("per_step"): errors.append(item.id + ": multipliers do not scale per count") # W20-6: a Mult loss may (Dead Weight)
			if effect.has("per") and effect.op == "payout" and not effect.has("per_max"): errors.append(item.id + ": a payout scales per count only with a cap (per_max)")
			if (effect.has("per_every") or effect.has("per_max")) and not effect.has("per"): errors.append(item.id + ": per_every and per_max shape a per count")
			if String(effect.get("per", "")) == "fallen_roll" and item.category not in ["ball", "ball_mod", "consumable"]: errors.append(item.id + ": fallen_roll counts a roll's own pins (balls and what is thrown with them)")
			for key in ["felled_curved", "first_hit"]:
				if effect.get("condition", {}).has(key) and (item.category not in ["pin", "pin_mod"] or effect.trigger != "fallen"):
					errors.append(item.id + ": %s belongs to a pin's fallen effects" % key)
			if effect.op in ["copy_right", "copy_left"] and (effect.trigger != "charm" or effect.amount != 1 or effect.has("per") or effect.has("condition")):
				errors.append(item.id + ": %s is an unconditional, unscaled charm effect of amount 1" % effect.op)
			if (effect.has("per") and String(effect.per) in NEIGHBOUR_PER) or effect.get("condition", {}).has("all_neighbours_fallen"):
				if item.category not in ["pin", "pin_mod"]: errors.append(item.id + ": neighbour counts and conditions belong to pins and pin modifications")
			if effect.op == "transform":
				var into: Variant = effect.get("into")
				if item.category != "pin" or effect.trigger != "fallen" or effect.amount != floor(effect.amount) or effect.amount < 1 or effect.amount > 100 or effect.has("per"):
					errors.append(item.id + ": a transform is a fallen pin's whole-percent chance (1-100), unscaled")
				if not items.any(func(i): return i.id == into and i.category == "pin") or into == item.id:
					errors.append(item.id + ": transforms into unknown pin " + str(into))
			elif effect.has("into"):
				errors.append(item.id + ": only a transform names an into pin")
			if effect.has("per") and String(effect.per).contains(":") and not String(effect.per).begins_with("fallen_at:") and not String(effect.per).begins_with("bank_streak:") and not ids.has(String(effect.per).get_slice(":", 1)) and not items.any(func(i): return i.id == String(effect.per).get_slice(":", 1)):
				errors.append(item.id + ": scales by unknown item " + String(effect.per).get_slice(":", 1))
			if effect.has("condition") and effect.trigger in ["after_bank", "match_end"]: errors.append(item.id + ": deferred effects are unconditional")
			for rule in effect.get("condition", {}).get("rule", []):
				if not items.any(func(i): return i.id == rule and i.category == "boss_rule"): errors.append(item.id + ": condition names unknown rule " + str(rule))
			# DC-R1: "self" on a pin modification is the pin it is fitted to (the Sash);
			# first_fallen may also name a rack spot (the Herald's Call: 1, the head pin).
			for key in ["last_fallen", "first_fallen"]:
				var named: Variant = effect.get("condition", {}).get(key)
				if named == null: continue
				var spot: bool = (named is float or named is int) and int(named) == named and int(named) >= 1 and int(named) <= 10
				if not spot and ((named == "self" and item.category not in ["pin", "pin_mod"]) or (named != "self" and not items.any(func(i): return i.id == named and i.category == "pin"))):
					errors.append(item.id + ": %s is \"self\" on a pin or its modification, names a catalogue pin or a rack spot" % key)
			var where: Variant = effect.get("condition", {}).get("at")
			if where != null and item.category not in ["pin", "pin_mod"]: errors.append(item.id + ": at is a pin's rack spot")
			if effect.get("condition", {}).has("slot") and item.category != "charm": errors.append(item.id + ": slot is a Charm's place in the row")
			if effect.op == "copy_neighbour" and (item.category != "pin" or effect.trigger != "fallen" or effect.amount != 1 or effect.has("per")):
				errors.append(item.id + ": copy_neighbour is a pin's unscaled fallen effect of amount 1")
			if effect.has("per") and String(effect.per).begins_with("fallen_at:"):
				var at := Array(String(effect.per).trim_prefix("fallen_at:").split(","))
				var unique := {}
				for p in at: unique[p] = true
				if unique.size() != at.size(): errors.append(item.id + ": fallen_at lists each position once")
		if item.completeness.artwork:
			for key in ["icon", "card", "rarity_treatment"]:
				if item.assets[key].is_empty(): errors.append(item.id + ": artwork marked complete without " + key)
			if item.category in ["pin", "ball"] and item.assets.in_play.is_empty(): errors.append(item.id + ": missing in-play asset")
		if item.completeness.integrated:
			for flag in item.completeness:
				if not item.completeness[flag]: errors.append(item.id + ": integrated with unfinished " + flag)
	for item in items:
		for other in item.incompatibilities:
			if other == item.id or not ids.has(other): errors.append(item.id + ": invalid incompatibility " + other)
