extends "res://tests/spectral_c34_journey.gd"
## J03C36 (E18-C36, DC-SP1): Spectral's unlock spine in the real game, on the C34
## fixture League (--content=spectral_c34, whose catalogue keeps Spectral's pending
## items). The six are offered only from E22-L05 (shop weight 0 before it), so one logged
## fixture step puts them in the run, as if bought: a Bell Pin at 2, a Frost Pin at 6
## and a Phantom Pin at 10; a Flat Bonus and Requiem in the Charm row; a deck of
## one Revenant Ball and one Spectre Ball. Then real input, Division 1:
##   opener (House Oil): a House Ball leave of 1, 3 and 6, then the Revenant Ball,
##            armed by a tap, picks the spare up with a curve: roll 1's first three
##            pins down score again, the Frost Pin pays its +30 for falling to roll 2,
##            the Bell Pin rings for the pin after it, Requiem repeats the frame's
##            first and last pins down, each line naming its item;
##   feature (House Oil): the Spectre Ball, armed, strikes: the first three pins it
##            knocked down itself score again; the rolling ball passes through the
##            Phantom Pin (a collision exception on the real lane), so only pins fell
##            it, and it pays +50 when it falls;
##   the Hush (Silence, the Mirror Line): the Spectre Ball's strike repeats nothing,
##            and the log counts every retrigger Silence stopped.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const SPINE := ["ball.revenant", "pin.frost", "pin.phantom", "charm.requiem", "ball.spectre", "pin.bell"]
const LEAVE_136 := [-0.4, 0.0, 0.6] # J03's spare: leaves 1, 3 and 6
const CURVED_CLEANUP := [-0.2, 0.0, 0.6] # with a quarter charge it takes all three
var phantom_seen := false # the rolling ball was not solid to the Phantom Pin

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
	_check(lab.content.id == "spectral_c34", "the C34 fixture League is loaded")
	var items: Array = lab.content.catalogue.items.filter(func(i): return i.id in SPINE)
	_check(items.size() == SPINE.size() and items.all(func(i): return float(i.pool_weight) == 1.0), "the fixture's catalogue has Spectral's six spine items, offered since E22-L05")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_fixture()
	await _opener()
	await _feature()
	await _hushed()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	await _wait_for(func(): return lab.state in ["aim", "intro"], "Division 2 under way", ROLL_FRAMES)
	for i in 60: await process_frame # the next match's hand deals in before the game closes
	if failures.is_empty(): print("ROGUEWOOD_J03C36_OK")
	quit(0 if failures.is_empty() else 1)

func _fixture() -> void:
	var run = lab.run
	run.rack[2] = {"item_id": "pin.bell", "paid": 8, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[6] = {"item_id": "pin.frost", "paid": 8, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[10] = {"item_id": "pin.phantom", "paid": 8, "mod": "", "mod_paid": 0, "growth": 0}
	run.charms = [Inventory._entry("charm.flat_bonus", 0), Inventory._entry("charm.requiem", 10)]
	for key in run.cards.keys(): run.cards.erase(key)
	for id in ["ball.revenant", "ball.spectre"]:
		_check(run.place(id, 0, "card:new").is_empty(), "a %s card joins the deck" % id)
	lab.equipment.sync(run.deck_cards())
	for uid in run.cards: # dealt into this frame's hand, as the next frame would
		if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)
	lab._refresh_hand()
	print("J03C36 fixture: Bell Pin at 2, Frost Pin at 6, Phantom Pin at 10; a Flat Bonus and Requiem; a deck of one Revenant and one Spectre Ball")

func _opener() -> void:
	await _wait_for(func(): return lab.state == "aim", "the opener ready")
	var frame := await _spine_frame([["", LEAVE_136, 0.0], ["ball.revenant", CURVED_CLEANUP, 0.25]], "opener, the Revenant spare")
	var lines: Array = frame.lines
	var first: Dictionary = frame.reports[0]
	_check(frame.result.category == "spare" and frame.reports.size() == 2 and frame.reports[1].roll_result.ball_id == "ball.revenant",
		"a House Ball leave and a Revenant Ball pickup make a spare (%s)" % frame.result.category)
	var revenant: Array = frame.result.events.filter(func(e): return int(e.get("repeat", 0)) > 0 and e.get("cause", "") == "roll:2")
	var expected_back: int = mini(3, first.roll_result.fallen_positions.size()) if frame.result.category == "spare" else 0
	_check(revenant.size() == expected_back and lines.filter(func(l): return l.contains("· Roll 2 Revenant Ball)")).size() == expected_back,
		"the Revenant Ball brings back roll 1's first %d pins down, each line naming it" % expected_back)
	var order := Builder.knockdown_order(first.knockdown_log, first.roll_result.fallen_positions)
	_check(_sorted(revenant) == _sorted_ids(order.slice(0, expected_back)), "they are the first in roll 1's knockdown order %s: %s" % [str(order), str(_sorted(revenant))])
	var frost_late: bool = 6 in frame.reports[1].roll_result.fallen_positions
	_check(frost_late == lines.any(func(l): return l.contains("Frost Pin +30 Value (knocked down by roll 2)")), "the Frost Pin pays +30 exactly when roll 2 takes it (roll 2: %s)" % str(frost_late))
	_check(frost_late, "the curve takes the Frost Pin on roll 2")
	_bell(frame)
	_check(lines.filter(func(l): return l.contains("· Charm 2 Requiem)")).size() == 2, "Requiem repeats the frame's first and last pins down")
	await _capture("c36_revenant")
	await _finish_match("the opener", frame)

func _feature() -> void:
	await _wait_for(func(): return lab.state == "aim", "the feature ready")
	var frame := await _spine_frame([["ball.spectre", STRIKE, 0.0]], "feature, a Spectre strike")
	var first: Dictionary = frame.reports[0]
	var direct := Builder.knockdown_order(first.knockdown_log, first.roll_result.fallen_positions, true)
	var spectre: Array = frame.result.events.filter(func(e): return int(e.get("repeat", 0)) > 0 and e.get("cause", "") == "roll:1")
	_check(first.roll_result.ball_id == "ball.spectre" and spectre.size() == mini(3, direct.size()) and _sorted(spectre) == _sorted_ids(direct.slice(0, 3)),
		"the Spectre Ball brings back the first three pins it hit itself (%s of %s)" % [str(_sorted(spectre)), str(direct)])
	_check(frame.lines.filter(func(l): return l.contains("· Roll 1 Spectre Ball)")).size() == spectre.size() and spectre.size() > 0, "each line names the Spectre Ball")
	_check(phantom_seen, "the rolling ball is not solid to the Phantom Pin at 10")
	var by_ball: bool = first.knockdown_log.knockdowns.any(func(k): return int(k.position) == 10 and k.cause == "ball")
	var down: bool = 10 in first.roll_result.fallen_positions
	_check(not by_ball, "the ball never knocked the Phantom Pin down itself")
	_check(down == frame.lines.any(func(l): return l.contains("Phantom Pin +50 Value")), "it pays +50 exactly when the pins fell it (down: %s)" % str(down))
	_bell(frame)
	await _capture("c36_spectre")
	await _finish_match("the feature", frame)

func _hushed() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "the Hush's introduction")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Hush's match ready")
	_check(lab.division.rules() == ["boss_rule.silence"], "the Hush plays Silence")
	var frame := await _spine_frame([["ball.spectre", STRIKE, 0.0]], "the Hush, a Spectre strike")
	var loud: Dictionary = _unruled(frame.reports)
	var stopped: int = loud.get("events", []).filter(func(e): return int(e.get("repeat", 0)) > 0).size()
	_check(not frame.result.events.any(func(e): return int(e.get("repeat", 0)) > 0) and stopped > 0
		and frame.lines.has("Silence: %d retrigger%s did nothing" % [stopped, "" if stopped == 1 else "s"]),
		"under Silence nothing repeats, and the log counts the %d stopped (the Spectre Ball's, the Bell Pin's and Requiem's)" % stopped)
	await _capture("c36_hush")
	await _spectral_win("the Hush", {"match_over": frame.match_over})

## The Bell Pin at 2 rings exactly when it fell and was not the frame's last pin down.
func _bell(frame: Dictionary) -> void:
	var order: Array = []
	for report in frame.reports:
		order.append_array(Builder.knockdown_order(report.knockdown_log, report.roll_result.fallen_positions))
	var at := order.find(2)
	var rings: bool = at >= 0 and at + 1 < order.size()
	var line := "· Pin 2 Bell Pin)"
	_check(rings == frame.lines.any(func(l): return l.contains(line)) and (not rings or frame.lines.any(func(l): return l.begins_with("Pin %d " % int(order[at + 1])) and l.contains(line))),
		"the Bell Pin rings for the pin down after it exactly when one fell after it (order %s)" % str(order))

## One frame of real throws: per roll [item to arm ("" for none), shot, spin]. Arms by a
## tap, watches the rolling lane for the Phantom Pin, then checks the bank against an
## independent resolution with the rules' loadout and context.
func _spine_frame(rolls: Array, label: String) -> Dictionary:
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var before: int = lab.history.size()
	for i in rolls.size():
		if i > 0:
			await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
			if lab.state == "scoring":
				break
		await _aim()
		if not String(rolls[i][0]).is_empty():
			_check(await _arm(rolls[i][0]), "%s: a %s card arms from the hand" % [label, rolls[i][0]])
		else:
			_check(lab.armed_ball.is_empty(), "%s: nothing armed, a House Ball throw" % label)
		_watch_phantom(lab.lane)
		await _throw(rolls[i][1], rolls[i][2])
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		await _throw(CLEANUP)
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var built := Builder.build(loadout, lab.content.catalogue, reports, {}, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(s): return String(s.text))
	print("J03C36 %s: category=%s banked=%d expected=%d value=%s mult=%s balls=%s fallen=%s" % [label, scored.result.category, scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), str(reports.map(func(r): return r.roll_result.ball_id)), str(reports.map(func(r): return r.roll_result.fallen_positions))])
	for l in lines: print("J03C36   " + l)
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines}

## While the roll is on the lane, the ball must not be solid to the Phantom Pin.
func _watch_phantom(world: Node) -> void:
	while is_instance_valid(world) and world.get("state") not in ["rolling", "finished"]:
		await physics_frame
	if is_instance_valid(world) and world.get("state") == "rolling" and world.pins.has(10):
		phantom_seen = world.ball.get_collision_exceptions().has(world.pins[10])

## Plays a won-or-not match out with strikes (nothing armed), then leaves the shop.
func _finish_match(label: String, last: Dictionary) -> void:
	while not bool(last.get("match_over", false)):
		await _focus_accept(lab.next_rack)
		last = await _spine_frame([["", STRIKE, 0.0]], label + " frame")
	_check(lab.division.outcome != "lost", "%s is won" % label)
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.state in ["shop", "intro", "aim"], label + " shop", ROLL_FRAMES)
	if lab.state == "shop":
		await _leave_shop()

static func _sorted(events: Array) -> Array:
	var out: Array = events.map(func(e): return int(String(e.source).trim_prefix("pin:")))
	out.sort()
	return out

static func _sorted_ids(positions: Array) -> Array:
	var out: Array = positions.map(func(p): return int(p))
	out.sort()
	return out

func _capture(label: String) -> void:
	print("J03C36 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
