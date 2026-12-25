extends RefCounted
## Turns a FrameRules result into ordered, human-readable calculation steps. It only
## reads the authoritative event list: each step copies the running Pin Value and
## Mult that the resolver recorded, so presentation can never change a score.
const ADD := "+"
const TIMES := "×"
const Tactics = preload("res://src/rules/tactics.gd")
const Seasons = preload("res://src/rules/seasons.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const TextCase = preload("res://src/rules/text_case.gd")

static func grade_name(frame: Dictionary) -> String:
	var best := "miss"
	var rank := {"miss": 0, "clean": 1, "sweet": 2, "perfect": 3}
	for roll in frame.rolls:
		if rank[roll.accuracy] > rank[best]:
			best = roll.accuracy
	return best

## names: optional {item_id: display name}. owners: optional FrameBuilder map of
## event source ("pin:3", "roll:1") -> item id per effect, so tactical cards and
## modifications are named rather than the pin or ball that carries them.
static func steps(result: Dictionary, frame: Dictionary, names: Dictionary = {}, owners: Dictionary = {}) -> Array:
	var out: Array = []
	var pins := {}
	for pin in frame.pins:
		pins[int(pin.position)] = pin.item_id
	var balls := {}
	for roll in frame.rolls:
		balls[int(roll.roll_index)] = roll.ball_id
	var charms := {}
	for i in frame.charms.size():
		charms[i + 1] = frame.charms[i].item_id
	var value := 0.0
	var mult := 1.0
	var seen := {}
	var banked := -1
	var facts: Dictionary = result.get("facts", {})
	# A pin's repeats from one roll are numbered in a run; the first one there
	# marks where that roll's run starts, so each repeat knows its place in it.
	var first_repeat := {}
	for event in result.events:
		if int(event.get("repeat", 0)) > 0 and not String(event.get("cause", "")).is_empty():
			var run := "%s#%s" % [event.source, event.cause]
			first_repeat[run] = mini(int(first_repeat.get(run, event.repeat)), int(event.repeat))
	for event in result.events:
		var step := {"phase": event.phase, "symbol": "", "pin": 0}
		if event.phase == "accuracy":
			# A fallen pin that pays only if it fell last shows its 0 when it did not.
			for pin in frame.pins:
				if _fell(frame, int(pin.position)) and int(pin.position) != int(facts.get("last_fallen", 0)) and pin.effects.any(func(e): return e.get("condition", {}).get("last_fallen") == "self"):
					out.append({"phase": "fallen", "symbol": ADD, "pin": int(pin.position), "pin_value": value, "mult": mult,
						"text": "Pin %d %s +0 Value (did not fall last)" % [int(pin.position), names.get(pin.item_id, pin.item_id)]})
		match event.phase:
			"category":
				value = event.pin_value
				mult = event.mult
				step.text = "%s — base %s Value × %s Mult" % [String(event.category).capitalize(), _n(value), _n(mult)]
				step.symbol = "="
			"accuracy":
				# BAL-1: a release inside the ring adds Value; sweet and perfect add Mult too.
				value = float(event.get("pin_value", value))
				mult = event.mult
				var gains: Array = []
				if float(event.get("value_amount", 0.0)) > 0.0: gains.append("%s%s Value" % [ADD, _n(event.value_amount)])
				if float(event.amount) > 0.0 or gains.is_empty(): gains.append("%s%s Mult" % [ADD, _n(event.amount)])
				step.text = "%s %s" % [String(grade_name(frame)).capitalize(), " ".join(gains)]
				step.symbol = ADD
			"bank":
				step.text = "Bank ⌊%s × %s⌋ = %s" % [_n(event.pin_value), _n(event.mult), _n(event.score)]
				step.symbol = "="
				step.score = event.score
				banked = event.score
			"floor":
				# E18-C42: a bank floor (Safety Valve) raises the frame, once a match.
				var held: String = charms.get(int(String(event.source).get_slice(":", 1)), "")
				var owner: String = names.get(held, held.get_slice(".", 1).replace("_", " ").capitalize()) + _copy_text(event, names)
				step.phase = "bank"
				step.text = "%s: Banks %s, %s of the target %s (was %s)" % [owner, _n(event.score), share_text(int(event.percent)), _n(event.target), _n(event.from)]
				step.symbol = "="
				step.score = event.score
				banked = event.score
			"share":
				# E18-C50: a share of the last Autumn frame's points (Winter Store) joins the bank.
				var store: String = charms.get(int(String(event.source).get_slice(":", 1)), "")
				step.phase = "bank"
				step.text = "%s: Banks %s more, %s of the %s the Autumn frame banked = %s" % [names.get(store, store.get_slice(".", 1).replace("_", " ").capitalize()) + _copy_text(event, names),
					_n(event.amount), share_text(int(event.percent)), _n(event.harvest), _n(event.score)]
				step.symbol = "="
				step.score = event.score
				banked = event.score
			"linked":
				# E18-C42: a rivet pulled its pin down at the frame's end.
				# W21-2: or a vine pulled it down, or it grew back before the second roll.
				step.text = {"vined": "Vine: Pin %d falls too, tied to a pin that fell", "regrown": "Regrowth: Pin %d stands up again before the second roll"}.get(
					String(event.get("kind", "")), "Rivet: Pin %d falls too, held to a pin that fell") % int(event.spot)
				step.symbol = "◆"
				step.pin = int(event.spot)
			"rule":
				# E18-C29: Royal's rules in the calculation, after the Charms.
				value = float(event.pin_value)
				mult = float(event.mult)
				step.symbol = "✕"
				if String(event.rule) == "boss_rule.court_order":
					var first := int(event.get("first_fallen", 0))
					step.text = "Court Order: %s, so the Value is halved (%s → %s)" % [
						"No pin fell" if first == 0 else "Pin %d fell first, not the head pin" % first, _n(event.from), _n(value)]
				elif String(event.rule) == "boss_rule.silence":
					# E18-C34: Spectral's rules, each a line of its own.
					var n := int(event.get("silenced", 0))
					step.text = "Silence: %d retrigger%s did nothing" % [n, "" if n == 1 else "s"]
				elif String(event.rule) == "boss_rule.blast_doors":
					# E18-C41: Foundry's Blast Doors.
					var n := int(event.get("blocked", 0))
					step.text = "Blast Doors: %d pin%s toppled by another pin added no Value" % [n, "" if n == 1 else "s"]
				elif String(event.rule) == "boss_rule.charm_freeze":
					var charm := String(event.get("charm", ""))
					step.text = "Charm Freeze: %s, the leftmost Charm, did nothing" % names.get(charm, charm.get_slice(".", 1).replace("_", " ").capitalize())
				elif String(event.rule) == "boss_rule.hibernation": # E18-C49
					var charm := String(event.get("charm", ""))
					step.text = "Hibernation: %s slept and did nothing" % names.get(charm, charm.get_slice(".", 1).replace("_", " ").capitalize())
				else:
					step.text = "Mult Cap: Mult is held at %s (was %s)" % [_n(mult), _n(event.from)]
			"after_bank":
				var owner := _effect_owner(event, frame, owners, names, seen, _owner(event.source, pins, balls, charms, names), true) + _copy_text(event, names)
				var change := ("+$%s" % _n(event.amount) + (" (%d × $%s for every %d pins this roll)" % [int(event.count), _n(event.base), int(event.per_every)] if event.has("per_every") else "")) if event.op == "payout" else ("grows +%s" % _n(event.amount) if event.op == "grow_value" else "%s %s" % [event.op.replace("_", " "), _n(event.amount)])
				if event.op == "transform":
					change = "%s%% chance to become %s" % [_n(event.amount), names.get(event.get("into", ""), event.get("into", ""))]
				elif event.op == "crack": # E18-C42
					change = "%s%% chance to crack into Wood, losing its modification" % _n(event.amount)
				elif event.op == "charge":
					change = "stores +%s Value while it stands" % _n(event.amount)
				step.text = "After bank: %s %s (%s)" % [owner, change, event.scope]
				step.symbol = "→"
				step.score = banked # the bank stands; after-bank effects never rescore it
			_:
				value = event.pin_value
				mult = event.mult
				var owner := _effect_owner(event, frame, owners, names, seen, _owner(event.source, pins, balls, charms, names)) + _copy_text(event, names)
				var amount := _n(event.amount)
				match event.op:
					"add_value":
						step.text = "%s %s%s Value" % [owner, ADD, amount]
						step.symbol = ADD
					"add_mult":
						step.text = "%s %s%s Mult" % [owner, ADD, amount]
						step.symbol = ADD
					"multiply_mult":
						step.text = "%s %s%s Mult" % [owner, TIMES, amount]
						step.symbol = TIMES
					"lose_mult":
						step.text = "%s −%s Mult (never below 1)" % [owner, amount]
						step.symbol = "−"
					"lose_value": # W20-10 (Momentum)
						step.text = "%s −%s Value (never below 0)" % [owner, amount]
						step.symbol = "−"
				if event.has("count") and _all_of(event) != "":
					# E18-C32: one payment for a whole set of spots (Rear Guard, Sentries).
					step.text += " (%s down)" % _all_of(event)
				elif event.has("count") and event.has("per_every"):
					# E18-C31: a stepped count (the Coffer Pin: "6 × +5 for every $5 held").
					var unit: String = ("$%d held" % int(event.per_every)) if String(event.per) == "money" else "%d %s" % [int(event.per_every), _per_text(String(event.per), names).trim_prefix(" per ").replace("pin ", "pins ")]
					step.text += " (%d × %s%s for every %s)" % [int(event.count), ADD, _n(event.base), unit]
				elif String(event.get("per", "")) == "toppled_rising": # E18-C50 (Food Chain): 1 + 2 + … + n
					var n := roundi((sqrt(8.0 * int(event.count) + 1.0) - 1.0) / 2.0)
					step.text += " (%d toppled pin%s: %s)" % [n, "" if n == 1 else "s", _rising(float(event.base), n)]
				elif event.has("per_step"): # E18-C50: a multiplier that grows
					step.text += " (%d × %s%s%s)" % [int(event.count), ADD, _n(event.per_step), _per_text(String(event.per), names)]
				elif event.has("count") and String(event.per) == "spot": # E18-C50 (Goose Pin)
					step.text += " (Spot %d × %s%s)" % [int(event.count), ADD, _n(event.base)]
				elif event.has("count"):
					var mark: String = TIMES if event.op == "multiply_mult" else ("−" if event.op in ["lose_mult", "lose_value"] else ADD) # W20-10: a loss reads as one
					step.text += " (%d × %s%s%s)" % [int(event.count), mark, _n(event.base), _per_text(String(event.per), names)]
				if event.has("condition"):
					step.text += " (%s)" % condition_text(event.condition, facts, names)
				if bool(event.get("evergreen", false)): # E18-C50
					step.text += " (Evergreen: Always its best season)"
				if event.has("copy_spot"):
					step.text += " (copies pin %d's Value)" % int(event.copy_spot)
				if event.has("echo_spot"): # E18-C35: the Echo Pin
					step.text += " (echoes pin %d)" % int(event.echo_spot)
				if event.has("decreed_from"):
					step.text += " (Royal Decree: Twice %s)" % _n(event.decreed_from)
				if event.has("dulled_from"):
					step.text += " (Dull Pins: Three quarters of %s, rounded down)" % _n(event.dulled_from)
				if event.has("faded_from"):
					step.text += " (Fading: Half of %s, rounded down)" % _n(event.faded_from)
				if event.has("toppled_from"): # E18-C42: the Wrecking Ball's share
					step.text += " (toppled by another pin: %s of %s, rounded down)" % [TextCase.initial(share_text(int(event.get("toppled_share", 0)))), _n(event.toppled_from)]
				if event.has("blocked_from"):
					step.text += " (Blast Doors: %s blocked, another pin toppled it)" % _n(event.blocked_from)
				if event.has("keg_from"): # W20-9: the Powder Keg's pin
					step.text += " (Powder Keg: %s lost in the burst)" % _n(event.keg_from)
				if event.phase == "standing":
					step.text += " (standing)"
				if bool(event.get("regrown", false)) and not event.get("condition", {}).has("regrown"): # W21-2: its second fall
					step.text += " (grew back)"
				if int(event.get("repeat", 0)) > 0:
					var by := ""
					if not String(event.get("cause", "")).is_empty():
						var nth := int(event.repeat) - int(first_repeat.get("%s#%s" % [event.source, event.cause], event.repeat))
						by = " · " + _cause(event.cause, nth, frame, owners, names, _owner(event.cause, pins, balls, charms, names), int(event.get("cause_effect", -1)))
					step.text += " (retrigger %d%s)" % [int(event.repeat), by]
				if String(event.source).begins_with("pin:"):
					step.pin = int(String(event.source).trim_prefix("pin:"))
		step.pin_value = value
		step.mult = mult
		out.append(step)
	return out

## The k-th event of an owner (pin or roll) for one trigger comes from its k-th
## effect with that trigger and of the same kind: deferred payouts/growth settle
## after the bank, the rest before it. Retriggers restart the count.
static func _effect_owner(event: Dictionary, frame: Dictionary, owners: Dictionary, names: Dictionary, seen: Dictionary, fallback: String, deferred: bool = false) -> String:
	var source: String = event.source
	var supplied: Array = owners.get(source, [])
	var parts := source.split(":")
	if supplied.is_empty() or parts[0] not in ["pin", "roll"]:
		return fallback
	var index := int(parts[1])
	# v2 events name the effect they came from; older event lists are matched by order.
	if event.has("effect_index"):
		var at := int(event.effect_index)
		return "%s %d %s" % [parts[0].capitalize(), index, names.get(supplied[at], supplied[at])] if at < supplied.size() else fallback
	var trigger: String = event.get("trigger", event.phase) if deferred else event.phase
	var effects: Array = []
	for owner in (frame.pins if parts[0] == "pin" else frame.rolls):
		if int(owner.get("position", owner.get("roll_index", 0))) == index:
			effects = owner.effects
	var key := "%s#%d#%s#%s" % [source, int(event.get("repeat", 0)), trigger, deferred]
	var k: int = seen.get(key, 0)
	seen[key] = k + 1
	var count := 0
	for i in effects.size():
		if effects[i].trigger != trigger or (effects[i].op in ["payout", "grow_value"]) != deferred:
			continue
		if count == k and i < supplied.size():
			return "%s %d %s" % [parts[0].capitalize(), index, names.get(supplied[i], supplied[i])]
		count += 1
	return fallback

## A roll's repeat names the item that owns its retrigger effect: the ball (Echo), a
## ball modification (Echo Charge) or a tactical card played with it (Double Take,
## E18-C11). FrameRules grants a roll's repeats in effect order, `amount` each, so
## the nth repeat (from 0) that roll gave a pin comes from the effect that granted
## it. E18-C35: every granted repeat names its effect (`cause_effect`) and is named
## from it directly, so a retrigger with a condition (the Revenant Ball's) cannot shift
## the count; the count remains for a repeat without one.
static func _cause(cause: String, nth: int, frame: Dictionary, owners: Dictionary, names: Dictionary, fallback: String, effect: int = -1) -> String:
	var listed_owner: Array = owners.get(cause, [])
	if effect >= 0 and effect < listed_owner.size() and cause.get_slice(":", 0) in ["roll", "pin"]:
		return "%s %s %s" % [cause.get_slice(":", 0).capitalize(), cause.get_slice(":", 1), names.get(listed_owner[effect], listed_owner[effect])]
	if not cause.begins_with("roll:"):
		return fallback
	var index := int(cause.trim_prefix("roll:"))
	for roll in frame.get("rolls", []):
		if int(roll.roll_index) != index:
			continue
		var effects: Array = roll.get("effects", [])
		var listed: Array = owners.get(cause, [])
		var granted := 0
		for i in effects.size():
			if effects[i].op != "retrigger":
				continue
			granted += int(effects[i].amount)
			if nth < granted:
				return "Roll %d %s" % [index, names.get(listed[i], listed[i])] if i < listed.size() else fallback
	return fallback

## E18-C21: a copy Charm's events name what they copy ("Copy of X").
static func _copy_text(event: Dictionary, names: Dictionary) -> String:
	if not event.has("copy_of"):
		return ""
	return " · Copy of %s" % names.get(event.copy_of, event.copy_of)

static func _owner(source: String, pins: Dictionary, balls: Dictionary, charms: Dictionary, names: Dictionary) -> String:
	var parts := source.split(":")
	var index := int(parts[1])
	match parts[0]:
		"pin":
			return "Pin %d %s" % [index, names.get(pins.get(index, ""), pins.get(index, ""))]
		"roll":
			return "Roll %d %s" % [index, names.get(balls.get(index, ""), balls.get(index, ""))]
		"charm":
			return ("Charm %d %s" % [index, names.get(charms.get(index, ""), charms.get(index, ""))]).strip_edges()
	return source

## An item's exact rules for cards and shop offers (design §8: "show exact effects
## on tap"): each effect with its trigger, condition and scaling, then any physics.
static func item_text(item: Dictionary, names: Dictionary = {}) -> String:
	var parts: Array = []
	# Instant tactics (E18-C06) and shop upgrades (E18-C07) have no frame effects:
	# their rules are their play and their shop effect.
	var rules: String = Tactics.describe(str(item.get("id", ""))) + Upgrades.describe(str(item.get("id", "")))
	if not rules.is_empty():
		parts.append(rules)
	var when := {"fallen": " when down", "standing": " if standing"}
	for effect in item.get("effects", []):
		var amount := _n(effect.amount)
		var text := ""
		match effect.op:
			"add_value": text = "+%s Value" % amount
			"add_mult": text = "+%s Mult" % amount
			"multiply_mult": text = "×%s Mult" % amount
			"lose_mult": text = "−%s Mult" % amount # its floor follows its scaling and condition (W20-8)
			"lose_value": text = "−%s Value" % amount # W20-10, as lose_mult
			"payout": text = "+$%s" % amount
			"retrigger": text = _retrigger_text(effect)
			"retrigger_bonus": text = "its first retrigger each frame repeats %s more time%s" % [amount, "" if amount == "1" else "s"] # E18-C35
			"copy_right": text = "Copies the Charm to its right"
			"copy_left": text = "Copies the Charm to its left, even a frozen one" # E18-C35
			"copy_previous": text = "Repeats the Value and Mult of the pin down just before it" # E18-C35
			"copy_neighbour": text = "Copies the Value of its best fallen neighbour" # DC-R1, P4
			"grow_value": text = "grows +%s" % amount
			# E18-C42: Foundry's primitives, each told whole (no trigger words after them).
			"toppled_value": text = "pins other pins topple on its roll score %s of their Value" % share_text(int(effect.amount))
			"crack": text = "when down, a %s%% chance to crack into Wood and lose its modification" % amount
			"charge": text = "stores +%s Value each frame it stands, lost at the match's end" % amount
			"bank_share": text = "adds %s of the points your last Autumn frame banked" % share_text(int(effect.amount)) # E18-C50
			"bank_floor": text = "once a match, a frame that would bank under %s of the target banks %s" % [share_text(int(effect.amount)), share_text(int(effect.amount))]
		# UI-60 (owner, 2026-12-03: "Says 'When down' twice"): an effect with no words
		# of its own (Glass Pin's transform) is told by the item's tradeoff; its trigger
		# alone would repeat the first effect's.
		if text.is_empty(): continue
		if effect.op == "grow_value" and item.effects.any(func(e): return e.get("condition", {}).has("nth_fall")):
			continue # E18-C54 (the Cicada Pin): it counts the falls "every fourth fall" tells of
		if String(effect.get("per", "")) == "toppled_rising": # E18-C50 (Food Chain)
			text = "each pin another pin topples pays more than the last: %s" % _rising(float(effect.amount), 3) + " and so on"
		elif effect.has("per_step"): # E18-C50 (the Heartwood Ball): "×1 Mult, +0.1 more per year in the deck, up to ×2"
			text += ", +%s more%s" % [_n(effect.per_step), _per_text(String(effect.per), names)]
			if effect.has("per_max"): text += ", up to ×%s" % _n(float(effect.amount) + float(effect.per_step) * int(effect.per_max))
		elif effect.has("per") and _all_of(effect) != "":
			# E18-C32: "+60 Value when 7, 8, 9 and 10 are all down" (one payment).
			text += " when %s %s down" % [_all_of(effect), "are both" if _spots(effect).size() == 2 else "are all"]
		elif effect.has("per") and effect.has("per_every"):
			# E18-C24: stepped and capped (Gold Ball: "+$1 for every 3 pins a roll knocks down, at most $3").
			# E18-C31: money held (the Coffer Pin: "+5 Value for every $5 held, at most 50").
			text += (" for every $%d held" % int(effect.per_every)) if String(effect.per) == "money" else " for every %d %s" % [int(effect.per_every), _per_text(String(effect.per), names).trim_prefix(" per ").replace("pin ", "pins ")]
			if effect.has("per_max"): text += ", at most %s" % (("$%s" % _n(float(effect.amount) * int(effect.per_max))) if effect.op == "payout" else _n(float(effect.amount) * int(effect.per_max)))
		elif effect.has("per"):
			text += _per_text(String(effect.per), names)
			if effect.has("per_max"): # E18-C33: capped without steps (Royal Mint: "+$1 per material down, at most $3")
				text += ", at most %s" % (("$%s" % _n(float(effect.amount) * int(effect.per_max))) if effect.op == "payout" else _n(float(effect.amount) * int(effect.per_max)))
		if effect.op in ["toppled_value", "crack", "charge", "bank_floor", "bank_share"]:
			pass # E18-C42: told whole above
		elif effect.op == "add_value" and String(effect.get("per", "")) == "charge" and float(effect.amount) == 1.0:
			text = "adds the Value it stored when down" # E18-C42: the Boiler Pin's release
		elif effect.trigger == "match_end":
			text += " after each match"
		elif effect.trigger == "sold":
			text += " when you sell or replace an item"
		else:
			text += when.get(effect.trigger, "")
		if effect.has("condition"):
			text += " (%s)" % condition_text(effect.condition)
		if effect.op == "lose_mult":
			text += ", never below 1" # W20-8: was "−1 Mult, never below 1," with a comma left hanging
		elif effect.op == "lose_value":
			text += ", never below 0" # W20-10
		parts.append(text)
		if String(effect.get("per", "")) == "powder": # W20-10: Powder Room's store
			parts.append("each blast adds one to the store, and a frame without one takes one away")
	# E18-C22: the rival rules it shrugs off.
	for rule in item.get("resists", []):
		parts.append("Dull Pins cannot dull it" if rule == "boss_rule.dull_pins" else ("Rust cannot switch it off" if rule == "boss_rule.rust" else "resists " + names.get(rule, rule)))
	# E18-C42: Foundry's item keys.
	if bool(item.get("relays_direct", false)):
		parts.append("pins it topples count as the ball's own hits")
	if bool(item.get("uncrackable", false)):
		parts.append("it never cracks")
	if bool(item.get("rivet", false)):
		parts.append("riveted to a neighbour you choose: When either falls, the other falls at the frame's end")
	# W21-2 (E18-C48): Nature's item keys.
	if item.has("honeys"):
		parts.append(("when it falls on the first roll, it honeys every pin left standing" if item.get("category", "") == "pin" else "honeys every pin its first roll leaves standing")
			+ ": Only a square hit frees them" + (", and each pays +%d Value" % int(item.honeys) if int(item.honeys) > 0 else ""))
	if bool(item.get("regrows", false)):
		parts.append("knocked down on the first roll, it grows back before the second" if item.get("category", "") == "pin"
			else "each frame, one pin the first roll knocked down grows back before the second")
	# E18-C50.
	if bool(item.get("returns", false)):
		parts.append("a strike brings it back to your hand for the next frame")
	if bool(item.get("wanders", false)):
		parts.append("after each frame it moves one spot along, changing places with the pin there")
	if bool(item.get("grafts", false)):
		parts.append("its pin also counts as the kind of a neighbour you choose")
	if bool(item.get("evergreen", false)):
		parts.append("its pin is always in its best season")
	if item.has("keeps_honey"):
		parts.append("honey stays on a pin until it falls, and pays +%d Value more each frame" % int(item.keeps_honey))
	if int(item.get("heat", 0)) > 0:
		parts.append("roll %d in a row with it overheats, and the count starts again" % int(item.heat))
	# E18-C26: the modifications it keeps working through Rust.
	match String(item.get("mends", "")):
		"own": parts.append("its modification works through Rust")
		"neighbours": parts.append("its neighbours' modifications work through Rust")
	var physics: Dictionary = item.get("physics", {})
	if physics.has("spin_response"):
		parts.append("no hook at all" if float(physics.spin_response) == 0.0 else "hook ×%s" % String.num(physics.spin_response, 2)) # W20-10: the Cannonball's
	if physics.has("mass_scale"):
		parts.append("mass ×%s" % String.num(physics.mass_scale, 2))
	if physics.has("strike_mass"): # E18-C50: the Acorn Ball
		parts.append("mass +%s with each strike it throws, up to ×%s" % [String.num(physics.strike_mass.per, 2), String.num(physics.strike_mass.max, 2)])
	if physics.has("bounce"):
		parts.append("bouncier")
	# E18-C35: phasing, a phantom pin, and a throw on House Oil.
	if bool(physics.get("phase_first", false)):
		parts.append("passes through the first pin it meets" + (" on roll %d" % int(physics.phase_roll) if physics.has("phase_roll") else ""))
	if bool(physics.get("phantom", false)):
		parts.append("the ball passes through it. Only pins can fell it")
	if bool(physics.get("float", false)): # W19-9a: Apparition
		parts.append("the ball floats: It runs straight, past the oil and every lane condition")
	elif bool(physics.get("oil_hold", false)) and item.get("category", "") == "consumable":
		parts.append("the throw plays on House Oil")
	# W20-6 (E18-C43): speed, a mass that follows the rack, blasts and splitting.
	if physics.has("speed_scale"):
		parts.append("rolls %s (speed ×%s)" % ["slower" if float(physics.speed_scale) < 1.0 else "faster", String.num(physics.speed_scale, 2)])
	if physics.has("rack_mass"):
		parts.append("mass +%d%% for each standing pin heavier than Wood, ×%s on a rack of nothing but Wood" % [roundi(float(physics.rack_mass.per_heavy) * 100.0), String.num(physics.rack_mass.all_wood, 2)])
	if physics.has("contact_burst"):
		parts.append("bursts the pins around the first pin it hits")
	if physics.has("burst"):
		parts.append("bursts the pins beside it when it falls, once a frame")
	if physics.has("gutter_burst"):
		parts.append("when its ball drops into a gutter, it bursts at the gutter's edge beside the nearest pins")
	# W20-8 (E18-C45): the Flux Coat against Foundry's lanes.
	if bool(physics.get("mill_hold", false)):
		parts.append("its ball hops the Rolling Mill's grooves, whatever its spin")
	if bool(physics.get("slag_hold", false)):
		parts.append("its ball rolls over the Slag Heap's lumps")
	if bool(physics.get("thorn_hold", false)): # E18-C50: Moss Wrap against Nature's lanes
		parts.append("its ball rolls straight through the Thorns")
	if bool(physics.get("moss_hold", false)):
		parts.append("moss never slows its ball")
	if bool(physics.get("honey_off", false)): # W21-2: Smoker and Beeswax
		parts.append("honeyed pins fall like any other this roll, and still pay")
	elif physics.has("honey_reach"):
		parts.append("frees honeyed pins on any contact" if float(physics.honey_reach) >= 0.17 else "frees honeyed pins on a wider hit")
	if physics.has("chain_blast"):
		parts.append("a blast that knocks down %d or more pins sets off one more at the farthest of them, once a frame" % int(physics.chain_blast.min))
	if physics.has("split"):
		parts.append("splits in two at %s ft, each half ×%s mass" % [String.num(float(physics.split.at) / 0.3048, 0), String.num(physics.split.mass, 2)])
	if physics.has("auto_hook"): # W19-9a: the Ouija Ball
		parts.append("while it is your rightmost Charm, the ball hooks by itself toward your pocket, whatever spin you give it. It adds no Value or Mult")
	if item.get("category", "") == "consumable":
		parts.append("once")
	return TextCase.initial(" · ".join(parts)) if not parts.is_empty() else "—"

## E18-C35: what a retrigger repeats, by its target.
static func _retrigger_text(effect: Dictionary) -> String:
	var times := "" if int(effect.amount) == 1 else " %d times" % int(effect.amount)
	var limit := int(effect.get("limit", 0))
	match String(effect.get("target", "")):
		"last_fallen": return "Retriggers the last pin it knocks down%s" % times if effect.trigger == "ball" else "Retriggers the frame's last pin down%s" % times
		"first_fallen": return "Retriggers the frame's first pin down%s" % times
		"direct": return "Retriggers each pin it knocks down directly%s%s" % [times, ", at most %d" % limit if limit > 0 else ""]
		"first_roll": return "Retriggers %s pins the first roll knocked down%s" % ["up to %d" % limit if limit > 0 else "the", times]
		"next_fallen": return "Retriggers the next pin down after it%s" % times
	return "Retriggers the first pin it hits directly%s" % times

static func _fell(frame: Dictionary, position: int) -> bool:
	return frame.rolls.any(func(r): return position in r.fallen_positions.map(func(p): return int(p)))

## Short reason a conditional effect applied, e.g. "strike", "frame 2", "1 standing".
## facts: the resolver's frame facts, to show the checked numbers when they are known.
static func condition_text(condition: Dictionary, facts: Dictionary = {}, names: Dictionary = {}) -> String:
	var parts: Array = []
	for key in condition:
		var v: Variant = condition[key]
		match key:
			"category": parts.append(" or ".join(v))
			"match_frame": parts.append("frame %d" % int(v))
			"standing_count": parts.append("%d Standing" % int(v))
			"curved": parts.append("curved" if v else "straight")
			"all_house": parts.append("all House" if v else "not all House")
			"streak_min": parts.append("strike streak %d+" % int(v))
			"leave_min":
				parts.append("first roll left %d, needs %d+" % [int(facts.leave), int(v)] if facts.has("leave") else "first roll leaves %d+" % int(v))
			"behind":
				if facts.has("match_target") and int(facts.match_target) > 0:
					parts.append("%s: %d vs half of %d" % ["behind" if v else "not behind", int(facts.match_score), int(facts.match_target)])
				else:
					parts.append("match score under half the target" if v else "not behind")
			"last_fallen":
				# E18-C35: a rack spot too.
				parts.append(("the head pin fell last" if int(v) == 1 else "pin %d fell last" % int(v)) if not v is String else ("fell last" if v == "self" else "%s fell last" % names.get(v, v)))
			"felled_roll": parts.append("knocked down by roll %d" % int(v)) # E18-C35
			"first_fallen":
				# DC-R1: a rack spot (the Herald's Call: the head pin).
				parts.append(("the head pin fell first" if int(v) == 1 else "pin %d fell first" % int(v)) if not v is String else ("fell first" if v == "self" else "%s fell first" % names.get(v, v)))
			"at": parts.append("at spot " + " or ".join(v.map(func(p): return str(int(p)))))
			"slot": parts.append("in the %s slot" % v)
			"rebounded": parts.append("rebounded off the gutter" if v else "no rebound")
			"felled_curved": parts.append("knocked down by a curved roll" if v else "knocked down by a straight roll")
			"first_hit": parts.append("the first pin the ball hit" if v else "not the first pin hit")
			"left_side": parts.append("left of centre at 34 ft" if v else "right of centre at 34 ft")
			"accurate": parts.append("sweet or perfect" if v else "not sweet or perfect")
			"unmodified": parts.append("nothing modified" if v else "something modified")
			"modified_min": parts.append("%d+ modified pins" % int(v)) # E18-C28
			"linked_fallen": parts.append("with its linked pin, in the same roll" if v is bool else "with pin %d, in the same roll" % int(v))
			# E18-C42: direct hits, heat, the previous frame's bank and the kind of match.
			"all_direct": parts.append("every pin fell to the ball itself" if v else "a pin toppled another")
			"felled_direct": parts.append("knocked down by the ball itself" if v else "toppled by another pin")
			"overheat": parts.append("overheated" if v else "not overheated")
			# W20-6 (E18-C43): blasts and mass.
			"felled_blast": parts.append("knocked down by a blast" if v else "not knocked down by a blast")
			"heavy_ball": parts.append("thrown with a heavy ball" if v else "not thrown with a heavy ball")
			"heavy_pin": parts.append("heavier than Wood" if v else "not heavier than Wood")
			"gutter": parts.append("dropped into a gutter" if v else "stayed on the lane")
			"honeyed": parts.append("honeyed" if v else "no honey") # W21-2
			"regrown": parts.append("grew back" if v else "first fall")
			# E18-C50: seasons, counted falls, luck and growth.
			"season": parts.append("in " + " or ".join(v.map(func(k): return Seasons.name_of(k))))
			"growth_min": parts.append("once grown to %d" % int(v))
			"nth_fall": parts.append("every %s fall" % {2: "second", 3: "third", 4: "fourth", 5: "fifth"}.get(int(v), "%dth" % int(v)))
			"chance": parts.append({10: "one fall in ten", 20: "one fall in five", 25: "one fall in four", 50: "one fall in two"}.get(int(v), "%d%% of falls" % int(v)))
			"prev_bank_min", "prev_bank_under":
				var wanted := "%s %s of the target" % ["at least" if key == "prev_bank_min" else "under", share_text(int(v))]
				parts.append(("last frame banked %d, %s" % [int(facts.prev_bank), wanted]) if facts.has("prev_bank") else "last frame banked " + wanted)
			"match_kind": parts.append("in %s %s match" % ["an" if String(v[0])[0] in "aeiou" else "a", " or ".join(v)])
			"all_neighbours_fallen": parts.append("every neighbouring pin down" if v else "a neighbouring pin standing")
			"rule": parts.append("under " + " or ".join(v.map(func(r): return names.get(r, String(r).get_slice(".", 1).replace("_", " ").capitalize().replace(" And ", " and ")))))
			"lane":
				# The match's lane when the result knows it; otherwise the lanes it needs.
				var lanes: Array = [facts.lane] if facts.has("lane") else v
				parts.append("on " + " or ".join(lanes.map(func(l): return names.get(l, String(l).get_slice(".", 1).capitalize()))))
	return ", ".join(parts)

static func _per_text(per: String, names: Dictionary) -> String:
	var kind := per.get_slice(":", 0)
	var item_id := per.get_slice(":", 1) if per.contains(":") else ""
	var what: String = names.get(item_id, item_id) if not item_id.is_empty() else "pin"
	match kind:
		"growth": return " per growth"
		"retriggers": return " per retrigger"
		"granted_retriggers": return " per retrigger, even one Silence stops" # W19-12b
		"fallen": return " per %s down" % what
		"standing": return " per %s standing" % what
		"accurate": return " per sweet or perfect roll"
		"fallen_roll": return " per pin this roll"
		"second_roll": return " per pin the second roll knocks down" # E18-C35
		"modified": return " per modified pin"
		"fallen_neighbours": return " per neighbouring pin down"
		"standing_neighbours": return " per neighbouring pin standing"
		"modified_neighbours": return " per modified neighbouring pin"
		"materials": return " per material down" # E18-C28
		"mended": return " per modification working through Rust"
		"sold": return " per item sold or replaced this run"
		"money": return " per $1 held" # E18-C31
		"rows_cleared": return " per row of the rack cleared" # E18-C32
		"direct": return " per pin the ball knocks down itself" # E18-C42
		"charge": return " per Value stored"
		"heat": return " per roll in a row with it"
		# W20-6 (E18-C43): blasts and mass.
		"blasted": return " per pin a blast knocks down"
		"blasts": return " per blast"
		"honeyed": return " per honeyed pin down" # W21-2
		"regrown": return " per regrown pin down again"
		"years": return " per year in the deck" # E18-C50
		"rooted": return " per frame its pin has stayed on its spot"
		"spot": return " × its spot number"
		"mass_above": return " per 0.1× of the ball's mass above standard"
		"mass_below": return " per 0.1× of the ball's mass below standard"
		"heavy_pins": return " per pin heavier than Wood on the rack"
		"light_pins": return " per pin lighter than Wood on the rack"
		"heavy_direct": return " per pin heavier than Wood a heavy ball knocks down itself"
		"powder": return " per blast in the run's store" # W20-10 (item_text adds how the store fills and empties)
		"bank_streak": return " per frame in a row that banked at least %s of the target" % share_text(int(per.get_slice(":", 1)))
		"fallen_at":
			var at := per.trim_prefix("fallen_at:")
			return " per back-row pin down" if at == "7,8,9,10" else " per pin down at " + at.replace(",", ", ")
	return ""

## E18-C32: a stepped count of listed spots paid once, when every spot fell ("7, 8, 9
## and 10"); "" for any other count.
static func _all_of(effect: Dictionary) -> String:
	var spots := _spots(effect)
	if spots.size() < 2 or int(effect.get("per_every", 0)) != spots.size() or int(effect.get("per_max", 0)) != 1:
		return ""
	return ", ".join(spots.slice(0, -1)) + " and " + spots[-1]

static func _spots(effect: Dictionary) -> Array:
	var per := String(effect.get("per", ""))
	return Array(per.trim_prefix("fallen_at:").split(",")) if per.begins_with("fallen_at:") else []

## E18-C50: "+2, +4, +6", what each of `n` rising payments adds.
static func _rising(step: float, n: int) -> String:
	return ", ".join(range(1, n + 1).map(func(k): return ADD + _n(step * k)))

## E18-C42: a percent of a match target in words ("a fifth", "half"), or "35%".
static func share_text(percent: int) -> String:
	return {10: "a tenth", 20: "a fifth", 25: "a quarter", 50: "half", 75: "three quarters", 100: "all"}.get(percent, "%d%%" % percent)

## Integral values print without decimals; others keep two places.
static func _n(number: Variant) -> String:
	var x := float(number)
	return str(int(x)) if x == floorf(x) and absf(x) < 1e15 else "%.2f" % x
