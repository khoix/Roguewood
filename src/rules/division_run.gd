extends RefCounted
## One Division of a League attempt (E09, design §4/§18, ADR 006): an opener, a
## feature and a boss match, each a fixed posted target within the frame budget.
## A match is won as soon as the banked total reaches its target (the frame that
## crosses it still resolves fully, then the match ends) and lost when the budget
## runs out first. Winning the boss wins the Division; losing any match ends the
## attempt. Practice mode has no targets: every match plays its whole budget and
## the schedule never ends. Pure and JSON-serializable for saves (E10).
const SCHEMA_VERSION := 1
const KINDS := ["opener", "feature", "boss"]
const Economy = preload("res://src/rules/economy.gd")

var spec: Dictionary = {}
var practice := false
var match_index := 0
var match_score := 0
var frames_played := 0
var match_marks: Array = [] # the current match's frame marks so far (UI-64)
var match_points: Array = [] # and each marked frame's banked points (W19-13: the slip's frame boxes)
var results: Array = [] # {id, kind, target, score, frames, won, marks}
var outcome := "" # "", "won" (boss defeated) or "lost"
var feature_route := "" # W20-13: the feature's route: "" (none), "pending" (on offer), "safe" or "high"
var started := 1 # matches started so far

static func create(division_spec: Dictionary, practice_mode: bool = false) -> RefCounted:
	var run = load("res://src/rules/division_run.gd").new()
	run.spec = division_spec
	run.practice = practice_mode
	return run

## Shape and meaning checks for a Division spec; [] when valid.
static func validate_spec(data: Variant, catalogue: Dictionary) -> Array[String]:
	var errors: Array[String] = []
	if not data is Dictionary or int(data.get("schema_version", 0)) != SCHEMA_VERSION:
		errors.append("division spec needs schema_version 1")
		return errors
	var matches: Array = data.get("matches", [])
	if matches.size() != 3 or matches.map(func(m): return m.get("kind", "")) != KINDS:
		errors.append("a Division is an opener, a feature and a boss, in that order")
	if int(data.get("frames_per_match", 0)) < 1:
		errors.append("frames_per_match must be positive")
	var rivals := {}
	for rival in data.get("rivals", []):
		rivals[rival.get("id", "")] = rival
		for rule_id in [rival.get("rule", "")] + rival.get("extra_rules", []):
			if _item(catalogue, rule_id).get("category", "") != "boss_rule":
				errors.append("rival %s needs a catalogue boss_rule: %s" % [rival.get("id", "?"), rule_id])
		for key in ["name", "intro", "reactions", "first_clear"]:
			if not rival.has(key):
				errors.append("rival %s is missing %s" % [rival.get("id", "?"), key])
	var previous := 0
	for m in matches:
		var target := int(m.get("target", 0))
		if target <= previous:
			errors.append("targets must rise: %s" % m.get("id", "?"))
		previous = target
		if m.get("kind", "") == "boss" and not rivals.has(m.get("rival", "")):
			errors.append("the boss match needs a known rival")
		if m.get("kind", "") != "boss" and m.has("rival"):
			errors.append("only the boss has a rival")
		if m.has("high_stakes"): # W20-13
			var high: Variant = m.high_stakes
			if m.get("kind", "") != "feature" or not high is Dictionary or int(high.get("target", 0)) <= target or int(high.get("pay", 0)) < 1:
				errors.append("high_stakes is a feature's {target above its own, pay above 0}: %s" % m.get("id", "?"))
	return errors

static func _item(catalogue: Dictionary, item_id: String) -> Dictionary:
	for entry in catalogue.get("items", []):
		if entry.id == item_id:
			return entry
	return {}

## ASTRA-ENDLESS: a match may set its own frames (an Endless Short Match plays one).
func frames_per_match() -> int:
	return int(current().get("frames", spec.get("frames_per_match", 2)))

## The match being played (practice repeats a target-free match).
func current() -> Dictionary:
	if practice:
		return {"id": "match.practice", "kind": "practice", "name": "Practice", "target": 0}
	return match_at(match_index)

## A match of the schedule as it plays: the feature with High Stakes' target once chosen.
func match_at(index: int) -> Dictionary:
	var m: Dictionary = spec.matches[index]
	return m.merged({"target": int(m.high_stakes.target)}, true) if index == 1 and feature_route == "high" else m

func target() -> int:
	return int(current().target)

func is_boss() -> bool:
	return current().kind == "boss"

func rival() -> Dictionary:
	return rival_for(current())

func rival_for(m: Dictionary) -> Dictionary:
	for r in spec.get("rivals", []):
		if r.id == m.get("rival", ""):
			return r
	return {}

## The Division's boss match, for previews before any shop decision.
func boss() -> Dictionary:
	for m in spec.get("matches", []):
		if m.kind == "boss":
			return m
	return {}

## Boss rules in force for the current match: the rival's rule, then any extra rules
## a League champion carries (E18-C05).
func rules() -> Array:
	if current().kind == "checkpoint": return current().rules # ASTRA-ENDLESS: a rival-free Checkpoint's own
	var r := rival()
	return ([r.rule] + r.get("extra_rules", [])) if not r.is_empty() else []

func frames_left() -> int:
	return frames_per_match() - frames_played

## The current match has a result (and the next has not started).
func match_over() -> bool:
	return results.size() == started

## A frame's mark on a scorecard: X a strike, / a spare, else the pins down (- none).
static func frame_mark(category: String, down: int) -> String:
	if category == "strike": return "X"
	if category == "spare": return "/"
	return str(down) if down > 0 else "-"

## Banks one frame's score, with its mark (UI-64: shown on League's End). Returns
## {over, won} for the current match.
func record_frame(banked: int, mark: String = "") -> Dictionary:
	if match_over():
		return {"over": true, "won": false, "error": "match already over"}
	match_score += maxi(banked, 0)
	frames_played += 1
	if not mark.is_empty():
		match_marks.append(mark)
		match_points.append(maxi(banked, 0))
	var won: bool = not practice and match_score >= target()
	var over: bool = won or frames_played >= frames_per_match()
	if over:
		var m := current()
		results.append({"id": m.id, "kind": m.kind, "target": target(), "score": match_score, "frames": frames_played, "won": won or practice, "marks": match_marks.duplicate()})
		if not practice:
			if not won:
				outcome = "lost"
			elif is_boss():
				outcome = "won"
	return {"over": over, "won": won}

func is_finished() -> bool:
	return outcome != ""

## W20-13 (D11, from Astra's P2): after the opener, the shop offers a feature with
## `high_stakes` {target, pay} as Safe Lane (as it is) or High Stakes (that target, and
## that much more pay on a win). Saves from before it keep the standard schedule.
func offer_feature_route() -> void:
	if practice or match_index != 0 or not match_over() or is_finished() or feature_route != "" or _high_stakes().is_empty():
		return
	feature_route = "pending"

func _high_stakes() -> Dictionary:
	return spec.matches[1].get("high_stakes", {})

## The route for the shop before the feature, both sides of it: {choice, normal, high,
## base_pay, high_pay}; {} with none.
func route_preview() -> Dictionary:
	if feature_route == "" or match_index != 0:
		return {}
	return {"choice": feature_route, "normal": int(spec.matches[1].target), "high": int(_high_stakes().target),
		"base_pay": Economy.MATCH_PAYOUT, "high_pay": Economy.MATCH_PAYOUT + int(_high_stakes().pay)}

## The first choice sticks. Buying, selling, rerolling or playing on chooses Safe Lane.
func choose_feature_route(high: bool) -> bool:
	if match_index != 0 or feature_route != "pending":
		return false
	feature_route = "high" if high else "safe"
	return true

## High Stakes' extra pay, once the feature is won; 0 otherwise.
func route_bonus() -> int:
	return int(_high_stakes().pay) if feature_route == "high" and match_index == 1 and match_over() and results[-1].won else 0

## W20-23: a practice match ends before its last frame (a Pattern Recognition try
## solved or broken early); its frames so far are its result. Refused outside practice.
func end_match() -> Array[String]:
	var errors: Array[String] = []
	if not practice: errors.append("only a practice match can end early")
	elif match_over(): errors.append("match already over")
	if not errors.is_empty(): return errors
	var m := current()
	results.append({"id": m.id, "kind": m.kind, "target": target(), "score": match_score, "frames": frames_played, "won": true, "marks": match_marks.duplicate()})
	return errors

## Moves to the next match after a won (or practice) match. Refused otherwise.
func next_match() -> Array[String]:
	var errors: Array[String] = []
	if not match_over():
		errors.append("the current match is still being played")
	elif is_finished():
		errors.append("the Division is over")
	if not errors.is_empty():
		return errors
	if not practice:
		choose_feature_route(false) # W20-13: playing on without a choice is Safe Lane
		match_index += 1
	started += 1
	match_score = 0
	frames_played = 0
	match_marks = []
	match_points = []
	return errors

func to_dict() -> Dictionary:
	var data := {"schema_version": SCHEMA_VERSION, "practice": practice, "match_index": match_index, "match_score": match_score,
		"frames_played": frames_played, "match_marks": match_marks.duplicate(), "match_points": match_points.duplicate(), "results": results.duplicate(true), "outcome": outcome, "started": started}
	if feature_route != "":
		data.feature_route = {"choice": feature_route} # W20-13: the target and pay stay the schedule's
	return data

static func from_dict(data: Dictionary, division_spec: Dictionary) -> RefCounted:
	var run = create(division_spec, bool(data.practice))
	run.match_index = int(data.match_index)
	run.match_score = int(data.match_score)
	run.frames_played = int(data.frames_played)
	run.match_marks = Array(data.get("match_marks", [])).map(func(m): return String(m))
	run.match_points = Array(data.get("match_points", [])).map(func(p): return int(p)) # absent before W19-13
	run.results = data.results.map(func(r): return {"id": r.id, "kind": r.kind, "target": int(r.target), "score": int(r.score), "frames": int(r.frames), "won": bool(r.won),
		"marks": Array(r.get("marks", [])).map(func(m): return String(m))})
	run.outcome = data.outcome
	run.started = int(data.started)
	var route: Variant = data.get("feature_route") # W20-13
	if route is Dictionary and route.get("choice") in ["pending", "safe", "high"] and not run.practice and not run._high_stakes().is_empty():
		run.feature_route = String(route.choice)
	return run
