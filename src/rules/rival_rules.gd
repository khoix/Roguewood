extends RefCounted
## Boss rules a rival imposes (E09, ADR 006; Dead Straight E13, ADR 008). A closed
## vocabulary keyed by catalogue boss_rule id; unknown rules are refused, never
## ignored. Banking rules leave the frame's FrameRules result untouched (its
## calculation stays readable): they only change what the match banks, and say so
## as one extra log line. Launch rules constrain the committed launch before it is
## saved or simulated, and the aim UI shows the constraint.
## E18-C05 adds House Rules (only the House Ball may be thrown; tactical cards stay
## allowed) and House Pins (every racked pin scores as plain Wood: FrameRules sees
## a Wood rack, pin modifications kept), and lets a League champion carry several
## rules at once (DivisionRun.rules()). Lane conditions are not rules: LaneSpec reads
## the match's catalogue lane_condition id.
## E17-L02 adds the Neon rules, which change the roll itself (lane_rules, read by
## LaneWorld): Oil Slick halves the hook a charge produces (the committed spin, and
## so "curved", is unchanged), Narrow Lane moves each gutter edge two boards in (a
## ball crossing it before touching a pin is a gutter ball, and the start is kept
## inside it), and Strobe halves the ring's perfect and sweet bands.
## E18-C20 adds the Salvage rules. Frugal House pays no item income in the match
## (paid(): the payouts are taken out of what the run credits, and the log shows the
## amount the house kept; match pay and interest are not item income). Dull Pins
## takes a quarter off every Value a pin adds (BAL-S5, 2026-12-03; it halved it before) (frame_context(): FrameRules' pin_value_scale).
## Rust switches every modification off: frame_loadout() drops the rack's pin
## modifications, and mods_off() tells the lab to play no ball modification, in the
## scoring or in the roll (Bumper Guard's rebound, a hook scale). The hosts work as
## normal, and nothing is removed from the run. E18-C26: a mended pin modification
## keeps working (mended()), and a Quick Fix lifts Rust for the rest of its match
## (Tactics.active_rules).
## E18-C29 adds the Royal rules, which the frame calculation applies (frame_context()):
## One and Done ends every frame after its first roll (single_roll(): the lab and the
## simulation throw no second ball; a frame that is not a strike is open, its pins left
## standing), Court Order halves the frame's Pin Value unless the head pin falls first,
## and Mult Cap holds the frame's Mult at 30 (20 before E22-L04), both after the Charms and before banking,
## each with its own line in the calculation.
## E18-C34 (W19-3) adds the Spectral rules, which the frame calculation applies too
## (frame_context()), each with its own line: Silence makes every retrigger do nothing
## (`silence`), Charm Freeze switches the leftmost Charm off for the match, its frame
## and after-bank effects and its match-end growth (`charm_freeze`, and frozen()), and
## Fading halves every Value a pin adds when roll 1 knocked it down (`fading`).
## E18-C41 (W20-3) adds the Foundry rules. Heavy Set changes the roll (lane_rules: every
## pin's mass ×2.5 in LaneWorld, measured: the spec's ×1.5 changed nothing a throw could
## feel). Brittle Rack cracks fallen pins into Wood after the frame banks (crack_chance(),
## rolled by RunInventory.apply_frame on the effects stream). Blast Doors is applied by
## the frame calculation (frame_context(): `direct_only`, a line of its own). Pressure
## Gauge decides what the match banks: a frame under a fifth of the boss target banks 0
## (bank(); never in Practice, which has no target).
## E18-C49 (W21-8) adds the Nature rules. Migration moves every pin one spot along after
## each frame (shifts(): RunInventory.shift_rack, undone when the match ends). Overgrowth
## and Honeytrap work between a frame's two rolls (between_rolls(), read by Regrowth): one
## fallen pin grows back, and every pin left standing turns sticky and pays nothing for
## it. Hibernation puts the Charm that was worth the most points in the match's first frame
## to sleep until the match ends (sleeps(), top_charm()).
const Lane = preload("res://src/simulation/lane_spec.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const CLEAN_SWEEP := "boss_rule.lab_clean_sweep"
## Rule id -> mechanic. The lab fixture and the production rule share Clean Sweep.
const KINDS := {"boss_rule.lab_clean_sweep": "clean_sweep", "boss_rule.clean_sweep": "clean_sweep", "boss_rule.dead_straight": "dead_straight",
	"boss_rule.house_rules": "house_only", "boss_rule.house_pins": "plain_rack",
	"boss_rule.oil_slick": "hook_scale", "boss_rule.narrow_lane": "lane_width", "boss_rule.strobe": "ring_scale",
	"boss_rule.frugal_house": "no_item_income", "boss_rule.dull_pins": "pin_value_scale", "boss_rule.rust": "no_mods",
	"boss_rule.one_and_done": "single_roll", "boss_rule.court_order": "first_pin_required", "boss_rule.mult_cap": "mult_cap",
	"boss_rule.silence": "silence", "boss_rule.charm_freeze": "charm_freeze", "boss_rule.fading": "fading",
	"boss_rule.heavy_set": "pin_mass_scale", "boss_rule.brittle_rack": "crack_chance", "boss_rule.blast_doors": "direct_only", "boss_rule.pressure_gauge": "min_bank",
	"boss_rule.migration": "rack_shift", "boss_rule.overgrowth": "regrow", "boss_rule.honeytrap": "sticky_leave", "boss_rule.hibernation": "sleep_top_charm"}
const KNOWN := ["boss_rule.lab_clean_sweep", "boss_rule.clean_sweep", "boss_rule.dead_straight", "boss_rule.house_rules", "boss_rule.house_pins",
	"boss_rule.oil_slick", "boss_rule.narrow_lane", "boss_rule.strobe", "boss_rule.frugal_house", "boss_rule.dull_pins", "boss_rule.rust",
	"boss_rule.one_and_done", "boss_rule.court_order", "boss_rule.mult_cap",
	"boss_rule.silence", "boss_rule.charm_freeze", "boss_rule.fading",
	"boss_rule.heavy_set", "boss_rule.brittle_rack", "boss_rule.blast_doors", "boss_rule.pressure_gauge",
	"boss_rule.migration", "boss_rule.overgrowth", "boss_rule.honeytrap", "boss_rule.hibernation"]
const MULT_CAP := 25 # owner, 2026-12-08: 20 at first, 30 with E22-L04's interim House-strength Royal Kit, 25 with KIT-2's Royal Kit
const PIN_VALUE_SCALE := 0.75
const HOOK_SCALE := 0.5
const NARROW_BOARDS := 2
const ZONE_SCALE := 0.5
const PIN_MASS_SCALE := 2.5 # Heavy Set, measured (E18-C41): ×1.5 left strikes unchanged
const CRACK_CHANCE := 10 # Brittle Rack: percent, per fallen pin that is not Wood
const MIN_BANK_SHARE := 5 # Pressure Gauge: a frame under target / 5 banks 0
const HOUSE_BALL := "ball.house"
const WOOD := "pin.wood"

static func unknown(rule_ids: Array) -> Array[String]:
	var errors: Array[String] = []
	for rule_id in rule_ids:
		if rule_id not in KNOWN:
			errors.append("unknown boss rule: " + str(rule_id))
	return errors

static func kind(rule_id: String) -> String:
	return KINDS.get(rule_id, "")

## True when a rule in force disables charged spin.
static func spin_disabled(rule_ids: Array) -> bool:
	return rule_ids.any(func(r): return kind(r) == "dead_straight")

## False when House Rules is in force and the ball is not the House Ball.
static func ball_allowed(rule_ids: Array, ball_id: String) -> bool:
	return ball_id == HOUSE_BALL or not rule_ids.any(func(r): return kind(r) == "house_only")

## What the rules in force change in the roll itself (LaneWorld.rules). Empty when
## none does, so the standard lane stays exactly as it was.
static func lane_rules(rule_ids: Array) -> Dictionary:
	var out := {}
	for rule_id in rule_ids:
		match kind(rule_id):
			"hook_scale": out["hook_scale"] = HOOK_SCALE
			"lane_width": out["gutter_edge"] = Lane.LANE_HALF_WIDTH - NARROW_BOARDS * Lane.BOARD_WIDTH
			"ring_scale": out["zone_scale"] = ZONE_SCALE
			"pin_mass_scale": out["pin_mass_scale"] = PIN_MASS_SCALE
	return out

## The launch a rule permits: Dead Straight commits every throw with zero spin;
## House Rules commits it with the House Ball; Narrow Lane keeps the start inside
## its edges.
static func constrain_launch(rule_ids: Array, launch: Dictionary) -> Dictionary:
	var out := launch.duplicate(true)
	if spin_disabled(rule_ids):
		out.spin = 0.0
	if out.has("ball_id") and not ball_allowed(rule_ids, str(out.ball_id)):
		out.ball_id = HOUSE_BALL
	var edge := float(lane_rules(rule_ids).get("gutter_edge", Lane.LANE_HALF_WIDTH))
	if out.has("start_x") and edge < Lane.LANE_HALF_WIDTH:
		var reach := Lane.max_start_x(edge)
		out.start_x = clampf(float(out.start_x), -reach, reach)
	return out

static func _has(rule_ids: Array, mechanic: String) -> bool:
	return rule_ids.any(func(r): return kind(r) == mechanic)

## True when One and Done is in force: every frame is a single roll (E18-C29).
static func single_roll(rule_ids: Array) -> bool:
	return _has(rule_ids, "single_roll")

## True when Rust is in force: no ball or pin modification plays.
static func mods_off(rule_ids: Array) -> bool:
	return _has(rule_ids, "no_mods")

## E18-C22: whether a modification plays under these rules. Rust switches every
## modification off, except one that resists it (its item's `resists` lists Rust).
static func mod_plays(rule_ids: Array, mod_item: Dictionary) -> bool:
	if not mods_off(rule_ids):
		return true
	return rule_ids.any(func(r): return kind(r) == "no_mods" and r in mod_item.get("resists", []))

## The loadout FrameBuilder scores: House Pins racks plain Wood in every position
## (the pins' own effects and growth are off; pin modifications stay attached);
## Rust takes the pin modifications off the scored rack.
## `item_of` (E18-C22): looks an item up by id, so a modification that resists Rust
## stays on the scored rack, and so does a mended one (E18-C26, mended()).
static func frame_loadout(rule_ids: Array, loadout: Dictionary, item_of: Callable = Callable()) -> Dictionary:
	if not _has(rule_ids, "plain_rack") and not mods_off(rule_ids):
		return loadout
	var out := loadout.duplicate(true)
	if _has(rule_ids, "plain_rack"):
		for position in out.pins:
			out.pins[position] = WOOD
		out["pin_growth"] = {}
	if mods_off(rule_ids):
		var kept := {}
		if item_of.is_valid():
			for position in loadout.get("pin_mods", {}):
				var mod_id: String = loadout.pin_mods[position]
				if mod_plays(rule_ids, item_of.call(mod_id)) or mended(loadout, int(position), item_of, rule_ids):
					kept[position] = mod_id
		out["pin_mods"] = kept
	return out

## E18-C26 (owner, 2026-11-30: repair beats Rust): whether the modification on the
## rack's pin at `position` is mended, so it keeps working through Rust: its pin mends
## its own modification (`mends: "own"`, the Patched Pin), or a neighbour carries a
## modification that mends its neighbours' (`mends: "neighbours"`, the Patch) and itself
## plays under these rules; or (E18-C27) a Repair Bench mends its spot (`mended_spots`).
static func mended(loadout: Dictionary, position: int, item_of: Callable, rule_ids: Array) -> bool:
	if position in loadout.get("mended_spots", []): # E18-C27: the Repair Bench's spot
		return true
	if not item_of.is_valid():
		return false
	var pin_id: String = String(loadout.get("pins", {}).get(position, ""))
	if not pin_id.is_empty() and String(item_of.call(pin_id).get("mends", "")) == "own":
		return true
	var mods: Dictionary = loadout.get("pin_mods", {})
	for q in Rules.NEIGHBOURS.get(position, []):
		if not mods.has(q):
			continue
		var mender: Dictionary = item_of.call(String(mods[q]))
		if String(mender.get("mends", "")) == "neighbours" and mod_plays(rule_ids, mender):
			return true
	return false

## The frame context with what the rules change in the calculation: Dull Pins'
## pin_value_scale. Unchanged when no rule does.
## E18-C29: and Royal's: One and Done's single_roll, Court Order's first_pin_required and
## Mult Cap's mult_cap.
static func frame_context(rule_ids: Array, context: Dictionary) -> Dictionary:
	var out := context.duplicate(true)
	if _has(rule_ids, "pin_value_scale"):
		out["pin_value_scale"] = PIN_VALUE_SCALE
	if _has(rule_ids, "single_roll"):
		out["single_roll"] = true
	if _has(rule_ids, "first_pin_required"):
		out["first_pin_required"] = true
	if _has(rule_ids, "mult_cap"):
		out["mult_cap"] = MULT_CAP
	for mechanic in ["silence", "charm_freeze", "fading", "direct_only"]: # E18-C34: Spectral's; E18-C41: Blast Doors
		if _has(rule_ids, mechanic):
			out[mechanic] = true
	return out

## Brittle Rack's chance (a percent) that a fallen pin other than Wood cracks into Wood
## after the frame banks; 0 when it is not in force (E18-C41).
static func crack_chance(rule_ids: Array) -> int:
	return CRACK_CHANCE if _has(rule_ids, "crack_chance") else 0

## Pressure Gauge's needle: the least a frame must bank to count, a fifth of the target
## rounded up; 0 when the rule is not in force or the match has no target (E18-C41).
static func needle(rule_ids: Array, target: int) -> int:
	if not _has(rule_ids, "min_bank") or target <= 0:
		return 0
	return ceili(float(target) / MIN_BANK_SHARE)

## True when Charm Freeze is in force: the leftmost Charm does nothing this match, its
## match-end growth included (E18-C34).
static func frozen(rule_ids: Array) -> bool:
	return _has(rule_ids, "charm_freeze")

## True when Migration is in force: every pin moves one spot along after the frame.
static func shifts(rule_ids: Array) -> bool:
	return _has(rule_ids, "rack_shift")

## What the rules in force add between a frame's two rolls (Regrowth's `more`): Overgrowth
## grows one fallen pin back, Honeytrap's honey sticks and pays nothing.
static func between_rolls(rule_ids: Array) -> Dictionary:
	var out := {}
	if _has(rule_ids, "regrow"):
		out["regrow"] = 1
	if _has(rule_ids, "sticky_leave"):
		out["honey"] = [0]
	return out

## The honey in force this roll: Honeytrap's own (it pays nothing) goes with the rule, so a
## Rule Waiver frees the pins it held; an item's honey stays.
static func honey(rule_ids: Array, held: Dictionary) -> Dictionary:
	if _has(rule_ids, "sticky_leave"):
		return held
	var out := {}
	for spot in held:
		if int(held[spot]) > 0:
			out[spot] = held[spot]
	return out

## True when Hibernation is in force: the match's first frame puts its best Charm to sleep.
static func sleeps(rule_ids: Array) -> bool:
	return _has(rule_ids, "sleep_top_charm")

## The Charm a resolved frame was worth the most points with: each Charm's share is what
## the frame's score loses without it (the frame resolved again with that Charm asleep), so
## Value, Mult, retriggers and a floor all count as they paid. {slot (1-based, the frame's),
## points}; the leftmost on a tie, {} when no Charm added any.
static func top_charm(frame: Dictionary, score: int) -> Dictionary:
	var best := {}
	for i in frame.charms.size():
		var without := frame.duplicate(true)
		without.charms[i]["asleep"] = true
		var points := score - int(Rules.resolve(without).get("score", score))
		if points > int(best.get("points", 0)):
			best = {"slot": i + 1, "points": points}
	return best

## What the rules did between a frame's two rolls, for the score log.
static func leave_notes(rule_ids: Array, leave: Dictionary) -> Array:
	var notes: Array = []
	for spot in leave.get("drawn", []) if _has(rule_ids, "regrow") else []:
		notes.append("Overgrowth: Pin %d grew back before the second roll" % int(spot))
	if _has(rule_ids, "sticky_leave") and not leave.get("honey", {}).is_empty():
		var n: int = leave.honey.keys().filter(func(p): return not leave.get("kept", {}).has(p)).size() # E18-C50: not those sticky already
		if n == 0: return notes
		notes.append("Honeytrap: %d standing pin%s turned sticky after the first roll" % [n, "" if n == 1 else "s"])
	return notes

## What the run is paid for a resolved frame: Frugal House takes every payout out of
## the result's future effects ({result, kept}: kept is the amount the house kept).
## The result itself is unchanged, so its calculation stays readable.
static func paid(rule_ids: Array, result: Dictionary) -> Dictionary:
	if not _has(rule_ids, "no_item_income"):
		return {"result": result, "kept": 0}
	var out := result.duplicate(true)
	var kept := 0
	for event in result.get("future_effects", []):
		if event.op == "payout":
			kept += int(event.amount)
	out.future_effects = result.get("future_effects", []).filter(func(e): return e.op != "payout")
	return {"result": out, "kept": kept}

## What the match banks for a resolved frame: {score, notes}. Item income is money,
## not points, so payouts are unaffected.
static func bank(rule_ids: Array, result: Dictionary) -> Dictionary:
	var score := int(result.score)
	var notes: Array = []
	for rule_id in rule_ids:
		match kind(rule_id):
			"clean_sweep":
				if result.category == "open":
					notes.append("Clean Sweep: An open frame banks nothing (%d → 0)" % score)
					score = 0
			"plain_rack":
				notes.append("House Pins: Every pin was scored as plain Wood")
			"pin_value_scale":
				notes.append("Dull Pins: Every pin's Value was cut by a quarter")
			"no_mods":
				notes.append("Rust: Every modification was switched off")
			"single_roll":
				if result.category != "strike":
					notes.append("One and Done: The frame ended after its first roll")
			"no_item_income":
				var kept := int(paid(rule_ids, result).kept)
				if kept > 0:
					notes.append("Frugal House: Item payouts paid nothing ($%d kept by the house)" % kept)
			"pin_mass_scale":
				notes.append("Heavy Set: Every pin weighed two and a half times as much")
			"min_bank":
				var target := int(result.get("facts", {}).get("match_target", 0))
				var least := needle(rule_ids, target)
				if least > 0 and score < least:
					notes.append("Pressure Gauge: %d is under the needle at %d, a fifth of %d (%d → 0)" % [score, least, target, score])
					score = 0
				elif least > 0:
					notes.append("Pressure Gauge: %d cleared the needle at %d" % [score, least])
	return {"score": score, "notes": notes}

static func summary(rule_id: String) -> String:
	match kind(rule_id):
		"clean_sweep":
			return "Clean Sweep — Only strikes and spares bank points. Open frames bank 0."
		"dead_straight":
			return "Dead Straight — Charged spin is disabled. Every throw rolls straight."
		"house_only":
			return "House Rules — Only the House Ball may be thrown. Tactical cards are allowed."
		"plain_rack":
			return "House Pins — Every pin scores as plain Wood. Materials are off, modifications stay."
		"hook_scale":
			return "Oil Slick — Every hook is halved: The same charge curves half as far."
		"lane_width":
			return "Narrow Lane — Each gutter edge is two boards in. Crossing it is a gutter ball."
		"ring_scale":
			return "Strobe — The ring's sweet and perfect zones are half their size."
		"no_item_income":
			return "Frugal House — Items pay no money this match. Match pay and interest still come."
		"pin_value_scale":
			return "Dull Pins — Every pin's Value is cut by a quarter (rounded down). Charms and Mult are untouched."
		"no_mods":
			return "Rust — Every ball and pin modification is switched off this match."
		"single_roll":
			return "One and Done — Every frame is a single roll: A strike, or an open frame with the pins left standing."
		"first_pin_required":
			return "Court Order — Unless the head pin falls first, the frame's Value is halved."
		"mult_cap":
			return "Mult Cap — A frame's Mult is held at %d. Value is never capped." % MULT_CAP
		"silence":
			return "Silence — Retriggers do nothing: Every pin scores once."
		"charm_freeze":
			return "Charm Freeze — The leftmost Charm does nothing this match."
		"fading":
			return "Fading — Pins the first roll knocks down score half their Value (rounded down)."
		"pin_mass_scale":
			return "Heavy Set — Every pin weighs two and a half times as much: They carry less and fall less."
		"crack_chance":
			return "Brittle Rack — Each fallen pin that is not Wood has a 1 in 10 chance to crack into Wood after the frame."
		"direct_only":
			return "Blast Doors — Only pins the ball itself knocks down add Value. Pins toppled by other pins add none."
		"min_bank":
			return "Pressure Gauge — A frame that banks under a fifth of the target counts 0."
		"rack_shift":
			return "Migration — After each frame every pin moves one spot along, and spot 10 wraps around to spot 1."
		"regrow":
			return "Overgrowth — One pin the first roll knocked down grows back before the second, unless you strike."
		"sticky_leave":
			return "Honeytrap — Pins left after the first roll are sticky: Only a square hit frees them."
		"sleep_top_charm":
			return "Hibernation — The Charm worth the most points in frame 1 sleeps until the match ends."
	return rule_id

## All rules of a rival (a League champion can carry more than one), as one line.
static func summaries(rule_ids: Array) -> String:
	return " ".join(rule_ids.map(func(r): return summary(r)))
