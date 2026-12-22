extends RefCounted
## E09 Division loop: the fixture spec, match targets and budgets, early victory,
## loss, boss victory, practice mode, Clean Sweep banking, reaction precedence and
## cooldown, save round trips, and (W20-13) the feature's route.
const Division = preload("res://src/rules/division_run.gd")
const League = preload("res://src/rules/league_run.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")
const Reactions = preload("res://src/presentation/rival_reactions.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const Builder = preload("res://src/rules/frame_builder.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const ScoringTest = preload("res://tests/scoring_test.gd")
const SPEC := "res://content/fixtures/lab_division.json"

static func run() -> Array[String]:
	var failures: Array[String] = []
	var catalogue: Dictionary = Contracts.read_json(Builder.LAB_CATALOGUE)
	var spec: Dictionary = Contracts.read_json(SPEC)
	_expect(Contracts.validate("catalogue", catalogue).is_empty(), "lab catalogue with the boss rule validates", failures)
	_expect(Division.validate_spec(spec, catalogue).is_empty(), "lab Division spec validates: %s" % str(Division.validate_spec(spec, catalogue)), failures)
	_spec_refusals(spec, catalogue, failures)
	_flow(spec, failures)
	_routes(failures)
	_practice(spec, failures)
	_marks(spec, failures)
	_clean_sweep(catalogue, failures)
	_reactions(failures)
	return failures

static func _spec_refusals(spec: Dictionary, catalogue: Dictionary, failures: Array[String]) -> void:
	var bad: Dictionary = spec.duplicate(true)
	bad.matches[1].target = 100
	_expect(not Division.validate_spec(bad, catalogue).is_empty(), "targets must rise", failures)
	bad = spec.duplicate(true)
	bad.matches[2].erase("rival")
	_expect(not Division.validate_spec(bad, catalogue).is_empty(), "the boss needs a rival", failures)
	bad = spec.duplicate(true)
	bad.rivals[0].rule = "charm.lab_tally"
	_expect(not Division.validate_spec(bad, catalogue).is_empty(), "a rival's rule must be a catalogue boss_rule", failures)
	bad = spec.duplicate(true)
	bad.matches.reverse()
	_expect(not Division.validate_spec(bad, catalogue).is_empty(), "opener, feature, boss order", failures)

## W20-13 (D11): the feature's route. A match's `high_stakes` {target, pay} is the harder
## game offered after the opener; made-up numbers here, the Leagues' own in league_spec_test.
static func _routes(failures: Array[String]) -> void:
	var spec: Dictionary = Contracts.read_json("res://content/leagues/house.json").divisions[2]
	spec.matches[1].high_stakes = {"target": 5000, "pay": 7}
	var d = Division.create(spec)
	d.offer_feature_route()
	_expect(d.route_preview().is_empty(), "no route before the opener win", failures)
	d.record_frame(d.target())
	var old_save: Dictionary = d.to_dict()
	d.offer_feature_route()
	var pending: Dictionary = JSON.parse_string(JSON.stringify(d.to_dict()))
	var restored = Division.from_dict(pending, spec)
	_expect(restored.route_preview() == {"choice": "pending", "normal": 2200, "high": 5000, "base_pay": 3, "high_pay": 10}, "the pending choice survives a save: %s" % str(restored.route_preview()), failures)
	_expect(restored.choose_feature_route(true) and not restored.choose_feature_route(false), "the first selection sticks", failures)
	_expect(restored.route_preview() == {"choice": "high", "normal": 2200, "high": 5000, "base_pay": 3, "high_pay": 10}, "the chosen route still shows both sides", failures)
	_expect(restored.route_bonus() == 0 and spec.matches[1].target == 2200, "no early bonus or change to another attempt", failures)
	restored.next_match()
	var locked: Dictionary = JSON.parse_string(JSON.stringify(restored.to_dict()))
	_expect(locked.feature_route == {"choice": "high"}, "a save holds the choice alone", failures)
	var high = Division.from_dict(locked, spec)
	_expect(high.target() == 5000 and high.route_preview().is_empty(), "the harder target survives a mid-match save", failures)
	high.record_frame(2200)
	_expect(not high.match_over() and high.route_bonus() == 0, "a normal clear is short on High Stakes", failures)
	high.record_frame(2800)
	_expect(high.route_bonus() == 7 and high.results[-1].target == 5000, "the harder win earns the bonus and records its target", failures)
	high.next_match()
	high.record_frame(high.target())
	_expect(high.route_bonus() == 0 and high.current() == spec.matches[2], "no bonus or change to the boss", failures)
	locked.feature_route.bonus = 900
	locked.feature_route.target = 1
	var loss = Division.from_dict(locked, spec)
	loss.record_frame(2200)
	loss.record_frame(0)
	_expect(loss.outcome == "lost" and loss.route_bonus() == 0, "no bonus on a loss or imported target override", failures)
	for option in ["safe", "default", "legacy"]:
		var safe = Division.from_dict(old_save if option == "legacy" else pending, spec)
		if option == "safe":
			_expect(safe.choose_feature_route(false) and not safe.choose_feature_route(true), "Safe Lane locks too", failures)
		safe.next_match()
		safe.record_frame(2200)
		_expect(safe.results[-1].won and safe.target() == 2200 and safe.route_bonus() == 0, "%s keeps the original rules" % option, failures)
		if option == "default":
			_expect(safe.feature_route == "safe", "playing on without a choice takes Safe Lane", failures)
	var plain: Dictionary = spec.duplicate(true)
	plain.matches[1].erase("high_stakes")
	var none = Division.create(plain)
	none.record_frame(none.target())
	none.offer_feature_route()
	_expect(none.route_preview().is_empty(), "a feature without High Stakes offers no route", failures)
	var orphan = Division.from_dict(locked, plain)
	_expect(orphan.target() == 2200 and orphan.route_bonus() == 0, "a saved route the League no longer has plays the normal target", failures)
	var league = League.create([spec]) # the shop's preview reads the League, the match reads the Division
	league.record_frame(league.target())
	league.active.offer_feature_route()
	_expect(league.upcoming().match.target == 2200, "the shop previews the normal target until a choice", failures)
	league.active.choose_feature_route(true)
	_expect(league.upcoming().match.target == 5000 and league.upcoming().boss.target == 2800, "then High Stakes' target, with the boss's unchanged", failures)
	var practice = Division.create(spec, true)
	practice.record_frame(4000)
	practice.record_frame(4000)
	practice.offer_feature_route()
	_expect(practice.route_preview().is_empty(), "practice has no route", failures)
	var catalogue: Dictionary = Contracts.read_json("res://content/catalogue.json")
	_expect(Division.validate_spec(spec, catalogue).is_empty(), "a feature may carry High Stakes: %s" % str(Division.validate_spec(spec, catalogue)), failures)
	for broken in [[1, {"target": 2200, "pay": 7}, "a target no harder than the normal one"], [1, {"target": 5000, "pay": 0}, "no extra pay"],
			[1, {"target": 5000}, "a missing pay"], [1, 5000, "a bare number"], [0, {"target": 5000, "pay": 7}, "an opener"], [2, {"target": 5000, "pay": 7}, "a boss"]]:
		var bad: Dictionary = plain.duplicate(true)
		bad.matches[broken[0]].high_stakes = broken[1]
		_expect(not Division.validate_spec(bad, catalogue).is_empty(), "High Stakes refuses " + broken[2], failures)

static func _flow(spec: Dictionary, failures: Array[String]) -> void:
	var d = Division.create(spec)
	_expect(d.current().kind == "opener" and d.target() == 300 and d.frames_left() == 2 and d.rules().is_empty(), "the attempt opens with the opener", failures)
	_expect(d.boss().target == 800 and d.rival_for(d.boss()).name == "The Custodian", "the boss and its rival are known from the start", failures)
	# A frame that crosses the target ends the match at once, with a frame unused.
	var first: Dictionary = d.record_frame(560)
	_expect(first.over and first.won and d.match_over() and d.frames_left() == 1 and d.results[0].frames == 1, "crossing the target ends the match after that frame", failures)
	_expect(d.record_frame(100).has("error") and d.match_score == 560, "no frames after the match is over", failures)
	_expect(d.next_match().is_empty() and d.current().kind == "feature" and d.match_score == 0 and d.frames_left() == 2, "next match: The feature", failures)
	_expect(not d.next_match().is_empty(), "cannot skip a match in progress", failures)
	var a: Dictionary = d.record_frame(240)
	_expect(not a.over and d.match_score == 240, "below target, the match continues", failures)
	var b: Dictionary = d.record_frame(260)
	_expect(b.over and b.won and d.match_score == 500, "reaching the target exactly wins", failures)
	d.next_match()
	_expect(d.is_boss() and d.rules() == [RivalRules.CLEAN_SWEEP] and d.target() == 800, "the boss match carries its rule", failures)
	d.record_frame(560)
	var lost: Dictionary = d.record_frame(0)
	_expect(lost.over and not lost.won and d.outcome == "lost" and d.is_finished(), "falling short after the budget loses the attempt", failures)
	_expect(not d.next_match().is_empty(), "nothing follows a lost attempt", failures)
	var w = Division.create(spec)
	for score in [560]: w.record_frame(score)
	w.next_match()
	w.record_frame(560)
	w.next_match()
	w.record_frame(560)
	var win: Dictionary = w.record_frame(560)
	_expect(win.won and w.outcome == "won" and w.results.size() == 3, "defeating the boss wins the Division", failures)
	var early = Division.create(spec)
	early.record_frame(70)
	early.record_frame(70)
	_expect(early.outcome == "lost" and early.results[0].score == 140, "an opener loss ends the attempt", failures)
	var saved = Division.from_dict(JSON.parse_string(JSON.stringify(d.to_dict())), spec)
	_expect(JSON.stringify(saved.to_dict()) == JSON.stringify(d.to_dict()), "Division state round-trips through JSON", failures)
	var mid = Division.create(spec)
	mid.record_frame(120)
	var mid_saved = Division.from_dict(JSON.parse_string(JSON.stringify(mid.to_dict())), spec)
	_expect(mid_saved.record_frame(200).won and mid_saved.match_score == 320, "a restored match continues", failures)

## UI-64: each frame's mark is kept with its match, through a save mid-match.
static func _marks(spec: Dictionary, failures: Array[String]) -> void:
	_expect(Division.frame_mark("strike", 10) == "X" and Division.frame_mark("spare", 10) == "/" and Division.frame_mark("open", 7) == "7"
		and Division.frame_mark("open", 0) == "-", "frame marks: X, /, the pins down, - for none", failures)
	var d = Division.create(spec, false)
	d.record_frame(120, "7")
	var saved = Division.from_dict(JSON.parse_string(JSON.stringify(d.to_dict())), spec)
	saved.record_frame(400, "X")
	_expect(saved.results[-1].marks == ["7", "X"], "a match keeps its frames' marks across a save (%s)" % str(saved.results[-1].get("marks")), failures)
	_expect(saved.match_points == [120, 400], "W19-13: and each marked frame's banked points, for the slip (%s)" % str(saved.match_points), failures)
	saved.next_match()
	_expect(saved.match_marks.is_empty() and saved.match_points.is_empty(), "the next match starts without marks or points", failures)
	var old: Dictionary = d.to_dict()
	old.erase("match_points") # a save from before W19-13
	_expect(Division.from_dict(old, spec).match_points.is_empty(), "a save without points reads with none", failures)

static func _practice(spec: Dictionary, failures: Array[String]) -> void:
	var p = Division.create(spec, true)
	var huge: Dictionary = p.record_frame(5000)
	_expect(not huge.over and p.target() == 0, "practice has no target", failures)
	_expect(p.record_frame(0).over and p.outcome == "" and p.next_match().is_empty(), "practice matches play their budget and never end the attempt", failures)
	_expect(p.current().kind == "practice" and p.rules().is_empty(), "practice has no rival rule", failures)

static func _clean_sweep(catalogue: Dictionary, failures: Array[String]) -> void:
	var all := range(1, 11)
	var strike := _resolve(catalogue, [ScoringTest.report(1, all, all)])
	var open := _resolve(catalogue, [ScoringTest.report(1, [1, 2, 3], all), ScoringTest.report(2, [4, 5], range(4, 11))])
	_expect(strike.category == "strike" and open.category == "open", "fixture frames", failures)
	var kept: Dictionary = RivalRules.bank([RivalRules.CLEAN_SWEEP], strike)
	var swept: Dictionary = RivalRules.bank([RivalRules.CLEAN_SWEEP], open)
	_expect(kept.score == strike.score and kept.notes.is_empty(), "Clean Sweep banks strikes in full", failures)
	_expect(swept.score == 0 and swept.notes.size() == 1 and swept.notes[0].contains("Clean Sweep") and open.score > 0, "Clean Sweep banks nothing for an open frame", failures)
	_expect(RivalRules.bank([], open).score == open.score, "without a rule, open frames bank", failures)
	_expect(not RivalRules.unknown(["boss_rule.mystery"]).is_empty() and RivalRules.unknown([RivalRules.CLEAN_SWEEP]).is_empty(), "unknown rules are refused", failures)

static func _resolve(catalogue: Dictionary, reports: Array) -> Dictionary:
	var built := Builder.build(Builder.lab_loadout(), catalogue, reports)
	return Rules.resolve(built.frame) if built.ok else {"category": "invalid: " + str(built.errors), "score": -1}

static func _reactions(failures: Array[String]) -> void:
	var r = Reactions.new()
	var second := 1000000
	_expect(r.react("entrance", 0) == "entrance", "entrance shows", failures)
	_expect(r.react("strike", 1 * second) == "", "same-rank reactions wait for the cooldown", failures)
	_expect(r.react("near_victory", 1 * second + 1) == "threatened", "higher precedence interrupts", failures)
	_expect(r.react("gutter", 2 * second) == "", "lower precedence is suppressed while cooling", failures)
	_expect(r.react("victory", 2 * second + 1) == "defeated", "the result reaction always shows", failures)
	_expect(r.react("strike", 5 * second + 2) == "impressed", "after the cooldown play reactions return", failures)
	_expect(r.visible_at(5 * second + 2) == "impressed" and r.visible_at(9 * second) == "", "a reaction shows briefly", failures)
	var spam = Reactions.new()
	var shown := 0
	for i in 20:
		if not spam.react("strike", i * 100000).is_empty(): shown += 1
	_expect(shown == 1, "a burst of events cannot spam reactions (%d shown)" % shown, failures)
	_expect(r.react("unknown", 0) == "", "unknown events are ignored", failures)

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition: failures.append(label)
