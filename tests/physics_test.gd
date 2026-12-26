extends RefCounted
## Physics lab suite: launch fixtures through real Jolt worlds. Checks contracts,
## outcome classes, hook direction/size, exact same-build repeatability, aim-delay
## invariance and JSON rack round trips; reports 0.002 start-x sensitivity
## without asserting it.
const Contracts = preload("res://src/contracts/contracts.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const LaneWorld = preload("res://src/simulation/lane_world.gd")
const Mapper = preload("res://src/input/launch_mapper.gd")
const ItemPhysics = preload("res://src/simulation/item_physics.gd")
const Puzzles = preload("res://src/rules/puzzles.gd")
const FIXTURES := "res://content/fixtures/throws/lab_throws.json"
const REPEATS := 3
const CONCURRENT := 10
const ROLL_TICK_LIMIT := 2000
const COMPARED := ["roll_result", "knockdown_log", "final_state", "rack_after"]

var failures: Array[String] = []
var results := {}
var _active := 0

static func rack_of(positions: Array) -> Dictionary:
	var standing: Array = []
	for position in positions:
		var at := Lane.spot(int(position))
		standing.append({"position": int(position), "x": at.x, "f": at.y})
	return {"schema_version": 1, "standing": standing}

static func launch_of(fixture: Dictionary, id: String, start_x: float = NAN) -> Dictionary:
	var angle := deg_to_rad(float(fixture.angle_deg))
	return {"schema_version": 1, "launch_id": id, "ball_id": "ball.house", "roll_index": 1,
		"start_x": float(fixture.start_x) if is_nan(start_x) else start_x, "direction_x": sin(angle), "direction_forward": cos(angle),
		"power": float(fixture.power), "spin": float(fixture.get("spin", 0.0)), "target_x": Lane.DEFAULT_TARGET_X, "ring_radius": Lane.DEFAULT_RING_RADIUS}

## Hook at the target plane (meters); 0 when the ball never reached it, so reports stay valid JSON.
static func curve_of(report: Dictionary) -> float:
	var hook := Lane.hook_at_target(report.launch, report.knockdown_log)
	return 0.0 if is_nan(hook) else hook

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)

func _simulate(tree: SceneTree, key: String, rack: Dictionary, launch: Dictionary, idle_ticks: int, rules: Dictionary = {}, condition: String = "lane.house", item_physics: Dictionary = {}) -> void:
	_active += 1
	var viewport := SubViewport.new()
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tree.root.add_child(viewport)
	var world: Node3D = LaneWorld.new()
	viewport.add_child(world)
	world.rules = rules
	world.lane_condition = condition
	world.ghost_path = rules.get("ghost_path", []) # E18-C34: the Ghost Line's previous line
	world.slag = rules.get("slag", []) # E18-C41: the Slag Heap's lumps
	world.thorns = rules.get("thorns", []) # E18-C49: Nature's lanes
	world.wind = float(rules.get("wind", 0.0))
	world.moss = rules.get("moss", [])
	world.setup(rack, null, item_physics)
	for i in idle_ticks:
		await tree.physics_frame
	var errors: Array[String] = world.commit(launch)
	_check(errors.is_empty(), key + " launch accepted " + str(errors))
	var ticks := 0
	var met := 0 # W20-9: steps in which a pin in motion touched a loose pin (Hard Hat: never)
	while errors.is_empty() and world.state != "finished" and ticks < ROLL_TICK_LIMIT:
		await tree.physics_frame
		ticks += 1
		for position in world._loose:
			met += world.touching(world.pins[position]).filter(func(token): return typeof(token) == TYPE_INT and not world._braced.has(token)).size()
	_check(world.state == "finished", key + " finished within tick limit")
	results[key] = world.report.duplicate(true)
	if bool(rules.get("braced", false)):
		results[key]["loose_met"] = met
	if ["mill_hold", "slag_hold", "thorns", "moss"].any(func(rule): return rules.has(rule)):
		results[key]["held"] = world.get("held") # W20-16, W21-18: where the Flux Coat held and what the Moss Wrap went through (never in a report)
	if world.tracker != null: # E18-C20: when the ball first met a pin (not in the digest)
		results[key]["first_contact_tick"] = world.tracker.first_contact_tick
	viewport.queue_free()
	_active -= 1

func _run_jobs(tree: SceneTree, jobs: Array) -> void:
	for job in jobs:
		while _active >= CONCURRENT:
			await tree.physics_frame
		_simulate(tree, job[0], job[1], job[2], job[3], job[4] if job.size() > 4 else {}, job[5] if job.size() > 5 else "lane.house", job[6] if job.size() > 6 else {})
	while _active > 0:
		await tree.physics_frame

func run(tree: SceneTree, report_path: String) -> Array[String]:
	var started := Time.get_ticks_msec()
	var fixtures: Array = Contracts.read_json(FIXTURES).throws
	var jobs: Array = []
	for fixture in fixtures:
		for repeat in REPEATS:
			jobs.append(["%s#%d" % [fixture.id, repeat], rack_of(fixture.rack), launch_of(fixture, fixture.id), 0])
		if fixture.rack.size() == 10:
			jobs.append([fixture.id + "+nudge", rack_of(fixture.rack), launch_of(fixture, fixture.id, clampf(float(fixture.start_x) + 0.002, -Lane.MAX_START_X, Lane.MAX_START_X)), 0])
	for idle in [13, 97]:
		jobs.append(["pocket@idle%d" % idle, rack_of(fixtures[0].rack), launch_of(fixtures[0], fixtures[0].id), idle])
	await _run_jobs(tree, jobs)
	var summary := {}
	var nudged := 0
	var changed := 0
	for fixture in fixtures:
		var first: Dictionary = results.get(fixture.id + "#0", {})
		if first.is_empty():
			continue
		_check_report(fixture, first)
		for repeat in range(1, REPEATS):
			for key in COMPARED:
				_check(results.get("%s#%d" % [fixture.id, repeat], {}).get(key) == first[key], "%s repeat %d identical %s" % [fixture.id, repeat, key])
		var fallen: Array = first.roll_result.fallen_positions
		summary[fixture.id] = {"fallen": fallen, "standing": first.knockdown_log.standing, "gutter": first.knockdown_log.gutter, "curve_m": curve_of(first),
			"accuracy": first.roll_result.accuracy, "settle": first.knockdown_log.settle, "ticks": first.knockdown_log.ticks,
			"chain": first.knockdown_log.knockdowns.map(func(k): return [k.position, k.cause, k.source_position]),
			"digest": JSON.stringify(first.final_state, "", true, true).sha256_text()}
		if results.has(fixture.id + "+nudge"):
			nudged += 1
			var nudge: Array = results[fixture.id + "+nudge"].roll_result.fallen_positions
			summary[fixture.id].nudged_fallen = nudge
			if nudge != fallen:
				changed += 1
	_hook_relations(summary)
	for idle in [13, 97]:
		for key in COMPARED:
			_check(results.get("pocket@idle%d" % idle, {}).get(key) == results.get("pocket#0", {}).get(key), "aim delay %d ticks cannot change %s" % [idle, key])
	await _second_roll_round_trip(tree, fixtures)
	await _neon(tree, fixtures)
	await _salvage(tree, fixtures)
	await _royal(tree, fixtures)
	await _spectral(tree, fixtures)
	await _foundry(tree, fixtures)
	await _phasing(tree, fixtures)
	await _floating(tree, fixtures)
	await _blasting(tree, fixtures)
	await _foundry_mass(tree, fixtures)
	await _braced(tree, fixtures)
	await _nature(tree, fixtures)
	await _nature_lanes(tree, fixtures)
	await _cards(tree, fixtures)
	await _puzzles(tree)
	await _whole_ball(tree)
	var report := {"engine": Engine.get_version_info().string, "physics_engine": ProjectSettings.get_setting("physics/3d/physics_engine"),
		"ticks_per_second": Engine.physics_ticks_per_second, "simulations": results.size(), "elapsed_ms": Time.get_ticks_msec() - started,
		"sensitivity": {"start_x_delta": 0.002, "nudged": nudged, "changed_outcome": changed},
		"digest": JSON.stringify(summary, "", true, true).sha256_text(), "throws": summary, "failures": failures}
	if not report_path.is_empty():
		var file := FileAccess.open(report_path, FileAccess.WRITE)
		file.store_string(JSON.stringify(report, "  ", true, true))
	print("PHYSICS simulations=%d elapsed_ms=%d sensitivity_changed=%d/%d digest=%s" % [results.size(), report.elapsed_ms, changed, nudged, report.digest])
	for id in summary:
		print("PHYSICS %s fallen=%s gutter=%s curve_m=%+.3f settle=%s ticks=%d" % [id, str(summary[id].fallen), str(summary[id].gutter), summary[id].curve_m, summary[id].settle, summary[id].ticks])
	return failures

## Hook grows with spin, mirrors exactly with its sign, and shrinks with speed.
func _hook_relations(summary: Dictionary) -> void:
	var curve := func(id: String) -> float: return summary.get(id, {}).get("curve_m", NAN)
	_check(curve.call("curve_right_25") < curve.call("curve_right_50") and curve.call("curve_right_50") < curve.call("curve_right_100"), "hook grows with spin")
	_check(absf(curve.call("curve_right_50") + curve.call("curve_left_50")) < 1e-4, "hook mirrors exactly with spin sign")
	_check(curve.call("curve_right_50_slow") > curve.call("curve_right_50") and curve.call("curve_right_50") > curve.call("curve_right_50_fast"), "faster throws hook less")
	_check(absf(summary.get("pocket", {}).get("curve_m", 1.0)) < 1e-4, "spin 0 stays straight")

## E18-C13 (E17-L02): the Neon rules and lanes change the roll as written, and only
## when in force (these runs stay out of the digest, which covers the standard lane).
## E18-C14: what a thrown card brings to its own roll (LaneWorld.rules). These runs
## stay out of the digest, like the Neon ones.
## - gutter_rebound: a ball that reaches the gutter edge before any pin is turned back
##   once, and its pinfall counts; a second time it is a gutter ball; a roll that
##   stays on the lane is untouched.
## - oil_hold: the ball meets every lane as House Oil.
## - spin_scale: a modification's hook multiplier, the same arithmetic as Oil Slick's.
func _cards(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var rebound := {"gutter_rebound": true}
	# Aimed off the right edge about a third of the way down the lane.
	var stray := launch_of({"start_x": 0.45, "angle_deg": 2.4, "power": 0.6}, "stray")
	# Steep enough to cross the whole lane after the rebound, into the other gutter.
	var wild := launch_of({"start_x": 0.6, "angle_deg": 12.0, "power": 0.5}, "wild")
	await _run_jobs(tree, [
		["c14.stray", full, stray, 0],
		["c14.rebound", full, stray, 0, rebound],
		["c14.rebound#1", full, stray, 0, rebound],
		["c14.wild", full, wild, 0, rebound],
		["c14.on_lane", full, launch_of(by.pocket, "on_lane"), 0, rebound],
		["c14.hold_long", full, launch_of(by.curve_right_50, "hold_long"), 0, {"oil_hold": true}, Lane.LONG_OIL],
		["c14.hold_two_tone", full, launch_of(by.curve_left_50, "hold_tt"), 0, {"oil_hold": true}, Lane.TWO_TONE],
		["c14.spin_half", full, launch_of(by.curve_right_50, "spin_half"), 0, {"spin_scale": 0.5}],
		["c14.spin_more", full, launch_of(by.curve_right_50, "spin_more"), 0, {"spin_scale": 1.3}]])
	var log_of := func(key: String) -> Dictionary: return results.get(key, {}).get("knockdown_log", {})
	var fell := func(key: String) -> int: return results.get(key, {}).get("roll_result", {}).get("fallen_positions", []).size()
	_check(log_of.call("c14.stray").get("gutter") == true and fell.call("c14.stray") == 0 and not log_of.call("c14.stray").has("rebounded"),
		"the stray throw is a gutter ball without a rebound")
	var saved: Dictionary = log_of.call("c14.rebound")
	_check(saved.get("rebounded") == true and saved.get("gutter") == false, "Bumper Guard's rebound turns the stray throw back (it is not a gutter ball)")
	_check(fell.call("c14.rebound") > 0 and saved.get("voided_positions", [0]).is_empty(), "the rebounded ball's pinfall counts (%d down)" % fell.call("c14.rebound"))
	_check(Contracts.validate("knockdown_log", saved).is_empty(), "a rebounded roll's log passes the contract: %s" % str(Contracts.validate("knockdown_log", saved)))
	_check(results.get("c14.rebound", {}).get("final_state") == results.get("c14.rebound#1", {}).get("final_state") and not saved.is_empty(), "a rebounded roll repeats exactly")
	var twice: Dictionary = log_of.call("c14.wild")
	_check(twice.get("rebounded") == true and twice.get("gutter") == true and fell.call("c14.wild") == 0, "it rebounds once: A ball that leaves the lane again is a gutter ball")
	_check(results.get("c14.on_lane", {}).get("final_state") == results.get("pocket#0", {}).get("final_state") and not log_of.call("c14.on_lane").has("rebounded"),
		"a roll that stays on the lane is exactly the roll without the modification")
	_check(results.get("c14.hold_long", {}).get("final_state") == results.get("curve_right_50#0", {}).get("final_state"), "a ball that holds its hook rolls on Long Oil exactly as on House Oil")
	_check(results.get("c14.hold_two_tone", {}).get("final_state") == results.get("curve_left_50#0", {}).get("final_state"), "and on Two-Tone's dry half exactly as on House Oil")
	_check(results.get("c14.spin_half", {}).get("final_state") == results.get("neon.slick", {}).get("final_state") and results.has("c14.spin_half"),
		"a modification's hook scale of 0.5 rolls exactly as Oil Slick's halving")
	_check(curve_of(results.get("c14.spin_more", {})) > curve_of(results.get("curve_right_50#0", {})), "a hook scale above 1 hooks further (%.3f vs %.3f m)" % [
		curve_of(results.get("c14.spin_more", {})), curve_of(results.get("curve_right_50#0", {}))])
	print("PHYSICS cards rebound_down=%d wild_gutter=%s spin_more=%.3f" % [fell.call("c14.rebound"), str(twice.get("gutter")), curve_of(results.get("c14.spin_more", {}))])

func _neon(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var narrow := {"gutter_edge": Lane.LANE_HALF_WIDTH - 2 * Lane.BOARD_WIDTH}
	# From near the right edge, drifting out: it crosses the narrowed edge before the
	# deck but would reach the real gutter only past the pit.
	var drift := launch_of({"start_x": 0.69, "angle_deg": 0.4, "power": 0.6}, "drift")
	var strobe_ring := launch_of(by.pocket, "strobe")
	strobe_ring.ring_radius = 0.075
	await _run_jobs(tree, [
		["neon.slick", full, launch_of(by.curve_right_50, "slick"), 0, {"hook_scale": 0.5}],
		["neon.slick#1", full, launch_of(by.curve_right_50, "slick"), 0, {"hook_scale": 0.5}],
		["neon.long_oil", full, launch_of(by.curve_right_50, "long"), 0, {}, Lane.LONG_OIL],
		["neon.two_tone_right", full, launch_of(by.curve_right_50, "tt_right"), 0, {}, Lane.TWO_TONE],
		["neon.two_tone_left", full, launch_of(by.curve_left_50, "tt_left"), 0, {}, Lane.TWO_TONE],
		["neon.drift", rack_of([7]), drift, 0],
		["neon.drift_narrow", rack_of([7]), drift, 0, narrow],
		["neon.strobe", full, strobe_ring, 0, {"zone_scale": 0.5}],
		["neon.strobe_off", full, strobe_ring, 0],
		["neon.left_line", full, launch_of({"start_x": -0.5, "angle_deg": 0.0, "power": 0.6}, "left_line"), 0, {}, Lane.TWO_TONE],
		["neon.right_line", full, launch_of({"start_x": 0.5, "angle_deg": 0.0, "power": 0.6}, "right_line"), 0, {}, Lane.TWO_TONE]])
	var hook := func(key: String) -> float: return curve_of(results.get(key, {})) if results.has(key) else NAN
	var base: float = hook.call("curve_right_50#0")
	var left: float = hook.call("curve_left_50#0")
	_check(hook.call("neon.slick") > 0.0 and hook.call("neon.slick") < base * 0.75, "Oil Slick bends a curve less (%.3f vs %.3f m)" % [hook.call("neon.slick"), base])
	_check(results.get("neon.slick", {}).get("final_state") == results.get("neon.slick#1", {}).get("final_state"), "Oil Slick rolls repeat exactly")
	_check(hook.call("neon.long_oil") > 0.0 and hook.call("neon.long_oil") < base, "Long Oil bends a curve less (%.3f vs %.3f m)" % [hook.call("neon.long_oil"), base])
	_check(results.get("neon.two_tone_right", {}).get("final_state") == results.get("curve_right_50#0", {}).get("final_state"), "Two-Tone leaves a ball on the right half exactly as House Oil")
	_check(hook.call("neon.two_tone_left") < left, "Two-Tone's dry left half hooks a left curve further (%.3f vs %.3f m)" % [hook.call("neon.two_tone_left"), left])
	var free: Dictionary = results.get("neon.drift", {}).get("knockdown_log", {})
	var ruled: Dictionary = results.get("neon.drift_narrow", {})
	_check(free.get("gutter") == false and ruled.get("knockdown_log", {}).get("gutter") == true and ruled.get("roll_result", {}).get("fallen_positions", [1]).is_empty(),
		"Narrow Lane makes a ball crossing its edge a gutter ball (it is not one on the standard lane)")
	_check(not ruled.is_empty() and absf(float(ruled.final_state.ball[0])) > Lane.LANE_HALF_WIDTH, "the rail carries a Narrow Lane gutter ball into the gutter")
	for key in ["neon.strobe", "neon.strobe_off"]:
		var r: Dictionary = results.get(key, {})
		var scale := 0.5 if key == "neon.strobe" else 1.0
		_check(not r.is_empty() and r.roll_result.accuracy == Lane.grade_accuracy(r.knockdown_log.target_crossed, r.knockdown_log.target_offset - r.launch.target_x, r.launch.ring_radius, scale),
			"%s grades with zone scale %.1f" % [key, scale])
	# E18-C17: the log says when the ball was left of the centre board at 34 ft, and
	# only then (so older logs and the digest are unchanged).
	var left_log: Dictionary = results.get("neon.left_line", {}).get("knockdown_log", {})
	var right_log: Dictionary = results.get("neon.right_line", {}).get("knockdown_log", {})
	_check(left_log.get("left_side", false) == true and not right_log.is_empty() and not right_log.has("left_side"), "a line left of the centre board at 34 ft is logged as left_side; a right line is not")
	print("PHYSICS neon slick=%.3f long_oil=%.3f base=%.3f two_tone_left=%.3f left=%.3f strobe=%s off=%s" % [hook.call("neon.slick"), hook.call("neon.long_oil"), base, hook.call("neon.two_tone_left"), left,
		results.get("neon.strobe", {}).get("roll_result", {}).get("accuracy"), results.get("neon.strobe_off", {}).get("roll_result", {}).get("accuracy")])

## E18-C20: Grit slows the ball before the rack, and a heavier ball loses less;
## Warped Boards pushes a straight line right. Both repeat exactly, and a ball that
## meets every lane as House Oil (oil_hold) rolls as on House Oil.
func _salvage(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var heavy := {"balls": {"ball.house": {"mass_scale": 1.6, "spin_response": 1.0}}}
	var slow := launch_of({"start_x": 0.25, "angle_deg": -0.6, "power": 0.0}, "slow")
	var line := launch_of({"start_x": 0.0, "angle_deg": 0.0, "power": 0.5}, "line")
	await _run_jobs(tree, [
		["salvage.house", full, launch_of(by.pocket, "house"), 0],
		["salvage.grit", full, launch_of(by.pocket, "grit"), 0, {}, Lane.GRIT],
		["salvage.grit#1", full, launch_of(by.pocket, "grit"), 0, {}, Lane.GRIT],
		["salvage.heavy_house", full, launch_of(by.pocket, "heavy"), 0, {}, "lane.house", heavy],
		["salvage.heavy_grit", full, launch_of(by.pocket, "heavy_grit"), 0, {}, Lane.GRIT, heavy],
		["salvage.slow_grit", full, slow, 0, {}, Lane.GRIT],
		["salvage.held_grit", full, launch_of(by.pocket, "held"), 0, {"oil_hold": true}, Lane.GRIT],
		["salvage.line", full, line, 0],
		["salvage.warped", full, line, 0, {}, Lane.WARPED_BOARDS],
		["salvage.warped#1", full, line, 0, {}, Lane.WARPED_BOARDS],
		["salvage.held_warped", full, line, 0, {"oil_hold": true}, Lane.WARPED_BOARDS],
		# E18-C24: Ballast's weight on the House ball; True Rail's grip on Warped Boards.
		["salvage.ballast_house", full, launch_of(by.pocket, "ballast"), 0, {"mass_scale": 1.6}, "lane.house"],
		["salvage.ballast_grit", full, launch_of(by.pocket, "ballast_grit"), 0, {"mass_scale": 1.6}, Lane.GRIT],
		["salvage.rail_warped", full, line, 0, {"drift_hold": true}, Lane.WARPED_BOARDS],
		["salvage.rail_grit", full, launch_of(by.pocket, "rail_grit"), 0, {"drift_hold": true}, Lane.GRIT]])
	var contact := func(key: String) -> int: return int(results.get(key, {}).get("first_contact_tick", -1))
	var offset := func(key: String) -> float: return float(results.get(key, {}).get("knockdown_log", {}).get("target_offset", NAN)) * Lane.LANE_HALF_WIDTH
	var lost: int = contact.call("salvage.grit") - contact.call("salvage.house")
	var heavy_lost: int = contact.call("salvage.heavy_grit") - contact.call("salvage.heavy_house")
	_check(contact.call("salvage.house") > 0 and lost >= 6, "Grit slows the ball before the rack (%d ticks later)" % lost)
	_check(heavy_lost > 0 and heavy_lost < lost, "a heavier ball loses less to Grit (%d ticks against %d)" % [heavy_lost, lost])
	_check(results.get("salvage.grit", {}).get("final_state") == results.get("salvage.grit#1", {}).get("final_state"), "Grit rolls repeat exactly")
	_check(contact.call("salvage.slow_grit") > 0 and results.get("salvage.slow_grit", {}).get("knockdown_log", {}).get("target_crossed") == true, "the slowest throw still reaches the rack through Grit")
	_check(results.get("salvage.held_grit", {}).get("final_state") == results.get("salvage.house", {}).get("final_state"), "an oil-holding ball meets Grit as House Oil")
	var drift: float = offset.call("salvage.warped") - offset.call("salvage.line")
	_check(drift > 0.05 and drift < 0.3, "Warped Boards pushes a straight line right (%.3f m at the pins)" % drift)
	_check(results.get("salvage.warped", {}).get("final_state") == results.get("salvage.warped#1", {}).get("final_state"), "Warped Boards rolls repeat exactly")
	_check(results.get("salvage.held_warped", {}).get("final_state") == results.get("salvage.line", {}).get("final_state"), "an oil-holding ball meets Warped Boards as House Oil")
	var ballast_lost: int = contact.call("salvage.ballast_grit") - contact.call("salvage.ballast_house")
	_check(ballast_lost > 0 and ballast_lost < lost and ballast_lost == heavy_lost, "Ballast's weight carries through Grit as a heavy ball does (%d ticks against %d)" % [ballast_lost, lost])
	_check(results.get("salvage.ballast_house", {}).get("final_state") == results.get("salvage.heavy_house", {}).get("final_state"), "Ballast on the House ball rolls exactly as a ball of that weight")
	_check(results.get("salvage.rail_warped", {}).get("final_state") == results.get("salvage.line", {}).get("final_state"), "True Rail meets Warped Boards with no drift")
	_check(results.get("salvage.rail_grit", {}).get("final_state") == results.get("salvage.grit", {}).get("final_state"), "True Rail does nothing against Grit")
	print("PHYSICS salvage grit_ticks=+%d heavy=+%d slow_contact=%d warped_drift=%.3f fallen house=%s grit=%s line=%s warped=%s" % [lost, heavy_lost, contact.call("salvage.slow_grit"), drift,
		str(results.get("salvage.house", {}).get("roll_result", {}).get("fallen_positions")), str(results.get("salvage.grit", {}).get("roll_result", {}).get("fallen_positions")),
		str(results.get("salvage.line", {}).get("roll_result", {}).get("fallen_positions")), str(results.get("salvage.warped", {}).get("roll_result", {}).get("fallen_positions"))])

## E18-C29: Royal's lanes. Brass Inlay: a straight ball down the middle runs as on House
## Oil, a curve thrown down the middle loses its hook, a curve off the strip is House Oil,
## and an oil-holding ball meets it as House Oil. The Crowned Lane: the centre runs true,
## an off-centre ball drifts outward, further the further out it starts, and an
## oil-holding ball meets it as House Oil. Both repeat exactly.
func _royal(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var line := launch_of({"start_x": 0.0, "angle_deg": 0.0, "power": 0.5}, "line")
	var curve := launch_of({"start_x": 0.0, "angle_deg": -1.2, "power": 0.5, "spin": 0.7}, "curve")
	var wide := launch_of({"start_x": 0.45, "angle_deg": -0.8, "power": 0.5, "spin": 0.5}, "wide")
	var near := launch_of({"start_x": 0.15, "angle_deg": 0.0, "power": 0.5}, "near")
	var far := launch_of({"start_x": 0.3, "angle_deg": 0.0, "power": 0.5}, "far")
	await _run_jobs(tree, [
		["royal.line", full, line, 0],
		["royal.inlay_line", full, line, 0, {}, Lane.INLAY],
		["royal.curve", full, curve, 0],
		["royal.inlay_curve", full, curve, 0, {}, Lane.INLAY],
		["royal.inlay_curve#1", full, curve, 0, {}, Lane.INLAY],
		["royal.held_inlay", full, curve, 0, {"oil_hold": true}, Lane.INLAY],
		["royal.wide", full, wide, 0],
		["royal.inlay_wide", full, wide, 0, {}, Lane.INLAY],
		["royal.crowned_line", full, line, 0, {}, Lane.CROWNED],
		["royal.near", full, near, 0],
		["royal.crowned_near", full, near, 0, {}, Lane.CROWNED],
		["royal.far", full, far, 0],
		["royal.crowned_far", full, far, 0, {}, Lane.CROWNED],
		["royal.crowned_far#1", full, far, 0, {}, Lane.CROWNED],
		["royal.held_crowned", full, far, 0, {"oil_hold": true}, Lane.CROWNED],
		["royal.pocket", full, launch_of(by.pocket, "pocket"), 0],
		["royal.crowned_pocket", full, launch_of(by.pocket, "crowned_pocket"), 0, {}, Lane.CROWNED]])
	var offset := func(key: String) -> float: return float(results.get(key, {}).get("knockdown_log", {}).get("target_offset", NAN)) * Lane.LANE_HALF_WIDTH
	var hook := func(key: String) -> float: return curve_of(results.get(key, {}))
	var same := func(a: String, b: String) -> bool: return not results.get(a, {}).is_empty() and results.get(a, {}).get("final_state") == results.get(b, {}).get("final_state")
	var line_gap: float = absf(offset.call("royal.inlay_line") - offset.call("royal.line"))
	_check(line_gap < 0.01, "Brass Inlay: a straight ball down the middle runs as on House Oil (%.4f m apart)" % line_gap)
	_check(hook.call("royal.curve") > 0.05 and hook.call("royal.inlay_curve") < hook.call("royal.curve") * 0.4,
		"Brass Inlay: a curve thrown down the middle loses its hook (%.3f m against %.3f)" % [hook.call("royal.inlay_curve"), hook.call("royal.curve")])
	_check(same.call("royal.inlay_curve", "royal.inlay_curve#1"), "Brass Inlay rolls repeat exactly")
	_check(same.call("royal.held_inlay", "royal.curve"), "an oil-holding ball meets Brass Inlay as House Oil")
	_check(same.call("royal.inlay_wide", "royal.wide"), "Brass Inlay: a curve that stays off the strip rolls as on House Oil")
	var centre_gap: float = absf(offset.call("royal.crowned_line") - offset.call("royal.line"))
	var near_drift: float = offset.call("royal.crowned_near") - offset.call("royal.near")
	var far_drift: float = offset.call("royal.crowned_far") - offset.call("royal.far")
	var pocket_drift: float = offset.call("royal.crowned_pocket") - offset.call("royal.pocket")
	_check(centre_gap < 0.005, "Crowned Lane: the centre runs true (%.4f m)" % centre_gap)
	_check(near_drift > 0.01 and far_drift > near_drift * 1.5, "Crowned Lane: an off-centre ball drifts outward, more the further out (%.3f m from 0.15, %.3f m from 0.3)" % [near_drift, far_drift])
	_check(pocket_drift > 0.01, "Crowned Lane: the pocket line drifts toward the gutter (%.3f m)" % pocket_drift)
	_check(same.call("royal.crowned_far", "royal.crowned_far#1"), "Crowned Lane rolls repeat exactly")
	_check(same.call("royal.held_crowned", "royal.far"), "an oil-holding ball meets the Crowned Lane as House Oil")
	var fell := func(key: String) -> String: return str(results.get(key, {}).get("roll_result", {}).get("fallen_positions"))
	print("PHYSICS royal inlay line_gap=%.4f hook house=%.3f inlay=%.3f · crowned centre=%.4f near=%.3f far=%.3f pocket=%.3f · fallen pocket=%s crowned_pocket=%s curve=%s inlay_curve=%s" % [
		line_gap, hook.call("royal.curve"), hook.call("royal.inlay_curve"), centre_gap, near_drift, far_drift, pocket_drift,
		fell.call("royal.pocket"), fell.call("royal.crowned_pocket"), fell.call("royal.curve"), fell.call("royal.inlay_curve")])

## E18-C34: Spectral's lanes. The Mirror Line turns a hook back past the oil and leaves a
## straight ball alone; the Ghost Line draws a ball toward the match's previous line,
## plays as House Oil with no previous line, and records the roll's own line.
func _spectral(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var line := launch_of({"start_x": 0.0, "angle_deg": 0.0, "power": 0.5}, "line")
	var curve := launch_of({"start_x": 0.0, "angle_deg": -1.2, "power": 0.5, "spin": 0.7}, "curve")
	var far := launch_of({"start_x": 0.3, "angle_deg": 0.0, "power": 0.5}, "far")
	await _run_jobs(tree, [
		["spectral.line", full, line, 0],
		["spectral.mirror_line", full, line, 0, {}, Lane.MIRROR],
		["spectral.curve", full, curve, 0],
		["spectral.mirror_curve", full, curve, 0, {}, Lane.MIRROR],
		["spectral.mirror_curve#1", full, curve, 0, {}, Lane.MIRROR],
		["spectral.held_mirror", full, curve, 0, {"oil_hold": true}, Lane.MIRROR],
		["spectral.far", full, far, 0],
		["spectral.ghost_far", full, far, 0, {}, Lane.GHOST_LINE],
		["spectral.ghost_line", full, line, 0, {}, Lane.GHOST_LINE]])
	var far_path: Array = results.get("spectral.ghost_far", {}).get("ghost_path", [])
	var line_path: Array = results.get("spectral.ghost_line", {}).get("ghost_path", [])
	await _run_jobs(tree, [
		["spectral.ghost_pulled", full, line, 0, {"ghost_path": far_path}, Lane.GHOST_LINE],
		["spectral.ghost_pulled#1", full, line, 0, {"ghost_path": far_path}, Lane.GHOST_LINE],
		["spectral.ghost_same", full, line, 0, {"ghost_path": line_path}, Lane.GHOST_LINE],
		["spectral.held_ghost", full, line, 0, {"ghost_path": far_path, "oil_hold": true}, Lane.GHOST_LINE]])
	var offset := func(key: String) -> float: return float(results.get(key, {}).get("knockdown_log", {}).get("target_offset", NAN)) * Lane.LANE_HALF_WIDTH
	var hook := func(key: String) -> float: return curve_of(results.get(key, {}))
	var same := func(a: String, b: String) -> bool: return not results.get(a, {}).is_empty() and results.get(a, {}).get("final_state") == results.get(b, {}).get("final_state")
	var line_gap: float = absf(offset.call("spectral.mirror_line") - offset.call("spectral.line"))
	_check(line_gap < 0.005, "Mirror Line: a straight ball runs as on House Oil (%.4f m apart)" % line_gap)
	_check(hook.call("spectral.curve") > 0.05 and hook.call("spectral.mirror_curve") < hook.call("spectral.curve") * 0.7,
		"Mirror Line: a hook bends back past the line (%.3f m against %.3f)" % [hook.call("spectral.mirror_curve"), hook.call("spectral.curve")])
	_check(same.call("spectral.mirror_curve", "spectral.mirror_curve#1"), "Mirror Line rolls repeat exactly")
	_check(same.call("spectral.held_mirror", "spectral.curve"), "an oil-holding ball meets the Mirror Line as House Oil")
	_check(same.call("spectral.ghost_far", "spectral.far") and same.call("spectral.ghost_line", "spectral.line"), "Ghost Line: with no previous line a roll plays as House Oil")
	_check(far_path.size() == Lane.ghost_samples() and line_path.size() == Lane.ghost_samples() and absf(float(far_path[0]) - 0.3 * Lane.LANE_HALF_WIDTH) < 0.02,
		"Ghost Line: a roll records its line, a sample a foot from 20 to 45 ft (%d samples)" % far_path.size())
	var pulled: float = offset.call("spectral.ghost_pulled") - offset.call("spectral.line")
	var same_gap: float = absf(offset.call("spectral.ghost_same") - offset.call("spectral.line"))
	var previous: float = offset.call("spectral.far") - offset.call("spectral.line")
	_check(pulled > 0.02 and pulled < previous, "Ghost Line: a ball is drawn toward the previous line, not past it (%.3f m of %.3f)" % [pulled, previous])
	_check(same_gap < 0.005, "Ghost Line: a ball on the previous line runs true (%.4f m)" % same_gap)
	_check(same.call("spectral.ghost_pulled", "spectral.ghost_pulled#1"), "Ghost Line rolls repeat exactly")
	_check(same.call("spectral.held_ghost", "spectral.line"), "an oil-holding ball feels no Ghost Line pull")
	var fell := func(key: String) -> String: return str(results.get(key, {}).get("roll_result", {}).get("fallen_positions"))
	print("PHYSICS spectral mirror line_gap=%.4f hook house=%.3f mirror=%.3f · ghost pulled=%.3f of %.3f same=%.4f · fallen curve=%s mirror_curve=%s line=%s pulled=%s" % [
		line_gap, hook.call("spectral.curve"), hook.call("spectral.mirror_curve"), pulled, previous, same_gap,
		fell.call("spectral.curve"), fell.call("spectral.mirror_curve"), fell.call("spectral.line"), fell.call("spectral.ghost_pulled")])

## E18-C41: Foundry's lanes and Heavy Set. The Rolling Mill carries a straight ball into
## a groove and leaves a curve alone; a Slag Heap lump knocks a ball that crosses it
## aside, a heavier ball less, and a lump off the ball's line does nothing; Heavy Set's
## pins (×2.5) fall less to the same throws. These runs stay out of the digest.
func _foundry(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var line := launch_of({"start_x": 0.11, "angle_deg": 0.0, "power": 0.5}, "line")
	var off := launch_of({"start_x": 0.3, "angle_deg": 0.0, "power": 0.5}, "off")
	var curve := launch_of({"start_x": 0.6, "angle_deg": 0.0, "power": 0.5, "spin": -0.55}, "curve")
	var on_line := [{"x": 0.05, "f": 9.0}]
	var aside := [{"x": -0.3, "f": 9.0}]
	var jobs: Array = [
		["foundry.line", full, line, 0],
		["foundry.mill_line", full, line, 0, {}, Lane.ROLLING_MILL],
		["foundry.mill_line#1", full, line, 0, {}, Lane.ROLLING_MILL],
		["foundry.off", full, off, 0],
		["foundry.mill_off", full, off, 0, {}, Lane.ROLLING_MILL],
		["foundry.curve", full, curve, 0],
		["foundry.mill_curve", full, curve, 0, {}, Lane.ROLLING_MILL],
		["foundry.held_mill", full, line, 0, {"oil_hold": true}, Lane.ROLLING_MILL],
		["foundry.hopped_mill", full, line, 0, {"mill_hold": true}, Lane.ROLLING_MILL],
		["foundry.slag_line", full, line, 0, {"slag": on_line}, Lane.SLAG_HEAP],
		["foundry.slag_line#1", full, line, 0, {"slag": on_line}, Lane.SLAG_HEAP],
		["foundry.heavy_line", full, line, 0, {"mass_scale": 1.35}],
		["foundry.heavy_slag", full, line, 0, {"slag": on_line, "mass_scale": 1.35}, Lane.SLAG_HEAP],
		["foundry.slag_aside", full, line, 0, {"slag": aside}, Lane.SLAG_HEAP],
		["foundry.held_slag", full, line, 0, {"slag": on_line, "oil_hold": true}, Lane.SLAG_HEAP],
		["foundry.rolled_slag", full, line, 0, {"slag": on_line, "slag_hold": true}, Lane.SLAG_HEAP],
		["foundry.coat_house", full, line, 0, {"mill_hold": true, "slag_hold": true}],
		["foundry.coat_curve", full, curve, 0, {"mill_hold": true}, Lane.ROLLING_MILL],
		["foundry.coat_aside", full, line, 0, {"slag": aside, "slag_hold": true}, Lane.SLAG_HEAP]]
	var heavy_keys: Array = []
	for sx in [0.0, 0.04, 0.08, 0.11, 0.14, 0.18]:
		for power in [0.5, 0.8]:
			var throw := launch_of({"start_x": sx, "angle_deg": 0.0, "power": power}, "set")
			for scale in [1.0, 2.5]:
				var key := "foundry.set_%.2f_%.1f_x%.1f" % [sx, power, scale]
				jobs.append([key, full, throw, 0, {} if scale == 1.0 else {"pin_mass_scale": scale}])
				heavy_keys.append(key)
	await _run_jobs(tree, jobs)
	var offset := func(key: String) -> float: return float(results.get(key, {}).get("knockdown_log", {}).get("target_offset", NAN)) * Lane.LANE_HALF_WIDTH
	var same := func(a: String, b: String) -> bool: return not results.get(a, {}).is_empty() and results.get(a, {}).get("final_state") == results.get(b, {}).get("final_state")
	var fell := func(key: String) -> int: return results.get(key, {}).get("roll_result", {}).get("fallen_positions", []).size()
	var milled: float = offset.call("foundry.mill_line")
	var groove: float = Lane.groove_x(milled)
	_check(absf(milled - groove) < 0.012 and absf(milled - offset.call("foundry.line")) > 0.03,
		"Rolling Mill: a straight pocket line leaves the steel in a groove (%.3f m, groove %.3f; %.3f on House Oil)" % [milled, groove, offset.call("foundry.line")])
	var milled_off: float = offset.call("foundry.mill_off")
	_check(absf(milled_off - Lane.groove_x(milled_off)) < 0.012, "Rolling Mill: a straight line from elsewhere lands in a groove too (%.3f m)" % milled_off)
	_check(same.call("foundry.mill_line", "foundry.mill_line#1"), "Rolling Mill rolls repeat exactly")
	_check(same.call("foundry.mill_curve", "foundry.curve"), "Rolling Mill: a curve hops the grooves and rolls as on House Oil")
	_check(same.call("foundry.held_mill", "foundry.line") and same.call("foundry.hopped_mill", "foundry.line"), "an oil-holding ball, or one that hops the grooves, meets the Rolling Mill as House Oil")
	var knocked: float = offset.call("foundry.slag_line") - offset.call("foundry.line")
	var heavy_knocked: float = offset.call("foundry.heavy_slag") - offset.call("foundry.heavy_line")
	_check(knocked > 0.02 and results.get("foundry.slag_line", {}).get("slag_hits", []) == [0], "Slag Heap: a lump on the line knocks the ball aside, away from it (%.3f m)" % knocked)
	_check(heavy_knocked > 0.0 and heavy_knocked < knocked * 0.9, "Slag Heap: a heavier ball is knocked less (%.3f m against %.3f)" % [heavy_knocked, knocked])
	_check(same.call("foundry.slag_line", "foundry.slag_line#1"), "Slag Heap rolls repeat exactly")
	_check(same.call("foundry.slag_aside", "foundry.line") and results.get("foundry.slag_aside", {}).get("slag_hits", [-1]).is_empty(), "Slag Heap: a lump off the ball's line does nothing")
	_check(same.call("foundry.held_slag", "foundry.line") and same.call("foundry.rolled_slag", "foundry.line"), "an oil-holding ball, or one that rolls over the lumps, meets the Slag Heap as House Oil")
	# W20-16: LaneWorld records where the Flux Coat held, for its cue: once at the steel,
	# where a straight ball would have ridden a groove, and once at each lump it rolled over.
	var held := func(key: String) -> Array: return results.get(key, {}).get("held") if results.get(key, {}).get("held") is Array else [{}]
	var groove_hold: Array = held.call("foundry.hopped_mill")
	var lump_hold: Array = held.call("foundry.rolled_slag")
	_check(groove_hold.size() == 1 and groove_hold[0].get("kind", "") == "groove" and float(groove_hold[0].f) >= Lane.MILL_START_F and float(groove_hold[0].f) < Lane.MILL_START_F + 0.2,
		"the Flux Coat's hold on the Rolling Mill is recorded once, where the steel begins (%s)" % str(groove_hold))
	_check(lump_hold.size() == 1 and lump_hold[0].get("kind", "") == "lump" and is_equal_approx(float(lump_hold[0].x), 0.05) and is_equal_approx(float(lump_hold[0].f), 9.0),
		"and on the Slag Heap at the lump it rolled over (%s)" % str(lump_hold))
	_check(held.call("foundry.coat_house").is_empty() and held.call("foundry.coat_curve").is_empty() and held.call("foundry.coat_aside").is_empty(),
		"nothing on House Oil, for a curve that hops the grooves anyway, or beside a lump")
	var pins := {1.0: 0, 2.5: 0}
	var strikes := {1.0: 0, 2.5: 0}
	for key in heavy_keys:
		var scale := 2.5 if String(key).ends_with("x2.5") else 1.0
		pins[scale] += fell.call(key)
		strikes[scale] += 1 if fell.call(key) == 10 else 0
	_check(strikes[2.5] < strikes[1.0] and pins[2.5] < pins[1.0], "Heavy Set: the same twelve throws fell less (%d strikes and %d pins against %d and %d)" % [strikes[2.5], pins[2.5], strikes[1.0], pins[1.0]])
	print("PHYSICS foundry mill line=%.3f groove=%.3f oil=%.3f off=%.3f · slag knock=%.3f heavy=%.3f · heavy set strikes %d/%d pins %d/%d · fallen line=%d mill_line=%d slag_line=%d" % [
		milled, groove, offset.call("foundry.line"), milled_off, knocked, heavy_knocked, strikes[2.5], strikes[1.0], pins[2.5], pins[1.0],
		fell.call("foundry.line"), fell.call("foundry.mill_line"), fell.call("foundry.slag_line")])

## E18-C35: a phasing ball passes through the first pin it meets, and every ball through
## a phantom pin; neither ever knocks that pin down itself.
func _phasing(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var line := launch_of({"start_x": 0.0, "angle_deg": 0.0, "power": 0.5}, "line")
	var phantom := {"pins": {1: {"mass_scale": 1.0, "bounce": Lane.PIN_BOUNCE, "phantom": true}}}
	await _run_jobs(tree, [
		["phase.line", full, line, 0],
		["phase.first", full, line, 0, {"phase_first": true}],
		["phase.first#1", full, line, 0, {"phase_first": true}],
		["phase.phantom", full, line, 0, {}, "lane.house", phantom],
		["phase.phantom#1", full, line, 0, {}, "lane.house", phantom]])
	var log_of := func(key: String) -> Dictionary: return results.get(key, {}).get("knockdown_log", {})
	var by_ball := func(key: String, position: int) -> bool: return log_of.call(key).get("knockdowns", []).any(func(k): return int(k.position) == position and k.cause == "ball")
	var same := func(a: String, b: String) -> bool: return not results.get(a, {}).is_empty() and results.get(a, {}).get("final_state") == results.get(b, {}).get("final_state")
	_check(by_ball.call("phase.line", 1), "a straight ball down the middle knocks the head pin down itself")
	_check(int(log_of.call("phase.first").get("phased", 0)) == 1 and not by_ball.call("phase.first", 1),
		"phasing: the ball passes through the head pin, the first it meets, and never knocks it down (%s)" % str(log_of.call("phase.first").get("knockdowns", []).map(func(k): return [k.position, k.cause])))
	_check(not log_of.call("phase.line").has("phased") and not log_of.call("phase.phantom").has("phased"), "only a phasing ball reports a phased pin")
	_check(same.call("phase.first", "phase.first#1") and same.call("phase.phantom", "phase.phantom#1"), "phasing and phantom rolls repeat exactly")
	_check(not by_ball.call("phase.phantom", 1) and not same.call("phase.phantom", "phase.line"), "a phantom head pin: the ball passes through it, so only pins can fell it")
	var fell := func(key: String) -> String: return str(results.get(key, {}).get("roll_result", {}).get("fallen_positions"))
	print("PHYSICS phasing line=%s first=%s phantom=%s" % [fell.call("phase.line"), fell.call("phase.first"), fell.call("phase.phantom")])

## W19-9a: Apparition's floating ball (rules float and oil_hold, as ItemPhysics gives
## them) has no side spin, whatever the launch's: it rolls as a straight ball thrown the
## same way, on any lane, the Mirror Line and the Ghost Line included.
func _floating(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var curve := launch_of({"start_x": 0.2, "angle_deg": -1.2, "power": 0.5, "spin": -0.7}, "curve")
	var straight := launch_of({"start_x": 0.2, "angle_deg": -1.2, "power": 0.5, "spin": 0.0}, "curve")
	var floated := {"oil_hold": true, "float": true}
	var far_path: Array = results.get("spectral.ghost_far", {}).get("ghost_path", [])
	await _run_jobs(tree, [
		["float.hook", full, curve, 0],
		["float.straight", full, straight, 0],
		["float.curve", full, curve, 0, floated],
		["float.curve#1", full, curve, 0, floated],
		["float.long_oil", full, curve, 0, floated, Lane.LONG_OIL],
		["float.mirror", full, curve, 0, floated, Lane.MIRROR],
		["float.ghost", full, curve, 0, floated.merged({"ghost_path": far_path}), Lane.GHOST_LINE]])
	var same := func(a: String, b: String) -> bool: return not results.get(a, {}).is_empty() and results.get(a, {}).get("final_state") == results.get(b, {}).get("final_state")
	var hook := func(key: String) -> float: return curve_of(results.get(key, {}))
	_check(hook.call("float.hook") < -0.05, "the same launch hooks when it does not float (%.3f m)" % hook.call("float.hook"))
	_check(same.call("float.curve", "float.straight"), "a floating ball rolls as the straight ball thrown the same way: no hook (%.3f m against %.3f)" % [hook.call("float.curve"), hook.call("float.straight")])
	_check(same.call("float.curve", "float.curve#1"), "floating rolls repeat exactly")
	_check(same.call("float.long_oil", "float.straight") and same.call("float.mirror", "float.straight") and same.call("float.ghost", "float.straight"),
		"a floating ball ignores Long Oil, the Mirror Line and the Ghost Line")
	print("PHYSICS floating hook=%.3f floated=%.3f straight=%.3f fallen float=%s" % [hook.call("float.hook"), hook.call("float.curve"), hook.call("float.straight"),
		str(results.get("float.curve", {}).get("roll_result", {}).get("fallen_positions"))])

## W20-6 (E18-C43): blasts and splitting on a real lane (out of the digest, like every
## rule run). Each blast moves the standing pins within its radius, and a pin it moved
## first falls to it (cause "blast", its index); a falling pin's blast is once a frame;
## Chain Reaction's follows a blast that felled enough; a gutter ball's blast beside the
## gutter keeps what it felled. A split ball's halves cover more of the rack.
func _blasting(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var light := launch_of(by.light_right, "light")
	var burst := {"radius": 0.35, "impulse": 0.9}
	var spark := {"balls": {"ball.house": {"mass_scale": 1.0, "spin_response": 1.0, "contact_burst": burst}}}
	var fuse := {"pins": {5: {"mass_scale": 1.0, "bounce": Lane.PIN_BOUNCE, "burst": {"radius": 0.3, "impulse": 0.6}}}}
	var split := {"balls": {"ball.house": {"mass_scale": 1.0, "spin_response": 1.0, "split": {"at": 4.572, "mass": 0.55, "angle": 1.0}}}}
	var stray := launch_of({"start_x": 0.45, "angle_deg": 2.4, "power": 0.6}, "stray")
	var wide := launch_of({"start_x": 0.7, "angle_deg": 8.0, "power": 0.6}, "wide")
	await _run_jobs(tree, [
		["blast.light", full, light, 0],
		["blast.spark", full, light, 0, {}, "lane.house", spark],
		["blast.spark#1", full, light, 0, {}, "lane.house", spark],
		["blast.fuse", full, light, 0, {}, "lane.house", fuse],
		["blast.fuse_used", full, light, 0, {"fall_burst_used": true}, "lane.house", fuse],
		["blast.spot", full, light, 0, {"burst_spots": {5: {"radius": 0.3, "impulse": 0.6}}}],
		["blast.chain", full, light, 0, {"chain_blast": {"radius": 0.35, "impulse": 0.9, "min": 2}}, "lane.house", spark],
		["blast.stray", full, stray, 0],
		["blast.shrapnel", full, stray, 0, {"gutter_burst": burst}],
		["blast.shrapnel#1", full, stray, 0, {"gutter_burst": burst}],
		["blast.shrapnel_on_lane", full, light, 0, {"gutter_burst": burst}],
		["split.pocket", full, launch_of(by.pocket, "p"), 0, {}, "lane.house", split],
		["split.pocket#1", full, launch_of(by.pocket, "p"), 0, {}, "lane.house", split],
		["split.light", full, light, 0, {}, "lane.house", split],
		["split.wide", full, wide, 0, {}, "lane.house", split],
		["split.plain_wide", full, wide, 0]])
	var log_of := func(key: String) -> Dictionary: return results.get(key, {}).get("knockdown_log", {})
	var fell := func(key: String) -> Array: return results.get(key, {}).get("roll_result", {}).get("fallen_positions", [])
	var same := func(a: String, b: String) -> bool: return not results.get(a, {}).is_empty() and results.get(a, {}).get("final_state") == results.get(b, {}).get("final_state")
	var valid := func(key: String) -> bool: return not log_of.call(key).is_empty() and Contracts.validate("knockdown_log", log_of.call(key)).is_empty() \
		and Contracts.validate_log_for_result(results[key].roll_result, log_of.call(key)).is_empty()
	var caused := func(key: String, cause: String) -> Array: return log_of.call(key).get("knockdowns", []).filter(func(k): return k.cause == cause).map(func(k): return int(k.position))
	# The Spark Ball: the first pin the ball meets bursts its neighbours away.
	var sparked: Array = log_of.call("blast.spark").get("blasts", [])
	_check(valid.call("blast.spark") and sparked.size() == 1 and sparked[0].kind == "contact" and int(sparked[0].source_position) == 3 and not sparked[0].moved.is_empty(),
		"Spark: one blast at the first pin the ball meets (%s)" % str(sparked))
	_check(not caused.call("blast.spark", "blast").is_empty() and log_of.call("blast.spark").knockdowns.filter(func(k): return k.cause == "blast").all(func(k): return int(k.source_position) == 3 and int(k.chain_depth) == 1 and int(k.blast) == 1),
		"Spark: the pins it moved first fall to it, from the pin it burst (%s)" % str(caused.call("blast.spark", "blast")))
	_check(fell.call("blast.spark").size() > fell.call("blast.light").size(), "Spark: the light hit fells more (%d against %d)" % [fell.call("blast.spark").size(), fell.call("blast.light").size()])
	_check(same.call("blast.spark", "blast.spark#1"), "a blast repeats exactly")
	_check(not log_of.call("blast.light").has("blasts") and caused.call("blast.light", "blast").is_empty(), "no blast without a blasting item")
	# The Fuse Pin, and a named pin with its rule (the Powder Keg's).
	var fused: Array = log_of.call("blast.fuse").get("blasts", [])
	_check(valid.call("blast.fuse") and fused.size() == 1 and fused[0].kind == "fall" and int(fused[0].source_position) == 5 and fell.call("blast.fuse").size() > fell.call("blast.light").size(),
		"Fuse: pin 5's fall bursts the pins beside it, and more fall (%s; %s against %s)" % [str(fused), str(fell.call("blast.fuse")), str(fell.call("blast.light"))])
	_check(same.call("blast.fuse_used", "blast.light") and not log_of.call("blast.fuse_used").has("blasts"), "Fuse: once a frame; spent, the pin falls as Wood would")
	_check(same.call("blast.spot", "blast.fuse"), "a named pin bursts as a Fuse Pin does")
	# Chain Reaction.
	var chained: Array = log_of.call("blast.chain").get("blasts", [])
	_check(valid.call("blast.chain") and chained.size() == 2 and chained[1].kind == "chain" and int(chained[1].source_position) in fell.call("blast.chain") and int(chained[1].source_position) in log_of.call("blast.chain").knockdowns.filter(func(k): return int(k.get("blast", 0)) == 1).map(func(k): return int(k.position)),
		"Chain Reaction: a blast that felled enough sets off one more at a pin it felled (%s)" % str(chained))
	# The Shrapnel Coat: a gutter ball's blast beside the gutter.
	var shrapnel: Dictionary = log_of.call("blast.shrapnel")
	var kept: Array = shrapnel.get("knockdowns", [])
	_check(valid.call("blast.shrapnel") and shrapnel.get("gutter") == true and not kept.is_empty() and kept.all(func(k): return int(k.get("blast", 0)) == 1) and shrapnel.get("blasts", [{}])[0].get("kind") == "gutter",
		"Shrapnel: the gutter ball's blast fells pins and they count (%s)" % str(kept.map(func(k): return [k.position, k.cause])))
	var after: Array = results.get("blast.shrapnel", {}).get("rack_after", {}).get("standing", []).map(func(e): return int(e.position))
	_check(after.all(func(p): return p not in fell.call("blast.shrapnel")) and after.size() + fell.call("blast.shrapnel").size() == 10, "Shrapnel: what it felled is cleared; the rest are respotted")
	_check(fell.call("blast.stray").is_empty() and log_of.call("blast.stray").get("gutter") == true, "the same gutter ball fells nothing without it")
	_check(same.call("blast.shrapnel", "blast.shrapnel#1") and same.call("blast.shrapnel_on_lane", "blast.light"), "Shrapnel repeats exactly, and a roll that stays on the lane never blasts")
	# The Splitter Ball.
	var halves: Dictionary = results.get("split.pocket", {})
	_check(valid.call("split.pocket") and log_of.call("split.pocket").get("split") == true and halves.get("final_state", {}).has("ball_2") and not log_of.call("split.pocket").has("mass"),
		"Splitter: the ball splits in two; both are in the final state, the roll's mass is the thrown ball's")
	_check(same.call("split.pocket", "split.pocket#1"), "a split roll repeats exactly")
	_check(fell.call("split.light").size() > fell.call("blast.light").size(), "Splitter: the halves cover more of the rack on a light hit (%d against %d)" % [fell.call("split.light").size(), fell.call("blast.light").size()])
	_check(not log_of.call("split.wide").has("split") and same.call("split.wide", "split.plain_wide"), "Splitter: a ball off the lane at the arrows does not split")
	print("PHYSICS blasts light=%s spark=%s fuse=%s chain=%s shrapnel=%s · split pocket=%s light=%s" % [str(fell.call("blast.light")), str(fell.call("blast.spark")), str(fell.call("blast.fuse")),
		str(fell.call("blast.chain")), str(fell.call("blast.shrapnel")), str(fell.call("split.pocket")), str(fell.call("split.light"))])

## W20-9 (E18-C46): Hard Hat on a real lane (out of the digest, like every rule run). The
## standing pins are braced: only the ball knocks pins down, so a strike throw fells fewer
## and every knockdown is the ball's; blasts do not move a braced pin; it repeats exactly.
func _braced(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var pocket := launch_of(by.pocket, "p")
	var light := launch_of(by.light_right, "light")
	var braced := {"braced": true}
	var spark := {"balls": {"ball.house": {"mass_scale": 1.0, "spin_response": 1.0, "contact_burst": {"radius": 0.35, "impulse": 0.9}}}}
	await _run_jobs(tree, [
		["brace.pocket", full, pocket, 0, braced],
		["brace.pocket#1", full, pocket, 0, braced],
		["brace.light", full, light, 0, braced],
		["brace.keg", full, light, 0, braced.merged({"burst_spots": {3: {"radius": 0.3, "impulse": 0.6}}})],
		["brace.spark", full, light, 0, braced, "lane.house", spark]])
	var log_of := func(key: String) -> Dictionary: return results.get(key, {}).get("knockdown_log", {})
	var fell := func(key: String) -> Array: return results.get(key, {}).get("roll_result", {}).get("fallen_positions", [])
	var same := func(a: String, b: String) -> bool: return not results.get(a, {}).is_empty() and results.get(a, {}).get("final_state") == results.get(b, {}).get("final_state")
	var valid := func(key: String) -> bool: return not log_of.call(key).is_empty() and Contracts.validate("knockdown_log", log_of.call(key)).is_empty() \
		and Contracts.validate_log_for_result(results[key].roll_result, log_of.call(key)).is_empty()
	var by_ball := func(key: String) -> bool: return log_of.call(key).get("knockdowns", []).all(func(k): return k.cause == "ball")
	for key in ["brace.pocket", "brace.light", "brace.keg", "brace.spark"]:
		_check(valid.call(key) and log_of.call(key).get("braced") == true, key + ": a valid log that says the pins were braced")
		_check(not fell.call(key).is_empty() and by_ball.call(key), key + ": only the ball knocks pins down (%s)" % str(log_of.call(key).get("knockdowns", []).map(func(k): return [k.position, k.cause])))
	_check(fell.call("brace.pocket").size() < fell.call("pocket#0").size(), "Hard Hat: the pocket throw fells fewer braced (%s against %s)" % [str(fell.call("brace.pocket")), str(fell.call("pocket#0"))])
	_check(same.call("brace.pocket", "brace.pocket#1"), "a braced roll repeats exactly")
	for key in ["brace.pocket", "brace.light", "brace.keg", "brace.spark"]:
		_check(int(results.get(key, {}).get("loose_met", -1)) == 0, key + ": no pin in motion touches a pin let go for the ball (%s)" % str(results.get(key, {}).get("loose_met", -1)))
	_check(not log_of.call("pocket#0").has("braced"), "a plain roll's log says nothing of bracing")
	var moved := func(key: String) -> Array:
		var out: Array = []
		for blast in log_of.call(key).get("blasts", []):
			out.append_array(blast.get("moved", []))
		return out
	_check(not log_of.call("brace.keg").get("blasts", []).is_empty() and not log_of.call("brace.spark").get("blasts", []).is_empty() and moved.call("brace.keg").is_empty() and moved.call("brace.spark").is_empty(),
		"a blast (pin 3's fall, the Spark's contact) moves no braced pin (%s, %s)" % [str(log_of.call("brace.keg").get("blasts", [])), str(log_of.call("brace.spark").get("blasts", []))])
	print("PHYSICS braced pocket=%s (plain %s) light=%s (plain %s) keg=%s spark=%s" % [str(fell.call("brace.pocket")), str(fell.call("pocket#0")), str(fell.call("brace.light")),
		str(fell.call("blast.light")), str(fell.call("brace.keg")), str(fell.call("brace.spark"))])

## W21-2 (E18-C48): Nature's primitives on a real lane. Honey: a honeyed pin falls to a
## square hit alone (the ball's line within 8 cm of its centre), stays exactly where it
## stands otherwise, and nothing else moves it; Beeswax frees it on any contact, Smoker
## leaves no honey. Vines: the tied pin falls on the same tick wherever it stands, topples
## in view, and comes free of its honey. A tie or honey on pins that are not there does
## nothing; a roll without either is untouched (the digest).
func _nature(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var pocket := launch_of(by.pocket, "p")
	var at := func(x: float) -> Dictionary: return launch_of({"start_x": x / Lane.LANE_HALF_WIDTH, "angle_deg": 0.0, "power": 0.6}, "h")
	var five := {"sticky": [5]}
	var two: Dictionary = at.call(Lane.spot(2).x)
	var left: Dictionary = at.call(Lane.spot(2).x - 0.06) # drives the 2 into the 5
	var phantom := {"pins": {5: {"mass_scale": 1.0, "bounce": Lane.PIN_BOUNCE, "phantom": true}}}
	var spark := {"balls": {"ball.house": {"mass_scale": 1.0, "spin_response": 1.0, "contact_burst": {"radius": 0.35, "impulse": 0.9}}}}
	await _run_jobs(tree, [
		["honey.square", rack_of([5]), at.call(0.07), 0, five],
		["honey.off", rack_of([5]), at.call(0.1), 0, five],
		["honey.off_left", rack_of([5]), at.call(-0.1), 0, five],
		["honey.plain", rack_of([5]), at.call(0.1), 0, {}],
		["honey.wax", rack_of([5]), at.call(0.1), 0, five.merged({"honey_reach": 0.5})],
		["honey.smoke", rack_of([5]), at.call(0.1), 0, five.merged({"honey_off": true})],
		["honey.rack", full, pocket, 0, {"sticky": range(1, 11)}],
		["honey.rack#1", full, pocket, 0, {"sticky": range(1, 11)}],
		["honey.some", full, pocket, 0, {"sticky": [5, 9]}],
		["honey.gone", rack_of([5]), at.call(0.1), 0, {"sticky": [9]}],
		["honey.spark", rack_of([5, 8, 9]), at.call(0.0), 0, {"sticky": [8, 9]}, "lane.house", spark],
		["honey.phantom", rack_of([2, 5]), left, 0, {"sticky": [5]}, "lane.house", phantom],
		["honey.phantom_plain", rack_of([2, 5]), left, 0, {}, "lane.house", phantom],
		["vine.far", rack_of([2, 10]), two, 0, {"vines": [[2, 10]]}],
		["vine.far#1", rack_of([2, 10]), two, 0, {"vines": [[2, 10]]}],
		["vine.none", rack_of([2, 10]), two, 0, {}],
		["vine.honey", rack_of([2, 10]), two, 0, {"vines": [[10, 2]], "sticky": [10]}],
		["vine.brace", rack_of([2, 10]), two, 0, {"vines": [[2, 10]], "braced": true}],
		["vine.gone", rack_of([2, 10]), two, 0, {"vines": [[2, 7]]}],
		["vine.missed", rack_of([2, 10]), at.call(0.15), 0, {"vines": [[2, 10]]}]])
	var log_of := func(key: String) -> Dictionary: return results.get(key, {}).get("knockdown_log", {})
	var fell := func(key: String) -> Array: return results.get(key, {}).get("roll_result", {}).get("fallen_positions", [-1])
	var same := func(a: String, b: String) -> bool: return not results.get(a, {}).is_empty() and results.get(a, {}).get("final_state") == results.get(b, {}).get("final_state")
	for key in results.keys().filter(func(k): return String(k).begins_with("honey.") or String(k).begins_with("vine.")):
		_check(Contracts.validate("knockdown_log", log_of.call(key)).is_empty() and Contracts.validate_log_for_result(results[key].roll_result, log_of.call(key)).is_empty(), key + ": a valid log")
	_check(fell.call("honey.square") == [5] and fell.call("honey.off") == [] and fell.call("honey.off_left") == [] and fell.call("honey.plain") == [5],
		"a honeyed pin falls to a square hit alone; the same wide hit fells a plain pin")
	var stood: Dictionary = results.get("honey.off", {}).get("rack_after", {"standing": [{"x": 9.0, "f": 9.0}]}).standing[0]
	_check(Vector2(stood.x, stood.f).distance_to(Lane.spot(5)) < 1e-6, "and otherwise stays exactly on its spot")
	_check(fell.call("honey.wax") == [5] and fell.call("honey.smoke") == [5], "Beeswax frees it on any contact, and Smoker's roll has no honey")
	_check(log_of.call("honey.off").get("honeyed", []) == [5] and not log_of.call("honey.smoke").has("honeyed") and not log_of.call("honey.gone").has("honeyed") and not log_of.call("honey.plain").has("honeyed"), "the log names the pins honey held")
	_check(same.call("honey.gone", "honey.plain") and same.call("honey.smoke", "honey.plain"), "honey on a pin that is not there, or lifted, changes nothing")
	_check(log_of.call("honey.rack").get("knockdowns", [{"cause": ""}]).all(func(k): return k.cause == "ball") and fell.call("honey.rack").size() < fell.call("pocket#0").size(), "on a honeyed rack only the ball knocks pins down (%s)" % str(fell.call("honey.rack")))
	_check(same.call("honey.rack", "honey.rack#1") and int(results.get("honey.rack", {}).get("final_state", {}).size()) > 0, "a honeyed roll repeats exactly")
	_check(log_of.call("honey.some").get("knockdowns", []).filter(func(k): return int(k.position) in [5, 9]).all(func(k): return k.cause == "ball") and fell.call("honey.some").size() > 2, "the plain pins of a part-honeyed rack still topple each other (%s)" % str(fell.call("honey.some")))
	_check(not log_of.call("honey.spark").get("blasts", []).is_empty() and log_of.call("honey.spark").blasts[0].moved == [], "a blast moves no honeyed pin")
	_check(not log_of.call("honey.phantom").is_empty() and not bool(results["honey.phantom"].knockdown_log.knockdowns.any(func(k): return int(k.position) == 5 and k.cause == "ball")), "a phantom pin is never the ball's, honeyed or not")
	_check(5 in fell.call("honey.phantom") and same.call("honey.phantom", "honey.phantom_plain"), "and honey never holds it, or nothing could knock it down (%s)" % str(fell.call("honey.phantom")))
	var pull: Dictionary = log_of.call("vine.far").get("knockdowns", [{}, {}]).back()
	_check(fell.call("vine.far") == [2, 10] and fell.call("vine.none") == [2] and pull.get("cause", "") == "vine" and int(pull.get("source_position", 0)) == 2 and int(pull.get("tick", 0)) == int(log_of.call("vine.far").knockdowns[0].tick), "the ball fells the 2, and the 10 falls with it on the same tick (%s)" % str(pull))
	for key in ["vine.far", "vine.honey", "vine.brace"]:
		var pose: Array = results.get(key, {}).get("final_state", {}).get("10", [0, 0, 0, 0, 0, 0, 1])
		_check(fell.call(key) == [2, 10] and rad_to_deg((Quaternion(pose[3], pose[4], pose[5], pose[6]) * Vector3.UP).angle_to(Vector3.UP)) > 45.0, key + ": the pulled pin topples in view, free of what held it")
	_check(same.call("vine.far", "vine.far#1"), "a pull repeats exactly")
	_check(same.call("vine.gone", "vine.none") and fell.call("vine.missed") == [], "a tie to a pin that is not there does nothing, nor one whose pins both stand")
	print("PHYSICS nature rack=%s some=%s spark=%s" % [str(fell.call("honey.rack")), str(fell.call("honey.some")), str(fell.call("honey.spark"))])

## E18-C49: Nature's lanes. A thorn clump on the ball's line slows it, takes its spin and
## knocks it aside, a heavier ball less, once and never to a crawl; every match's clumps
## stop straight strikes and leave a wide hook's way clear. The wind moves a straight ball
## as far as it blows, whatever its mass, and never a curve. Moss drags a ball on an
## earlier line and slides it off, and lets one on fresh boards be. These runs stay out of
## the digest.
func _nature_lanes(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var line := launch_of({"start_x": 0.11, "angle_deg": 0.0, "power": 0.5}, "line")
	var slow := launch_of({"start_x": 0.11, "angle_deg": 0.0, "power": 0.0}, "slow")
	var curve := launch_of({"start_x": 0.6, "angle_deg": 0.0, "power": 0.5, "spin": -0.55}, "curve")
	var x := 0.11 * Lane.LANE_HALF_WIDTH
	var one := [{"x": x - 0.02, "f": 9.0, "r": 0.07}]
	var aside := [{"x": x - 0.1, "f": 9.0, "r": 0.07}]
	var row: Array = range(8).map(func(i): return {"x": x + (0.3 if i % 2 == 0 else -0.3), "f": 8.0 + i * 0.6, "r": 0.5}) # wide, and knocking it left and right in turn
	var strip: Array = range(Lane.moss_samples()).map(func(_i): return x - 0.01)
	var apart: Array = range(Lane.moss_samples()).map(func(_i): return x - 0.1)
	var jobs: Array = [
		["wild.line", full, line, 0], ["wild.curve", full, curve, 0], ["wild.heavy", full, line, 0, {"mass_scale": 1.35}],
		["wild.thorn", full, line, 0, {"thorns": one}, Lane.THORNS],
		["wild.thorn#1", full, line, 0, {"thorns": one}, Lane.THORNS],
		["wild.thorn_heavy", full, line, 0, {"thorns": one, "mass_scale": 1.35}, Lane.THORNS],
		["wild.thorn_aside", full, line, 0, {"thorns": aside}, Lane.THORNS],
		["wild.thorn_row", full, slow, 0, {"thorns": row}, Lane.THORNS],
		["wild.thorn_held", full, line, 0, {"thorns": row, "oil_hold": true}, Lane.THORNS],
		["wild.thorn_waved", full, line, 0, {"thorns": row, "thorn_hold": true}, Lane.THORNS],
		["wild.thorn_elsewhere", full, line, 0, {"thorns": row}],
		["wild.right", full, line, 0, {"wind": Lane.WIND_MAX}, Lane.WIND],
		["wild.right#1", full, line, 0, {"wind": Lane.WIND_MAX}, Lane.WIND],
		["wild.left", full, line, 0, {"wind": -Lane.WIND_MAX}, Lane.WIND],
		["wild.gentle", full, line, 0, {"wind": Lane.WIND_MIN}, Lane.WIND],
		["wild.right_heavy", full, line, 0, {"wind": Lane.WIND_MAX, "mass_scale": 1.35}, Lane.WIND],
		["wild.right_curve", full, curve, 0, {"wind": Lane.WIND_MAX}, Lane.WIND],
		["wild.right_held", full, line, 0, {"wind": Lane.WIND_MAX, "oil_hold": true}, Lane.WIND],
		["wild.right_elsewhere", full, line, 0, {"wind": Lane.WIND_MAX}],
		["wild.fresh", full, line, 0, {}, Lane.MOSS],
		["wild.moss", full, line, 0, {"moss": [strip]}, Lane.MOSS],
		["wild.moss#1", full, line, 0, {"moss": [strip]}, Lane.MOSS],
		["wild.moss_apart", full, line, 0, {"moss": [apart]}, Lane.MOSS],
		["wild.moss_held", full, line, 0, {"moss": [strip], "oil_hold": true}, Lane.MOSS],
		["wild.moss_waved", full, line, 0, {"moss": [strip], "moss_hold": true}, Lane.MOSS],
		["wild.moss_elsewhere", full, line, 0, {"moss": [strip]}]]
	# Straight throws at the pocket from across the lane, and hooks from the right edge, on
	# House Oil and on three matches' thorns.
	var kinds := {"straight": [], "hook": []}
	for from in [-0.6, -0.2, 0.1, 0.4]:
		for to in [0.02, 0.06]:
			kinds.straight.append(launch_of({"start_x": from, "angle_deg": rad_to_deg(atan((to - from * Lane.LANE_HALF_WIDTH) / (Lane.TARGET_PLANE_F - Lane.BALL_START_F))), "power": 0.85}, "straight"))
	for throw in [[0.607, 0.0, 0.7, -0.75], [0.759, -0.5, 0.7, -0.5], [0.759, 0.0, 0.7, -1.0], [0.607, 0.2, 0.6, -1.0]]:
		kinds.hook.append(launch_of({"start_x": throw[0], "angle_deg": throw[1], "power": throw[2], "spin": throw[3]}, "hook"))
	for kind in kinds:
		for i in kinds[kind].size():
			jobs.append(["wild.%s.oil.%d" % [kind, i], full, kinds[kind][i], 0])
			for seed in [1, 2, 3]:
				jobs.append(["wild.%s.thorns.%d.%d" % [kind, i, seed], full, kinds[kind][i], 0, {"thorns": Lane.thorn_clumps(seed)}, Lane.THORNS])
	await _run_jobs(tree, jobs)
	var offset := func(key: String) -> float: return float(results.get(key, {}).get("knockdown_log", {}).get("target_offset", NAN)) * Lane.LANE_HALF_WIDTH
	var same := func(a: String, b: String) -> bool: return not results.get(a, {}).is_empty() and results.get(a, {}).get("final_state") == results.get(b, {}).get("final_state")
	var met := func(key: String) -> int: return int(results.get(key, {}).get("first_contact_tick", 0))
	var knocked: float = offset.call("wild.thorn") - offset.call("wild.line")
	var heavy: float = offset.call("wild.thorn_heavy") - offset.call("wild.heavy")
	_check(knocked > 0.05 and results.get("wild.thorn", {}).get("thorn_hits", []) == [0] and met.call("wild.thorn") > met.call("wild.line") * 1.2, "Thorns: a clump on the line slows the ball and knocks it aside, away from it (%.3f m, first pin at %d against %d)" % [knocked, met.call("wild.thorn"), met.call("wild.line")])
	_check(heavy > 0.0 and heavy < knocked * 0.9, "Thorns: a heavier ball is knocked less (%.3f m against %.3f)" % [heavy, knocked])
	_check(same.call("wild.thorn", "wild.thorn#1"), "Thorns rolls repeat exactly")
	_check(same.call("wild.thorn_aside", "wild.line") and results.get("wild.thorn_aside", {}).get("thorn_hits", [-1]).is_empty(), "Thorns: a clump off the ball's line does nothing")
	_check(met.call("wild.thorn_row") > 0 and results.get("wild.thorn_row", {}).get("thorn_hits", []).size() == 8 and int(results.get("wild.thorn_row", {}).get("knockdown_log", {}).get("ticks", 9999)) < 1400,
		"Thorns: the slowest ball through clump after clump still reaches the pins in good time (%s, %d ticks)" % [str(results.get("wild.thorn_row", {}).get("thorn_hits")), int(results.get("wild.thorn_row", {}).get("knockdown_log", {}).get("ticks", 0))])
	_check(same.call("wild.thorn_held", "wild.line") and same.call("wild.thorn_waved", "wild.line") and same.call("wild.thorn_elsewhere", "wild.line"), "an oil-holding ball, one the thorns leave alone, and every other lane meet none")
	var blown := {}
	for key in ["right", "left", "gentle", "right_heavy"]:
		blown[key] = offset.call("wild." + key) - offset.call("wild.heavy" if key == "right_heavy" else "wild.line")
	_check(blown.right > 0.15 and absf(blown.right + blown.left) < 0.02 and blown.gentle > 0.03 and blown.gentle < blown.right * 0.4, "Wind: a straight ball is blown the way the wind goes, as far as it is strong (%s)" % str(blown))
	_check(absf(blown.right_heavy - blown.right) < 0.01, "Wind: whatever the ball's mass (%s)" % str(blown))
	_check(same.call("wild.right", "wild.right#1") and is_equal_approx(float(results.get("wild.right", {}).get("wind", 0.0)), Lane.WIND_MAX), "Wind rolls repeat exactly, and the report keeps the wind")
	_check(same.call("wild.right_curve", "wild.curve") and same.call("wild.right_held", "wild.line") and same.call("wild.right_elsewhere", "wild.line"), "Wind: a curve, an oil-holding ball and every other lane feel none")
	var slid: float = offset.call("wild.moss") - offset.call("wild.fresh")
	_check(slid > 0.03 and met.call("wild.moss") > met.call("wild.fresh") * 1.05 and float(results.get("wild.moss", {}).get("moss_run", 0.0)) > 1.0, "Moss: on an earlier line the ball drags and slides off it (%.3f m, first pin at %d against %d)" % [slid, met.call("wild.moss"), met.call("wild.fresh")])
	_check(same.call("wild.moss", "wild.moss#1"), "Moss rolls repeat exactly")
	var left_line: Array = results.get("wild.fresh", {}).get("moss_path", [])
	_check(same.call("wild.fresh", "wild.line") and left_line.size() == Lane.moss_samples() and left_line.all(func(v): return absf(float(v) - x) < 0.01), "Moss: the match's first roll runs as on House Oil and leaves its line")
	_check(["moss_apart", "moss_held", "moss_waved", "moss_elsewhere"].all(func(k): return same.call("wild." + k, "wild.line")), "Moss: beside the strips, for an oil-holding ball, for one the moss leaves alone and on every other lane there is none")
	_check(results.get("wild.moss_held", {}).get("moss_path", []).size() == Lane.moss_samples() and not results.get("wild.moss_elsewhere", {}).has("moss_path"), "every ball leaves its line on the Moss, and only there")
	var tally := {}
	for key in results.keys():
		if String(key).begins_with("wild.straight.") or String(key).begins_with("wild.hook."):
			var kind := ".".join(String(key).split(".").slice(1, 3))
			var row_of: Array = tally.get(kind, [0, 0])
			tally[kind] = [row_of[0] + int(results[key].roll_result.fallen_positions.size() == 10), row_of[1] + 1]
	var rate := func(kind: String) -> float: return float(tally.get(kind, [0, 1])[0]) / float(tally.get(kind, [0, 1])[1])
	_check(rate.call("straight.oil") >= 0.5 and rate.call("straight.thorns") <= 0.1, "Thorns stop straight strikes (%s)" % str(tally))
	_check(rate.call("hook.oil") >= 0.5 and rate.call("hook.thorns") >= rate.call("hook.oil") * 0.7, "and leave a hook its strikes (%s)" % str(tally))
	# W21-18: what the Moss Wrap went through, noted for its cue; no other ball notes any.
	var noted := func(key: String) -> Array: return results.get(key, {}).get("held") if results.get(key, {}).get("held") is Array else [{}]
	_check(noted.call("wild.thorn_waved").map(func(h): return [h.get("kind"), h.get("x"), h.get("f")]) == row.map(func(c): return ["thorns", c.x, c.f]), "each clump the Moss Wrap goes through is noted once, in order (%s)" % str(noted.call("wild.thorn_waved")))
	var brushed: Array = noted.call("wild.moss_waved")
	_check(brushed.size() == 1 and brushed[0].get("kind") == "moss" and float(brushed[0].get("f", -1.0)) >= Lane.MOSS_START_F and absf(float(brushed[0].get("x", 9.0)) - x) < 0.05, "an old line the Moss Wrap goes over is noted once, where it meets it (%s)" % str(brushed))
	_check(["thorn", "thorn_held", "thorn_aside", "thorn_elsewhere", "moss", "moss_held", "moss_apart", "moss_elsewhere"].all(func(k): return noted.call("wild." + k).is_empty()), "a ball without the wrap, off the clumps and lines, or on another lane notes none")
	print("PHYSICS nature lanes thorn=%.3f heavy=%.3f · wind=%s · moss slid=%.3f run=%s · strikes %s" % [knocked, heavy, str(blown), slid, str(results.get("wild.moss", {}).get("moss_run")), str(tally)])

## W20-6 (E18-C43): mass in play. The Counterweight's mass follows the rack (light on
## Wood, heavier for each heavy pin; Heavy Set makes every pin heavy); a slower roll meets
## the pins later; the report keeps the thrown ball's mass only when it is not standard.
func _foundry_mass(tree: SceneTree, fixtures: Array) -> void:
	var by := {}
	for fixture in fixtures:
		by[fixture.id] = fixture
	var full: Dictionary = rack_of(by.pocket.rack)
	var pocket := launch_of(by.pocket, "p")
	var counter := {"balls": {"ball.house": {"mass_scale": 1.0, "spin_response": 1.0, "rack_mass": {"per_heavy": 0.05, "all_wood": 0.9}}}}
	var heavy_two := counter.duplicate(true)
	heavy_two["pins"] = {1: {"mass_scale": 1.3, "bounce": Lane.PIN_BOUNCE}, 5: {"mass_scale": 1.3, "bounce": Lane.PIN_BOUNCE}}
	var slow := {"balls": {"ball.house": {"mass_scale": 1.0, "spin_response": 1.0, "speed_scale": 0.8}}}
	await _run_jobs(tree, [
		["mass.counter_wood", full, pocket, 0, {}, "lane.house", counter],
		["mass.counter_two", full, pocket, 0, {}, "lane.house", heavy_two],
		["mass.counter_set", full, pocket, 0, {"pin_mass_scale": 2.5}, "lane.house", counter],
		["mass.cored", full, pocket, 0, {"mass_scale": 1.2}],
		["mass.slow", full, pocket, 0, {}, "lane.house", slow]])
	var mass := func(key: String) -> float: return float(results.get(key, {}).get("knockdown_log", {}).get("mass", 1.0))
	_check(is_equal_approx(mass.call("mass.counter_wood"), 0.9) and is_equal_approx(mass.call("mass.counter_two"), 1.1) and is_equal_approx(mass.call("mass.counter_set"), 1.5),
		"Counterweight: 0.9 on Wood, 1.1 with two heavy pins, 1.5 under Heavy Set (%s, %s, %s)" % [mass.call("mass.counter_wood"), mass.call("mass.counter_two"), mass.call("mass.counter_set")])
	_check(is_equal_approx(mass.call("mass.cored"), 1.2) and not results.get("pocket#0", {}).get("knockdown_log", {}).has("mass"), "a modification's weight is the roll's mass; a standard ball reports none")
	var met := func(key: String) -> int: return int(results.get(key, {}).get("first_contact_tick", -1))
	_check(met.call("mass.slow") > met.call("mass.cored") and met.call("mass.cored") > 0, "a slower roll meets the pins later (tick %d against %d)" % [met.call("mass.slow"), met.call("mass.cored")])
	for key in ["mass.counter_wood", "mass.counter_two", "mass.counter_set", "mass.cored", "mass.slow"]:
		_check(Contracts.validate("knockdown_log", results.get(key, {}).get("knockdown_log", {})).is_empty(), key + ": its log passes the contract")

## Survivor racks persist as JSON (E10); a round trip must not change roll two.
func _second_roll_round_trip(tree: SceneTree, fixtures: Array) -> void:
	var first: Dictionary = results.get("head_on#0", {})
	if first.is_empty() or first.rack_after.standing.is_empty():
		_check(false, "head_on leaves survivors for a second roll")
		return
	var stored: Dictionary = JSON.parse_string(JSON.stringify(first.rack_after, "", true, true))
	var follow := launch_of({"start_x": 0.0, "angle_deg": 0.0, "power": 0.5}, "second")
	follow.roll_index = 2
	await _run_jobs(tree, [["second@memory", first.rack_after, follow, 0], ["second@json", stored, follow, 5]])
	for key in COMPARED:
		_check(results.get("second@memory", {}).get(key) == results.get("second@json", {}).get(key), "JSON rack round trip cannot change second roll " + key)
	var second: Dictionary = results.get("second@memory", {})
	if not second.is_empty():
		for position in second.roll_result.fallen_positions:
			_check(position in first.knockdown_log.standing, "second roll credits only survivors")

func _check_report(fixture: Dictionary, report: Dictionary) -> void:
	var id: String = fixture.id
	_check(Contracts.validate_result_for_launch(report.launch, report.roll_result).is_empty(), id + " result contract")
	_check(Contracts.validate_log_for_result(report.roll_result, report.knockdown_log).is_empty(), id + " knockdown log contract")
	var accounted: Array = report.roll_result.fallen_positions + report.knockdown_log.standing
	accounted.sort()
	var racked: Array = fixture.rack.map(func(p): return int(p))
	racked.sort()
	_check(accounted == racked, id + " every pin credited once or standing")
	var fallen: Array = report.roll_result.fallen_positions
	var expect: Dictionary = fixture.expect
	_check(fallen.size() >= int(expect.get("min_fallen", 0)), "%s at least %d down, got %s" % [id, int(expect.get("min_fallen", 0)), str(fallen)])
	_check(fallen.size() <= int(expect.get("max_fallen", 10)), "%s at most %d down, got %s" % [id, int(expect.get("max_fallen", 10)), str(fallen)])
	for position in expect.get("includes", []):
		_check(int(position) in fallen, "%s knocks pin %d, got %s" % [id, int(position), str(fallen)])
	for position in expect.get("excludes", []):
		_check(int(position) not in fallen, "%s leaves pin %d, got %s" % [id, int(position), str(fallen)])
	if expect.has("curve"):
		var hook := curve_of(report)
		_check(report.knockdown_log.target_crossed and hook >= float(expect.curve[0]) and hook <= float(expect.curve[1]), "%s hook %.3f m outside %s" % [id, hook, str(expect.curve)])
	if expect.has("gutter"):
		_check(report.knockdown_log.gutter == expect.gutter, "%s gutter=%s" % [id, str(expect.gutter)])
	for knockdown in report.knockdown_log.knockdowns:
		_check(knockdown.cause != "environment", "%s pin %d fell without a recorded cause" % [id, knockdown.position])

## W20-20: every puzzle's recorded solution, replayed through real worlds as the lab
## plays it (Assist controls, the puzzle's rack, survivors carried roll to roll):
## no pattern pin falls on the way and exactly the pattern stands at the end. Then
## its last throw nudged one Assist step each way: at least the recorded `held` of
## the ten still leave the pattern (W20-21's measure). These runs stay out of the digest.
## ASTRA-GUTTER: the gutter rule's whole-ball line, in real throws. Astra's reproduction
## (House Ball, straight, 70%): from -0.40 at -1 degree the ball rides the left lip and
## topples the 7 pin; from +0.40 at +1 degree, the 10 pin. The old centre rule voided both;
## now each counts. A ball that drops into the channel is still a gutter ball before the pit.
func _whole_ball(tree: SceneTree) -> void:
	var full := rack_of(range(1, 11))
	var seven := launch_of({"start_x": -0.40, "angle_deg": -1.0, "power": 0.7}, "lip_seven")
	var ten := launch_of({"start_x": 0.40, "angle_deg": 1.0, "power": 0.7}, "lip_ten")
	var gone := launch_of({"start_x": 0.40, "angle_deg": 2.0, "power": 0.7}, "into_channel")
	await _run_jobs(tree, [["whole.seven", full, seven, 0], ["whole.ten", full, ten, 0], ["whole.channel", full, gone, 0]])
	for job in [["whole.seven", 7], ["whole.ten", 10]]:
		var r: Dictionary = results.get(job[0], {})
		var log_: Dictionary = r.get("knockdown_log", {})
		print("PHYSICS %s fallen=%s gutter=%s voided=%s" % [job[0], r.get("roll_result", {}).get("fallen_positions"), log_.get("gutter"), log_.get("voided_positions", [])])
		_check(log_.get("gutter") == false and int(job[1]) in r.get("roll_result", {}).get("fallen_positions", []),
			"a ball on the lip that topples the %d pin keeps it (whole-ball gutter line)" % job[1])
	var channel: Dictionary = results.get("whole.channel", {})
	print("PHYSICS whole.channel fallen=%s gutter=%s" % [channel.get("roll_result", {}).get("fallen_positions"), channel.get("knockdown_log", {}).get("gutter")])
	_check(channel.get("knockdown_log", {}).get("gutter") == true and channel.get("roll_result", {}).get("fallen_positions", [1]).is_empty(),
		"a ball that drops into the channel is still a gutter ball")

func _puzzles(tree: SceneTree) -> void:
	var catalogue: Dictionary = load("res://src/rules/content_set.gd").load_set("practice").catalogue
	var all: Array = Puzzles.load_all()
	var racks := {}
	var profiles := {}
	var broken := {}
	var deepest := 0
	for puzzle in all:
		racks[puzzle.id] = Lane.fresh_rack()
		var pins := {}
		var listed: Array = Puzzles.pins(puzzle)
		for spot in range(1, 11): pins[spot] = listed[spot - 1]
		profiles[puzzle.id] = ItemPhysics.profiles(catalogue, pins)
		deepest = maxi(deepest, puzzle.solution.size())
	for depth in deepest:
		var jobs: Array = []
		for puzzle in all:
			if depth < puzzle.solution.size() and not broken.has(puzzle.id):
				if depth == puzzle.solution.size() - 1:
					_nudges(jobs, puzzle, racks[puzzle.id], profiles[puzzle.id], depth + 1)
				jobs.append(["puzzle.%s#%d" % [puzzle.id, depth + 1], racks[puzzle.id], Mapper.from_controls(puzzle.solution[depth], puzzle.id, depth + 1), 0, {}, "lane.house", profiles[puzzle.id]])
		await _run_jobs(tree, jobs)
		for puzzle in all:
			var key := "puzzle.%s#%d" % [puzzle.id, depth + 1]
			if not results.has(key): continue
			var standing: Array = results[key].knockdown_log.standing.duplicate()
			if puzzle.pattern.any(func(spot): return int(spot) not in standing):
				broken[puzzle.id] = true
				_check(false, "W20-20: %s's roll %d keeps its pattern standing (%s)" % [puzzle.id, depth + 1, str(standing)])
			racks[puzzle.id] = results[key].rack_after
			if depth == puzzle.solution.size() - 1:
				standing.sort()
				_check(standing == puzzle.pattern.map(func(s): return int(s)), "W20-20: %s's solution leaves exactly %s (%s)" % [puzzle.id, str(puzzle.pattern), str(standing)])
				var held := 0
				for n in 10:
					var left: Array = results.get("puzzle.%s~%d" % [puzzle.id, n], {}).get("knockdown_log", {}).get("standing", []).duplicate()
					left.sort()
					if left == standing: held += 1
				_check(held >= int(puzzle.get("held", 0)), "W20-20: %s's line holds %d of 10 nudges (recorded %d)" % [puzzle.id, held, int(puzzle.get("held", 0))])
				print("PHYSICS puzzle %s leaves %s; holds %d of 10 nudges" % [puzzle.id, str(standing), held])

## Ten nudges of a throw (W20-21's tolerance): position 0.01 and 0.05, aim 0.25°,
## power 0.05, spin 0.25, each way.
func _nudges(jobs: Array, puzzle: Dictionary, rack: Dictionary, profile: Dictionary, roll: int) -> void:
	var n := 0
	for step in [["start_x", 0.01], ["start_x", 0.05], ["angle_deg", 0.25], ["power", 0.05], ["spin", 0.25]]:
		for sign in [-1.0, 1.0]:
			var controls: Dictionary = puzzle.solution[roll - 1].duplicate()
			controls[step[0]] = float(controls[step[0]]) + sign * float(step[1])
			jobs.append(["puzzle.%s~%d" % [puzzle.id, n], rack, Mapper.from_controls(controls, puzzle.id + "~", roll), 0, {}, "lane.house", profile])
			n += 1
