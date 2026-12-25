extends RefCounted
## E18-C49 (W21-8, the rules and lanes of E17-L07): the Nature League's four boss rules
## and three lane conditions.
## - Migration: after each frame every rack pin moves one spot along, 10 to 1, with all it
##   carries, and the rack is the player's own again once the match ends
##   (RunInventory.shift_rack, restore_rack).
## - Overgrowth: one pin roll 1 felled grows back, drawn on the effects stream; Honeytrap:
##   every pin left standing is sticky and pays nothing for it (RivalRules.between_rolls,
##   read by Regrowth).
## - Hibernation: the Charm worth the most points in frame 1 sleeps until the match ends
##   (RivalRules.top_charm, FrameRules `asleep`).
## - Thorns, Wind and Moss: LaneSpec's clumps, course and strips. The physics suite rolls
##   all three through a real lane (physics_test `_nature`).
const ContentSet = preload("res://src/rules/content_set.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Regrowth = preload("res://src/rules/regrowth.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const ScoreLog = preload("res://src/rules/score_log.gd")
const Division = preload("res://src/rules/division_run.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const Snapshot = preload("res://src/persistence/attempt_snapshot.gd")
const Weathervane = preload("res://src/presentation/weathervane.gd")
const C43 = preload("res://tests/mechanics_c43_test.gd")
const C48 = preload("res://tests/mechanics_c48_test.gd")
const MIGRATION := "boss_rule.migration"
const OVERGROWTH := "boss_rule.overgrowth"
const HONEYTRAP := "boss_rule.honeytrap"
const HIBERNATION := "boss_rule.hibernation"
const RULES := [MIGRATION, OVERGROWTH, HONEYTRAP, HIBERNATION]
const LANES := [Lane.THORNS, Lane.WIND, Lane.MOSS]
const ALL := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = ContentSet.load_set("slice").catalogue
	var items := {}
	for item in catalogue.items:
		items[item.id] = item
	_expect((RULES + LANES).all(func(id): return items.has(id) and items[id].completeness.mechanics and items[id].completeness.automated_validation and float(items[id].pool_weight) == 0.0),
		"the four Nature rules and three Nature lanes are in the catalogue, never sold", failures)
	_expect(RivalRules.unknown(RULES).is_empty(), "the Nature rules are known rules", failures)
	for rule in RULES:
		_expect(RivalRules.summary(rule).length() > 30 and RivalRules.summary(rule) != rule, "%s has a summary" % rule, failures)
	_expect(RivalRules.lane_rules(RULES).is_empty() and RivalRules.frame_context(RULES, {"match_frame": 2}) == {"match_frame": 2}, "none changes the roll or the frame's context by itself", failures)
	_migration(catalogue, failures)
	_between(catalogue, failures)
	_hibernation(catalogue, failures)
	_thorns(failures)
	_wind(failures)
	_moss(failures)
	_saved(failures)
	var nature: Dictionary = Contracts.read_json("res://content/leagues/nature.json")
	for d in nature.divisions:
		var errors := Division.validate_spec(d, catalogue)
		_expect(errors.is_empty(), "Nature Division %d validates against the shipped catalogue: %s" % [int(d.division), str(errors)], failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append("mechanics_c49: " + label)

static func _ids(run: RefCounted) -> Array:
	return ALL.map(func(p): return run.rack[p].item_id)

static func _migration(catalogue: Dictionary, failures: Array[String]) -> void:
	_expect(RivalRules.shifts([HONEYTRAP, MIGRATION]) and not RivalRules.shifts([OVERGROWTH, HONEYTRAP, HIBERNATION]), "only Migration moves the rack", failures)
	var pins := ["pin.ruby", "pin.prism", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.glass"]
	var run = Inventory.create(catalogue, pins, ["ball.hook"], 0)
	run.rack[1].mod = "pin_mod.rivet"
	run.mod_links[1] = 2
	run.rack[10].mod = "pin_mod.rivet"
	run.mod_links[10] = 9
	var home: Dictionary = run.rack.duplicate(true)
	var before: Dictionary = run.loadout()
	run.shift_rack()
	_expect(_ids(run) == ["pin.glass", "pin.ruby", "pin.prism"] + _wood(7) and run.shifted == 1 and run.rack.keys() == ALL,
		"every pin moves one spot along and the 10's wraps to 1 (%s)" % str(_ids(run)), failures)
	_expect(run.rack[2].mod == "pin_mod.rivet" and run.mod_links == {2: 3, 1: 10}, "with its modification and its link (%s)" % str(run.mod_links), failures)
	var moved: Dictionary = run.loadout()
	_expect(before.get("pin_mod_links", {}) == {1: 2, 10: 9} and moved.get("pin_mod_links", {}) == {2: 3}, "a link plays only while its two pins are neighbours: 1 and 10 are not (%s)" % str(moved.get("pin_mod_links")), failures)
	run.shift_rack()
	var back = Inventory.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), catalogue)
	_expect(back != null and back.shifted == 2 and _ids(back) == _ids(run) and back.mod_links == run.mod_links, "a save keeps the moved rack and how far it moved", failures)
	back.restore_rack()
	_expect(back.shifted == 0 and back.rack == home and back.mod_links == {1: 2, 10: 9}, "the match over, every pin and link is home again (%s)" % str(back.mod_links), failures)
	back.restore_rack()
	_expect(back.rack == home, "once only", failures)
	run.mod_links[5] = 9
	run.restore_rack()
	_expect(run.mod_links == {1: 2, 10: 9}, "a link made on the moved rack that cannot reach at home is dropped (%s)" % str(run.mod_links), failures)
	for i in 10:
		run.shift_rack()
	_expect(run.shifted == 0 and run.rack == home, "ten moves go all the way round", failures)
	_expect(not run.to_dict().has("shifted"), "a rack at home saves nothing new", failures)

static func _wood(n: int) -> Array:
	return range(n).map(func(_i): return "pin.wood")

static func _between(catalogue: Dictionary, failures: Array[String]) -> void:
	_expect(RivalRules.between_rolls([OVERGROWTH]) == {"regrow": 1} and RivalRules.between_rolls([HONEYTRAP]) == {"honey": [0]} and RivalRules.between_rolls([MIGRATION, HIBERNATION]).is_empty(),
		"Overgrowth regrows one, Honeytrap's honey pays nothing, the others add nothing", failures)
	var item_of := func(id: String) -> Dictionary: return Builder.item(catalogue, id)
	var first := C48._report(1, [1, 2, 3, 5], [4, 6, 7, 8, 9, 10])
	var draws: Array = []
	var draw := func(n: int) -> int: draws.append(n); return 2
	var grown := Regrowth.between(C48._loadout(), item_of, first, RivalRules.between_rolls([OVERGROWTH]), draw)
	_expect(grown == {"regrown": [3], "drawn": [3]} and draws == [4], "Overgrowth: one of the four fallen pins, drawn once (%s)" % str(grown), failures)
	_expect(Regrowth.between(C48._loadout(), item_of, C48._report(1, ALL, []), RivalRules.between_rolls([OVERGROWTH, HONEYTRAP]), draw).is_empty() and draws.size() == 1, "a strike ends the frame: nothing grows, nothing is drawn", failures)
	_expect(Regrowth.between(C48._loadout(), item_of, C48._report(1, [], ALL), RivalRules.between_rolls([OVERGROWTH]), draw).is_empty(), "a roll that felled nothing has nothing to grow back", failures)
	var stuck := Regrowth.between(C48._loadout(), item_of, first, RivalRules.between_rolls([HONEYTRAP]))
	_expect(stuck == {"honey": {4: 0, 6: 0, 7: 0, 8: 0, 9: 0, 10: 0}}, "Honeytrap: every pin left standing is sticky (%s)" % str(stuck), failures)
	var held := {4: 0, 6: 25}
	_expect(RivalRules.honey([HONEYTRAP], held) == held and RivalRules.honey([], held) == {6: 25}, "a Rule Waiver frees the trap's pins and leaves an item's honey", failures)
	_expect(RivalRules.leave_notes([OVERGROWTH], grown) == ["Overgrowth: Pin 3 grew back before the second roll"]
		and RivalRules.leave_notes([HONEYTRAP], stuck) == ["Honeytrap: 6 standing pins turned sticky after the first roll"]
		and RivalRules.leave_notes([HONEYTRAP], {"honey": {4: 0}}) == ["Honeytrap: 1 standing pin turned sticky after the first roll"],
		"the log says what each did", failures)
	_expect(RivalRules.leave_notes([], grown.merged(stuck)).is_empty() and RivalRules.leave_notes([OVERGROWTH, HONEYTRAP], {}).is_empty() and RivalRules.leave_notes([OVERGROWTH], {"regrown": [2]}).is_empty(),
		"and nothing without the rule, after a strike, or for a pin that grew back by itself", failures)

static func _hibernation(catalogue: Dictionary, failures: Array[String]) -> void:
	_expect(RivalRules.sleeps([OVERGROWTH, HIBERNATION]) and not RivalRules.sleeps([MIGRATION, OVERGROWTH, HONEYTRAP]), "only Hibernation puts a Charm to sleep", failures)
	var mult := func(n: int) -> Array: return [C43._effect("add_mult", n, "charm")]
	var charms := [C43._charm("charm.small", mult.call(2)), C43._charm("charm.big", mult.call(6)), C43._charm("charm.value", [C43._effect("add_value", 10, "charm")])]
	var frame := C43._frame([C43._roll(1, ALL, ALL)], C43._pins(), charms)
	var awake: Dictionary = Rules.resolve(frame)
	_expect(awake.score == 150 * 12, "a strike with all three awake: 150 × (4 + 2 + 6) = 1800 (%d)" % int(awake.score), failures)
	_expect(RivalRules.top_charm(frame, int(awake.score)) == {"slot": 2, "points": 900}, "the Charm the score loses most without sleeps (%s)" % str(RivalRules.top_charm(frame, int(awake.score))), failures)
	var tie := C43._frame([C43._roll(1, ALL, ALL)], C43._pins(), [C43._charm("charm.a", mult.call(3)), C43._charm("charm.b", mult.call(3))])
	_expect(RivalRules.top_charm(tie, int(Rules.resolve(tie).score)).get("slot", 0) == 1, "the leftmost on a tie", failures)
	var idle := C43._frame([C43._roll(1, ALL, ALL)], C43._pins(), [C43._charm("charm.a", [C43._effect("add_mult", 3, "charm", {"condition": {"category": ["spare"]}})])])
	_expect(RivalRules.top_charm(idle, int(Rules.resolve(idle).score)).is_empty() and RivalRules.top_charm(C43._frame([C43._roll(1, ALL, ALL)]), 600).is_empty(), "none sleeps when no Charm added a point", failures)
	frame.charms[1]["asleep"] = true
	var asleep: Dictionary = Rules.resolve(frame)
	_expect(asleep.score == 150 * 6 and _rule_events(asleep).size() == 1 and _rule_events(asleep)[0].charm == "charm.big", "asleep it does nothing: 150 × 6 = 900, with one line of its own (%d)" % int(asleep.score), failures)
	_expect(ScoreLog.steps(asleep, frame).any(func(s): return String(s.text) == "Hibernation: Big slept and did nothing"), "which the log reads out", failures)
	_expect(RivalRules.top_charm(frame, int(asleep.score)).slot == 1, "a sleeping Charm is never the best", failures)
	frame.charms[1].effects.append({"op": "payout", "amount": 3, "trigger": "after_bank", "scope": "frame"})
	_expect(Rules.resolve(frame).ok and Rules.resolve(frame).future_effects.is_empty(), "nor does it pay after the bank", failures)
	frame.charms[1].asleep = false
	_expect(Rules.resolve(frame).future_effects.size() == 1, "as it does awake", failures)
	# Safety Valve's floor (a fifth of 400) goes to sleep with it.
	var valve := C43._charm("charm.valve", [C43._effect("bank_floor", 20, "charm")])
	var weak := C43._frame([C43._roll(1, [1, 2], [1]), C43._roll(2, [3], [3])], C43._pins(), [valve])
	weak.context["match_target"] = 400
	var raised: Dictionary = Rules.resolve(weak)
	weak.charms[0]["asleep"] = true
	var unraised: Dictionary = Rules.resolve(weak)
	_expect(raised.ok and raised.score == 80 and unraised.ok and unraised.score < 80, "a sleeping Charm raises no small frame (%s, %s)" % [str(raised.get("score", raised.get("errors"))), str(unraised.get("score", unraised.get("errors")))], failures)
	frame.charms[1].asleep = "yes"
	_expect(not Rules.validate(frame).is_empty(), "asleep must be a boolean", failures)
	# A Changeling's swap takes the sleep along with the Charm, and the run's slot is found again.
	var loadout := {"charms": ["a", "b", "c"], "charm_growth": [0, 0, 0], "charm_asleep": [false, false, true]}
	var actions := [{"kind": "swap_charms", "slots": [1, 3]}]
	_expect(Tactics.swap_charms(loadout, actions).charm_asleep == [true, false, false] and Tactics.run_slot(1, actions) == 3, "a Changeling moves the sleeper with its sleep", failures)
	var row := C48._loadout({}, {}, ["charm.pin_counter", "charm.pin_counter"])
	row["charm_asleep"] = [false, true]
	var built := Builder.build(row, catalogue, [C48._report(1, ALL, [])], {}, {"match_frame": 2, "strike_streak": 0})
	_expect(built.ok and not built.frame.charms[0].has("asleep") and built.frame.charms[1].get("asleep") == true and Rules.resolve(built.frame).mult == 14.0,
		"FrameBuilder puts the sleeper in the frame: Mult 4 + 10 from the other (%s)" % str(built.get("errors", [])), failures)

static func _rule_events(result: Dictionary) -> Array:
	return result.get("events", []).filter(func(e): return e.get("phase", "") == "rule")

static func _thorns(failures: Array[String]) -> void:
	var clumps := Lane.thorn_clumps(49)
	_expect(clumps == Lane.thorn_clumps(49) and clumps != Lane.thorn_clumps(50), "the clumps follow their seed", failures)
	var sound := 0
	var scattered := 0
	var near := 0
	var held := 0
	for seed in range(1, 31):
		var set := Lane.thorn_clumps(seed)
		if set.size() == Lane.THORN_COUNT and Lane.thorns_block(set) and set.all(func(c): return float(c.f) >= Lane.THORN_START_F and float(c.f) <= Lane.THORN_END_F and absf(float(c.x)) + float(c.r) <= Lane.THORN_REACH + 0.0001):
			sound += 1
		if set.any(func(c): return float(c.f) <= Lane.THORN_NEAR_F):
			near += 1
		var far := set.filter(func(c): return float(c.f) >= Lane.THORN_FAR_F)
		if far.any(func(c): return float(c.x) < -0.05) and far.any(func(c): return float(c.x) > 0.05):
			held += 1
		# "Make sure you're not using a straight line of thorns" (owner, 2026-12-24).
		if _off_line(set) > 0.05:
			scattered += 1
	_expect(sound == 30, "every match lays six clumps from 8 to 45 ft that cross every straight line and leave both edges clear (%d of 30)" % sound, failures)
	_expect(near == 30, "one always stands within 13 ft, where the bowler can't miss it (%d of 30)" % near, failures)
	_expect(held == 30, "and two hold the far corners, one each side (%d of 30)" % held, failures)
	_expect(scattered == 30, "never in a row (%d of 30)" % scattered, failures)
	_expect(not Lane.thorns_block(clumps.slice(0, 1)) and not Lane.thorns_block([]), "one clump leaves straight lines open", failures)

## How far the clumps stray from the straight line that fits them best (m, RMS).
static func _off_line(set: Array) -> float:
	var n := float(set.size())
	var mx: float = set.reduce(func(a, c): return a + float(c.x), 0.0) / n
	var mf: float = set.reduce(func(a, c): return a + float(c.f), 0.0) / n
	var ff: float = set.reduce(func(a, c): return a + pow(float(c.f) - mf, 2.0), 0.0)
	var slope: float = set.reduce(func(a, c): return a + (float(c.f) - mf) * (float(c.x) - mx), 0.0) / ff
	return sqrt(set.reduce(func(a, c): return a + pow(float(c.x) - mx - slope * (float(c.f) - mf), 2.0), 0.0) / n)

static func _wind(failures: Array[String]) -> void:
	_expect(Lane.wind_at(49, 3.3) == Lane.wind_at(49, 3.3) and Lane.wind_at(49, 3.3) != Lane.wind_at(50, 3.3), "the wind follows its seed", failures)
	var most := 0.0
	var jump := 0.0
	var calm := 0
	var turns := 0
	var stronger := 0.0
	for seed in range(1, 41):
		var last := Lane.wind_at(seed, 0.0)
		var low := absf(last)
		var high := absf(last)
		for i in range(1, 1201): # 20 s at 60 a second
			var now := Lane.wind_at(seed, i / 60.0)
			jump = maxf(jump, absf(now - last))
			most = maxf(most, absf(now))
			low = minf(low, absf(now))
			high = maxf(high, absf(now))
			calm += int(absf(now) < Lane.WIND_MIN - 0.0001)
			turns += int(signf(now) != signf(last))
			last = now
		stronger += high - low
	_expect(most <= Lane.WIND_MAX + 0.0001 and most > Lane.WIND_MAX * 0.95, "it never passes its strongest (%.3f)" % most, failures)
	_expect(jump < 0.006, "it changes gradually: %.4f m/s² at most from one frame to the next" % jump, failures)
	_expect(calm < 40 * 1200 * 0.1 and calm > 0, "it is weaker than its gentlest only as it swings across (%.1f%% of the time)" % (calm / 480.0), failures)
	_expect(turns > 40 and stronger / 40.0 > 0.04, "and in 20 s it changes both way and strength (%d turns)" % turns, failures)
	_expect(Lane.wind_strength(Lane.WIND_MIN) == 0.0 and Lane.wind_strength(-Lane.WIND_MAX) == 1.0 and Lane.wind_strength(0.0) == 0.0, "its strength runs from 0 to 1 either way", failures)
	_expect(Weathervane.color_of(0.0) == Weathervane.GENTLE and Weathervane.color_of(1.0) == Weathervane.STRONG and Weathervane.GENTLE.b > Weathervane.GENTLE.r and Weathervane.STRONG.r > Weathervane.STRONG.b,
		"the weathervane is blue in a gentle wind and red in a strong one", failures)
	_expect([0.0, 0.5, 1.0].map(Weathervane.gusts) == [1, 2, 3], "with one to three pips, for those who can't tell the colours apart", failures)

static func _moss(failures: Array[String]) -> void:
	var straight: Array = range(Lane.moss_samples()).map(func(_i): return 0.1)
	var slant: Array = range(Lane.moss_samples()).map(func(i): return 0.2 - 0.01 * i)
	_expect(Lane.moss_samples() == 36, "a strip is a sample a foot from 10 to 45 ft", failures)
	_expect(is_nan(Lane.moss_offset([], 8.0, 0.1)), "the match's first roll meets none", failures)
	_expect(is_equal_approx(Lane.moss_offset([straight], 8.0, 0.13), 0.03) and is_equal_approx(Lane.moss_offset([straight], 8.0, 0.07), -0.03), "a ball on a strip knows which side of its middle it is", failures)
	_expect(is_nan(Lane.moss_offset([straight], 8.0, 0.145)) and is_nan(Lane.moss_offset([straight], 8.0, 0.055)), "three boards wide: beside it, none", failures)
	_expect(is_nan(Lane.moss_offset([straight], Lane.MOSS_START_F - 0.01, 0.1)) and is_nan(Lane.moss_offset([straight], Lane.MOSS_END_F, 0.1)) and not is_nan(Lane.moss_offset([straight], Lane.MOSS_START_F, 0.1)), "from 10 to 45 ft only", failures)
	_expect(absf(Lane.moss_offset([slant], Lane.MOSS_START_F + Lane.MOSS_STEP * 10.5, 0.095)) < 0.0001, "it follows its line between samples", failures)
	_expect(is_equal_approx(Lane.moss_offset([straight, straight.map(func(x): return x + 0.03)], 8.0, 0.12), -0.01), "where two overlap, the nearer counts", failures)
	_expect(is_equal_approx(Lane.moss_offset([straight, straight.map(func(x): return x + 0.03)], 8.0, 0.105), 0.005), "whichever grew first", failures)
	_expect(is_nan(Lane.moss_offset([straight.slice(0, 10)], 8.0, 0.1)) and not is_nan(Lane.moss_offset([straight.slice(0, 10)], 5.0, 0.1)), "a line that left the lane ends there", failures)

static func _saved(failures: Array[String]) -> void:
	var lab := {"frame_number": 1, "roll_index": 2, "match_number": 1, "match_frame": 2, "total_score": 0, "launch_serial": 1, "frame_tactics": {}, "frame_mods": {}, "frame_reports": [], "pending": null,
		"frame_leave": {"honey": {4: 0}, "regrown": [2, 3], "drawn": [3]}, "moss": [[0.1, 0.12], [-0.2, 0.0]], "match_asleep": 2}
	var back := Snapshot.normalized_lab(JSON.parse_string(JSON.stringify(lab)))
	_expect(back.frame_leave == lab.frame_leave and typeof(back.frame_leave.drawn[0]) == TYPE_INT and back.moss == lab.moss and back.match_asleep == 2 and typeof(back.match_asleep) == TYPE_INT,
		"the moss, the sleeper and what Overgrowth grew come back from a save (%s)" % str(back), failures)
	for key in ["frame_leave", "moss", "match_asleep"]: lab.erase(key)
	var older := Snapshot.normalized_lab(JSON.parse_string(JSON.stringify(lab)))
	_expect(older.moss == [] and older.match_asleep == 0, "an older save has none", failures)
