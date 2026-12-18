extends "res://tests/royal_c29_journey.gd"
## J03C41 (E18-C41, W20-3, the rules and lanes of E17-L06): the Foundry League's four
## boss rules and two lanes in the real game, on the C41 fixture League
## (--content=foundry_c41: the production catalogue, five Ruby and five Prism pins, so
## none is Wood, three Divisions with low targets). Real input throughout.
##   Division 1, Foreman Kole (Blast Doors) on the Slag Heap: the introduction and
##            status name the rule and the lane, which wears its code-drawn finish with
##            this match's three lumps (from the attempt's seed and the match); a hook
##            strike's pins that other pins toppled add no Value (their Mult still
##            counts), and the log says so, pin by pin and in all.
##   Division 2, Glassjaw (Brittle Rack) on the Rolling Mill: the lane wears its steel
##            and grooves; a hook hops the grooves; after each frame banks, every fallen
##            pin that is not Wood draws once on the effects stream (checked against an
##            independent draw) and a cracked pin is Wood from then on, its line in the
##            log.
##   Division 3, Iron Mae, the Foundry champion (Heavy Set plus Pressure Gauge) on the
##            Slag Heap: both rules in the introduction and status, the needle with its
##            number; every pin on the lane weighs two and a half times as much; a small
##            frame under the needle banks 0 and the log says so; big frames clear it
##            and win.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const HOOK := [0.6, 0.0, 0.5] # thrown with HOOK_SPIN: measured, it strikes on House Oil and hops the grooves
const HOOK_SPIN := -0.5
const RIGHT_EDGE := [0.75, 0.0, 0.6] # straight down the right edge: two or three pins, away from every lump

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _action("ui_accept")
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	_check(lab.content.id == "foundry_c41", "the C41 fixture League is loaded")
	_check(lab.lane.lane_condition in ["lane.house", "lane_condition.house_oil"] and lab.lane.rules.is_empty() and lab.lane.slag.is_empty(), "an opener plays House Oil")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _kole()
	await _glassjaw()
	await _iron_mae()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C41_OK")
	quit(0 if failures.is_empty() else 1)

## The boss's match is ready, its status written.
func _begin(label: String) -> void:
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", label + "'s match ready")
	await _wait_for(func(): return lab.status.text.contains("\nLane: "), label + "'s status")

func _kole() -> void:
	await _to_boss("Division 1")
	_check(lab.hud.intro_body.text.contains("Blast Doors"), "Foreman Kole's introduction names Blast Doors")
	await _begin("Foreman Kole")
	_check(lab.division.rules() == ["boss_rule.blast_doors"] and lab.lane.lane_condition == Lane.SLAG_HEAP, "Foreman Kole: Blast Doors on the Slag Heap")
	var lumps: Array = Lane.slag_lumps(hash([lab.equipment_seed, String(lab.division.current().id)]))
	_check(lab.lane.slag == lumps and lumps.size() == Lane.SLAG_COUNT, "the lane lays this match's three lumps, from the attempt's seed and the match: %s" % str(lab.lane.slag))
	_check(_lane_visual() == "lane_visual.lane_condition.slag_heap" and _slag_count() == Lane.SLAG_COUNT, "the lane wears the Slag Heap's code-drawn finish with its lumps (%s, %d)" % [_lane_visual(), _slag_count()])
	_check(lab.status.text.contains("Blast Doors") and lab.status.text.contains("Lane: Slag Heap"), "the status names the rule and the lane: %s" % lab.status.text)
	await _capture("c41_blast_doors")
	var frame := await _foundry_frame([HOOK], [HOOK_SPIN], "Foreman Kole, a hook")
	var report: Dictionary = frame.reports[0]
	var direct: Array = Builder.knockdown_order(report.knockdown_log, report.roll_result.fallen_positions, true)
	var toppled: Array = report.roll_result.fallen_positions.filter(func(p): return int(p) not in direct)
	var steps: Array = lab.scored_frames[-1].steps
	var open: Dictionary = _unruled(frame.reports)
	var lost := 0.0
	for p in toppled:
		lost += 10.0 if lab.run.rack[int(p)].item_id == "pin.ruby" else 25.0
	_check(report.has("slag_hits"), "the Slag Heap's report lists the lumps the roll crossed (%s)" % str(report.get("slag_hits")))
	_check(not toppled.is_empty() and float(open.get("pin_value", 0)) - float(frame.result.pin_value) == lost and float(open.get("mult", 0)) == float(frame.result.mult),
		"the %d pins other pins toppled add no Value (%s, %s without the rule) and their Mult still counts" % [toppled.size(), str(frame.result.pin_value), str(open.get("pin_value"))])
	_check(steps.any(func(s): return String(s.text) == "Blast Doors: %d pin%s toppled by another pin added no Value" % [toppled.size(), "" if toppled.size() == 1 else "s"])
		and steps.filter(func(s): return String(s.text).contains("(Blast Doors: ") and String(s.text).ends_with(" blocked, another pin toppled it)")).size() == toppled.size(),
		"the log says what Blast Doors blocked, pin by pin and in all")
	await _foundry_win("Foreman Kole", frame)

func _glassjaw() -> void:
	await _to_boss("Division 2")
	_check(lab.hud.intro_body.text.contains("Brittle Rack"), "Glassjaw's introduction names Brittle Rack")
	await _begin("Glassjaw")
	_check(lab.division.rules() == ["boss_rule.brittle_rack"] and lab.lane.lane_condition == Lane.ROLLING_MILL, "Glassjaw: Brittle Rack on the Rolling Mill")
	_check(_lane_visual() == "lane_visual.lane_condition.rolling_mill" and lab.lane.slag.is_empty(), "the lane wears the Rolling Mill's code-drawn steel (%s)" % _lane_visual())
	_check(lab.status.text.contains("Brittle Rack") and lab.status.text.contains("Lane: Rolling Mill"), "the status names the rule and the lane: %s" % lab.status.text)
	await _capture("c41_brittle_rack")
	var cracked: Array = []
	var last := {}
	while true:
		var rack: Dictionary = lab.run.rack.duplicate(true)
		var drawn := Inventory.create(lab.content.catalogue, ["pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"], [], 0)
		drawn.effects_state = lab.run.effects_state
		last = await _foundry_frame([HOOK], [HOOK_SPIN], "Glassjaw frame")
		_check(not bool(lab.lane.get("_rides")), "the hook hops the grooves")
		var down := {}
		for r in last.reports:
			for p in r.roll_result.fallen_positions: down[int(p)] = true
		var expected: Array = []
		var spots: Array = down.keys()
		spots.sort()
		for p in spots:
			if rack[p].item_id != "pin.wood" and drawn._draw_effect(100) < RivalRules.CRACK_CHANCE:
				expected.append(p)
		var now: Array = lab.run.transformed.map(func(t): return int(t.position))
		_check(now == expected and lab.run.effects_state == drawn.effects_state,
			"each fallen pin that is not Wood draws once, in rack order: cracks %s, independently %s" % [str(now), str(expected)])
		var steps: Array = lab.scored_frames[-1].steps
		for change in lab.run.transformed:
			var line := "Brittle Rack: %s at %d cracked: Now a Wood Pin." % [lab._names.get(change.from, change.from), int(change.position)]
			var logged: bool = steps.any(func(s): return int(s.get("pin", 0)) == int(change.position) and bool(s.get("cracked", false)) and String(s.text) == line)
			_check(lab.run.rack[int(change.position)].item_id == "pin.wood" and change.rule == "boss_rule.brittle_rack" and logged,
				"the %s at %d cracked into Wood, and the log says so" % [change.from, int(change.position)])
		cracked.append_array(now)
		if bool(last.match_over):
			break
		await _focus_accept(lab.next_rack)
	_check(not cracked.is_empty(), "Brittle Rack cracked pins over the match: %s" % str(cracked))
	print("J03C41 Glassjaw cracked %s" % str(cracked))
	_check(lab.division.outcome != "lost", "Glassjaw is beaten")
	await _focus_accept(lab.next_rack)
	if lab.state == "shop":
		await _leave_shop()

func _iron_mae() -> void:
	await _to_boss("Division 3")
	_check(lab.hud.intro_body.text.contains("Heavy Set") and lab.hud.intro_body.text.contains("Pressure Gauge"), "the champion's introduction names both rules")
	await _begin("Iron Mae")
	var target: int = lab.division.target()
	var needle := RivalRules.needle(lab.division.rules(), target)
	_check(lab.division.rules() == ["boss_rule.heavy_set", "boss_rule.pressure_gauge"] and lab.lane.lane_condition == Lane.SLAG_HEAP, "Iron Mae, champion: Heavy Set plus Pressure Gauge on the Slag Heap")
	_check(is_equal_approx(float(lab.lane.rules.get("pin_mass_scale", 0.0)), 2.5) and lab.lane.pins.values().all(func(p): return is_equal_approx(p.mass, Lane.PIN_MASS * 2.5)),
		"every pin on the lane weighs two and a half times as much")
	_check(lab.status.text.contains("Heavy Set") and lab.status.text.contains("Pressure Gauge: A frame under %d banks 0 (a fifth of %d)." % [needle, target]) and lab.status.text.contains("Lane: Slag Heap"),
		"the status names both rules, the needle and the lane: %s" % lab.status.text)
	await _capture("c41_champion")
	var small := await _foundry_frame([RIGHT_EDGE, GUTTER], [0.0, 0.0], "Iron Mae, a small frame")
	var steps: Array = lab.scored_frames[-1].steps
	_check(int(small.result.score) > 0 and int(small.result.score) < needle and small.banked == 0 and lab.division.match_score == 0
		and steps.any(func(s): return String(s.text) == "Pressure Gauge: %d is under the needle at %d, a fifth of %d (%d → 0)" % [int(small.result.score), needle, target, int(small.result.score)])
		and steps.any(func(s): return String(s.text).begins_with("Heavy Set: ")),
		"a frame of %d, under the needle at %d, banks 0, and the log says so" % [int(small.result.score), needle])
	await _focus_accept(lab.next_rack)
	var big := await _foundry_frame([HOOK], [HOOK_SPIN], "Iron Mae, a hook")
	_check(int(big.banked) >= needle and lab.scored_frames[-1].steps.any(func(s): return String(s.text) == "Pressure Gauge: %d cleared the needle at %d" % [int(big.result.score), needle]),
		"a big frame (%d) clears the needle and banks in full" % int(big.result.score))
	await _foundry_win("Iron Mae", big)

## The Slag Heap finish's drawn lump count on the lane (0 when none).
func _slag_count() -> int:
	for child in lab.lane.get_node("Lane").get_children():
		if child is MeshInstance3D and child.material_override is ShaderMaterial and String(child.get_meta("lane_visual", "")) == "lane_visual.lane_condition.slag_heap":
			var v = child.material_override.get_shader_parameter("slag_count")
			return int(v) if v != null else 0
	return 0

## The same rolls resolved without the rival's rules (what the rule took away).
func _unruled(reports: Array) -> Dictionary:
	var built := Builder.build(lab.run.loadout(), lab.content.catalogue, reports, {}, lab.frame_context())
	return Rules.resolve(built.frame) if built.ok else {}

## One frame: the given throws in order (CLEANUP for a second roll none is given for),
## then the bank checked against an independent resolution with the rules' loadout and
## context, taken before the frame (Brittle Rack changes the rack after it banks).
func _foundry_frame(shots: Array, spins: Array, label: String) -> Dictionary:
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var before: int = lab.history.size()
	await _throw(shots[0], spins[0])
	_check(lab.lane.rules == RivalRules.lane_rules(rules), "%s: the roll's lane carries the rules in force" % label)
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		await _throw(shots[1] if shots.size() > 1 else CLEANUP, spins[1] if spins.size() > 1 else 0.0)
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var built := Builder.build(loadout, lab.content.catalogue, reports, {}, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	print("J03C41 %s: category=%s score=%d banked=%d expected=%d value=%s mult=%s rules=%s lane=%s fallen=%s slag=%s" % [label, scored.result.category, int(scored.result.score), scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), str(rules), lab.lane.lane_condition,
		str(reports.map(func(r): return r.roll_result.fallen_positions.size())), str(reports.map(func(r): return r.get("slag_hits", []))) ])
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over)}

## Hooks until the match is over (starting from a frame already played), then leaves.
func _foundry_win(label: String, last: Dictionary) -> void:
	while not bool(last.get("match_over", false)):
		await _focus_accept(lab.next_rack)
		last = await _foundry_frame([HOOK], [HOOK_SPIN], label + " frame")
	_check(lab.division.outcome != "lost", "%s is beaten" % label)
	await _focus_accept(lab.next_rack)
	if lab.state == "shop":
		await _leave_shop()

func _capture(label: String) -> void:
	print("J03C41 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
