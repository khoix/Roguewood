extends "res://tests/neon_c13_journey.gd"
## J03C29 (E18-C29, the rules and lanes of E17-L04): the Royal League's three boss
## rules and two lanes in the real game, on the C29 fixture League
## (--content=royal_c29: the production catalogue, ten Wood pins, three Divisions with
## low targets). Real input throughout, apart from one logged fixture step that seats
## two Pin Counters before Lord Tally.
##   Division 1, Lord Tally (Mult Cap) on Brass Inlay: the introduction and status
##            name the rule and the lane, which wears its code-drawn brass strip;
##            with two Pin Counters a strike's Mult of 24
##            or more is held at 30 (20 before E22-L04), and the log says so.
##   Division 2, the Herald (Court Order) on the Crowned Lane: a strike where pin 2
##            falls first banks with its Value halved, the log naming the pin; a strike
##            led by the head pin is not halved.
##   Division 3, the Royal champion (One and Done plus Court Order) on the Crowned
##            Lane: both rules in the introduction, badge and status; a roll that
##            leaves pins ends the frame (one report, open, no second roll), and the
##            log says so; a strike through the pocket wins.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const Inventory = preload("res://src/rules/run_inventory.gd")
## The Crowned Lane pushes an off-centre ball outward, so its lines aim back in
## (measured on the lane with the House Ball: the first strikes, leading with the
## head pin; the second meets pin 2 first and leaves two). Play note (owner,
## 2026-12-09): the first pin down is the first struck, so a straight shot that meets
## the head pin first (the old off-head line, [0.05, 0.0, 0.7]) leads with it.
const CROWN_STRIKE := [0.1, -0.25, 0.7]
const CROWN_OFF_HEAD := [-0.1, -0.25, 0.7]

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
	_check(lab.content.id == "royal_c29", "the C29 fixture League is loaded")
	_check(lab.lane.lane_condition in ["lane.house", "lane_condition.house_oil"] and lab.lane.rules.is_empty(), "an opener plays House Oil")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _tally()
	await _herald()
	await _duchess()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C29_OK")
	quit(0 if failures.is_empty() else 1)

func _tally() -> void:
	await _to_boss("Division 1")
	_check(lab.hud.intro_body.text.contains("Mult Cap"), "Lord Tally's introduction names Mult Cap")
	# Fixture (logged): three Pin Counters, as if bought, so a strike's Mult passes the cap (25).
	for i in 3:
		lab.run.charms.append(Inventory._entry("charm.pin_counter", 0))
	print("J03C29 fixture: three Pin Counters seated before Lord Tally")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Lord Tally's match ready")
	await _wait_for(func(): return lab.status.text.contains("\nLane: "), "Lord Tally's status")
	_check(lab.division.rules() == ["boss_rule.mult_cap"] and lab.lane.lane_condition == Lane.INLAY, "Lord Tally: Mult Cap on Brass Inlay")
	_check(_lane_visual() == "lane_visual.lane_condition.inlay", "the lane wears Brass Inlay's code-drawn finish (%s)" % _lane_visual())
	_check(lab.status.text.contains("Mult Cap") and lab.status.text.contains("Lane: Brass Inlay"), "the status names the rule and the lane: %s" % lab.status.text)
	await _capture("c29_mult_cap")
	var frame := await _royal_frame([STRIKE], "Lord Tally strike")
	var scored: Dictionary = lab.scored_frames[-1]
	_check(frame.result.category == "strike" and float(frame.result.mult) == 25.0 and scored.steps.any(func(s): return String(s.text).begins_with("Mult Cap: Mult is held at 25 (was ")),
		"a strike with three Pin Counters is held at Mult 25, and the log says so (Mult %s)" % str(frame.result.mult))
	await _royal_win("Lord Tally", STRIKE, frame)

func _herald() -> void:
	await _to_boss("Division 2")
	_check(lab.hud.intro_body.text.contains("Court Order"), "the Herald's introduction names Court Order")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Herald's match ready")
	await _wait_for(func(): return lab.status.text.contains("\nLane: "), "the Herald's status")
	_check(lab.division.rules() == ["boss_rule.court_order"] and lab.lane.lane_condition == Lane.CROWNED, "the Herald: Court Order on the Crowned Lane")
	_check(_lane_visual() == "lane_visual.lane_condition.crowned", "the lane wears the Crowned Lane's code-drawn finish (%s)" % _lane_visual())
	_check(lab.status.text.contains("Court Order") and lab.status.text.contains("Lane: Crowned Lane"), "the status names the rule and the lane: %s" % lab.status.text)
	await _capture("c29_court_order")
	var crooked := await _royal_frame([CROWN_OFF_HEAD], "the Herald, pin 2 first")
	var first: int = Builder.first_fallen(crooked.reports[0].knockdown_log)
	var steps: Array = lab.scored_frames[-1].steps
	_check(first != 1 and steps.any(func(s): return String(s.text).begins_with("Court Order: pin %d fell first, not the head pin, so the Value is halved" % first)),
		"a frame led by pin %d is halved, and the log names the pin" % first)
	await _focus_accept(lab.next_rack)
	var proper := await _royal_frame([CROWN_STRIKE], "the Herald, head pin first")
	_check(Builder.first_fallen(proper.reports[0].knockdown_log) == 1 and proper.result.category == "strike" and not lab.scored_frames[-1].steps.any(func(s): return String(s.text).begins_with("Court Order")),
		"a strike led by the head pin is not halved")
	await _royal_win("the Herald", CROWN_STRIKE, proper)

func _duchess() -> void:
	await _to_boss("Division 3")
	_check(lab.hud.intro_body.text.contains("One and Done") and lab.hud.intro_body.text.contains("Court Order"), "the champion's introduction names both rules")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	await _wait_for(func(): return lab.status.text.contains("\nLane: "), "the champion's status")
	var rules: Array = lab.division.rules()
	_check(rules == ["boss_rule.one_and_done", "boss_rule.court_order"] and lab.hud.badge.text.contains("One and Done") and lab.hud.badge.text.contains("Court Order") and lab.lane.lane_condition == Lane.CROWNED,
		"the champion carries One and Done and Court Order on the Crowned Lane, and the badge shows both: %s" % lab.hud.badge.text)
	_check(lab.status.text.contains("One and Done") and lab.status.text.contains("Court Order"), "the status names both rules")
	await _capture("c29_champion")
	var open := await _royal_frame([LEAVE], "the champion, a roll that leaves pins")
	_check(open.reports.size() == 1 and not open.reports[0].knockdown_log.standing.is_empty() and open.result.category == "open",
		"One and Done: the roll left %d pins and the frame ended with it (%d roll)" % [open.reports[0].knockdown_log.standing.size(), open.reports.size()])
	_check(lab.scored_frames[-1].steps.any(func(s): return String(s.text) == "One and Done: The frame ended after its first roll"), "the log says the frame ended after its first roll")
	await _focus_accept(lab.next_rack)
	var strike := await _royal_frame([CROWN_STRIKE], "the champion strike")
	await _royal_win("the champion", CROWN_STRIKE, strike)

## Throws the given line until the match is over (starting from a frame already
## played), then leaves the match.
func _royal_win(label: String, shot: Array, last: Dictionary) -> void:
	while not bool(last.get("match_over", false)):
		await _focus_accept(lab.next_rack)
		last = await _royal_frame([shot], label + " frame")
	_check(lab.division.outcome != "lost", "%s is beaten" % label)
	await _focus_accept(lab.next_rack)
	if lab.state == "shop":
		await _leave_shop()

## Throws (a second roll only when the frame asks for one), then checks the bank
## against an independent resolution with the rules' loadout and context.
func _royal_frame(shots: Array, label: String) -> Dictionary:
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var before: int = lab.history.size()
	await _throw(shots[0])
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		_check(not RivalRules.single_roll(rules), "%s: a second roll only without One and Done" % label)
		await _aim()
		await _throw(CLEANUP)
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var built := Builder.build(loadout, lab.content.catalogue, reports, {}, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	print("J03C29 %s: category=%s banked=%d expected=%d value=%s mult=%s first=%d rolls=%d rules=%s lane=%s fallen=%s" % [label, scored.result.category, scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), Builder.first_fallen(reports[0].knockdown_log) if not reports.is_empty() else -1, reports.size(), str(rules),
		lab.lane.lane_condition, str(reports.map(func(r): return r.roll_result.fallen_positions.size()))])
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over)}

## The finish on the lane's surface mesh ("" for the plain lane).
func _lane_visual() -> String:
	for child in lab.lane.get_node("Lane").get_children():
		if child is MeshInstance3D and child.has_meta("lane_visual"):
			return String(child.get_meta("lane_visual"))
	return ""

func _capture(label: String) -> void:
	print("J03C29 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
