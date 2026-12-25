extends "res://tests/nature_c48_journey.gd"
## J03C49 (E18-C49, W21-8, the rules and lanes of E17-L07): the Nature League's four boss
## rules and three lanes in the real game, on the C49 fixture League (--content=nature_c49:
## the production catalogue, three Ruby, three Prism and four Wood pins, three short
## Divisions). Real input throughout, apart from one logged fixture step that seats two
## Charms before the champion.
##   Division 1's feature on the Thorns: the lane wears its code-drawn finish with this
##            match's clumps (from the attempt's seed and the match); a straight ball is
##            caught in them, and a hook strikes past them.
##   Wren (Migration) on the Wind: the weathervane shows, left of the lane, a wind that
##            keeps changing until the throw and then holds; the straight ball rolls in
##            that wind, and the saved roll comes back in the same one; a hook feels none.
##            After each frame every pin stands one spot along, the Pins view shows the
##            next frame's rack, and after the match every pin is home again.
##   Queenie (Honeytrap) on the Moss: every pin the first roll leaves is sticky and pays
##            nothing for it; each roll leaves a strip, and a repeated line runs on moss;
##            the moss comes back from the save and is gone by the next match.
##   Briar, the Nature champion (Overgrowth plus Hibernation) on the Moss: one fallen pin
##            grows back before the second roll, as an independent draw says; the Charm
##            worth the most in frame 1 sleeps until the match ends, saved with it.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const NatureLane = preload("res://src/presentation/nature_lane.gd")
const STRAIGHT := [0.1, 0.0, 0.7]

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
	_check(lab.content.id == "nature_c49", "the C49 fixture League is loaded")
	_check(lab.lane.thorns.is_empty() and lab.lane.moss.is_empty() and lab.wind_now() == 0.0 and not lab.weathervane.visible, "an opener on House Oil has no thorns, moss or wind")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _hooked_match("Division 1's opener")
	await _thorns()
	await _wren()
	await _hooked_match("Division 2's opener")
	await _hooked_match("Division 2's feature, on the Wind")
	await _queenie()
	await _hooked_match("Division 3's opener")
	_check(lab.moss.is_empty() and lab.lane.moss.is_empty(), "the moss is gone with its match")
	await _hooked_match("Division 3's feature")
	await _briar()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C49_OK")
	quit(0 if failures.is_empty() else 1)

## A match won with hooks, and its shop.
func _hooked_match(label: String) -> void:
	await _aim()
	await _match_done(label, await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], label))

func _boss(label: String, rules: Array, names: Array, lane_id: String) -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, label + "'s introduction")
	_check(names.all(func(n): return lab.hud.intro_body.text.contains(n)), "%s's introduction names %s" % [label, str(names)])
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", label + "'s match ready")
	await _wait_for(func(): return lab.status.text.contains("\nLane: "), label + "'s status")
	_check(lab.division.rules() == rules and lab.lane.lane_condition == lane_id, "%s: %s on %s" % [label, str(rules), lane_id])
	_check(names.all(func(n): return lab.status.text.contains(n + ": ")) and lab.status.text.contains("Lane: " + lane_id.get_slice(".", 1).capitalize()), "the status names the rules and the lane: %s" % lab.status.text)

## The lane's Nature finish, and what stands on it.
func _dressed(lane_id: String, part: String) -> bool:
	return _lane_visual() == "lane_visual." + lane_id and (part.is_empty() or lab.lane.find_child(part + "*", true, false) != null)

func _thorns() -> void:
	await _aim()
	var clumps: Array = Lane.thorn_clumps(hash([lab.equipment_seed, String(lab.division.current().id)]))
	_check(lab.lane.lane_condition == Lane.THORNS and lab.lane.thorns == clumps and clumps.size() == Lane.THORN_COUNT, "the feature's lane lays this match's clumps, from the attempt's seed and the match")
	_check(_dressed(Lane.THORNS, "Brambles"), "the lane wears the Thorns' code-drawn finish and its brambles (%s)" % _lane_visual())
	_check(lab.status.text.contains("Lane: Thorns"), "the status names the lane: %s" % lab.status.text)
	await _capture("c49_thorns")
	var caught := await _nature_frame([STRAIGHT, CLEANUP], [0.0, 0.0], "a straight ball into the Thorns")
	_check(not caught.reports[0].get("thorn_hits", []).is_empty() and caught.reports[0].roll_result.fallen_positions.size() < 10, "the straight ball is caught (%s) and does not strike" % str(caught.reports[0].get("thorn_hits")))
	if not bool(caught.match_over):
		await _focus_accept(lab.next_rack)
		caught = await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], "a hook past the Thorns")
		_check(lab.lane.thorns == clumps, "the same clumps all match")
	await _match_done("the feature on the Thorns", caught)

func _wren() -> void:
	await _boss("Wren", ["boss_rule.migration"], ["Migration"], Lane.WIND)
	_check(_dressed(Lane.WIND, "WindLeaves"), "the lane wears the Wind's finish, with its leaves (%s)" % _lane_visual())
	var vane: Control = lab.weathervane
	for i in 3: await process_frame
	var shown := vane.get_global_rect()
	_check(vane.is_visible_in_tree() and lab.get_viewport_rect().encloses(shown) and shown.position.x < 20.0 and shown.size.x <= 60.0 and is_equal_approx(shown.position.y, lab.regions.charms.position.y), "the weathervane is a small gauge at the screen's left side (%s)" % str(shown))
	_check(not lab.panels.slip.get_global_rect().intersects(shown) and not lab.card_hand.get_global_rect().intersects(shown), "clear of the score slip and the hand")
	var seen: Array = []
	for i in 180:
		await process_frame
		seen.append(vane.wind)
	var step := 0.0
	for i in range(1, seen.size()): step = maxf(step, absf(seen[i] - seen[i - 1]))
	_check(seen.max() - seen.min() > 0.005 and step > 0.0 and step < 0.01 and not vane.held, "the wind keeps changing while the player aims, a little at a time (%.3f to %.3f, %.4f a step)" % [seen.min(), seen.max(), step])
	await _capture("c49_wind")
	root.size = LANDSCAPE
	for i in 6: await process_frame
	_check(lab.get_viewport_rect().encloses(vane.get_global_rect()) and not vane.get_global_rect().intersects(lab.card_hand.get_global_rect()), "landscape: the weathervane is on screen, clear of the hand (%s, hand %s)" % [str(vane.get_global_rect()), str(lab.card_hand.get_global_rect())])
	await _capture("c49_wind_landscape")
	root.size = PORTRAIT
	for i in 6: await process_frame
	var home: Array = _rack_ids()
	var frame := await _wind_frame()
	_check(lab.scored_frames[-1].steps.any(func(s): return String(s.text) == "Migration: Every pin moves one spot along for the next frame"), "the log says every pin moves along")
	var moved: Array = [home[9]] + home.slice(0, 9)
	_check(_rack_ids() == home and range(1, 11).map(func(p): return lab.run.rack[lab._next_spot_of(p)].item_id) == moved, "between frames the Pins view shows the next frame's rack")
	var turns := 0
	while not bool(frame.match_over):
		await _focus_accept(lab.next_rack)
		turns += 1
		_check(_rack_ids() == moved and lab.run.shifted == turns, "frame %d: every pin stands one spot along (%s)" % [turns + 1, str(_rack_ids())])
		moved = [moved[9]] + moved.slice(0, 9)
		if turns == 1: await _capture("c49_migration")
		frame = await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], "Wren, a hook")
		_check(float(frame.reports[0].get("wind", 0.0)) != 0.0, "the hook's report keeps its wind")
	_check(lab.division.outcome != "lost" and turns > 0 and range(1, 11).map(func(p): return lab.run.rack[lab._next_spot_of(p)].item_id) == home, "the match over, the Pins view shows every pin home")
	await _to_shop("Wren")
	_check(_rack_ids() == home and lab.run.shifted == 0, "and in the shop every pin is (%s)" % str(_rack_ids()))
	await _leave_shop()

func _rack_ids() -> Array:
	return range(1, 11).map(func(p): return lab.run.rack[p].item_id)

## A straight ball in the Wind: locked at the release, held while it rolls, and the same
## once more when the saved roll is resumed.
func _wind_frame() -> Dictionary:
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	await _aim()
	var panel: Control = lab.assist_panel
	for pair in [[panel.position_slider, STRAIGHT[0]], [panel.aim_slider, STRAIGHT[1]], [panel.power_slider, STRAIGHT[2]], [panel.spin_slider, 0.0]]:
		await _slide(pair[0], pair[1])
	await _focus_accept(panel.throw_button)
	var thrown: float = lab.lane.wind
	await process_frame
	_check(lab.state == "rolling" and thrown != 0.0 and lab.weathervane.held and lab.weathervane.wind == thrown, "the wind locks as the ball leaves (%.4f)" % thrown)
	for i in 30: await process_frame
	_check(lab.wind_now() == thrown and lab.weathervane.wind == thrown and lab.weathervane.visible, "and holds while it rolls")
	await _capture("c49_wind_locked")
	if lab.save_store != null:
		var read: Dictionary = lab.save_store.read("attempt")
		var pending = read.get("payload", {}).get("lab", {}).get("pending")
		_check(pending is Dictionary and is_equal_approx(float(pending.get("wind", 0.0)), thrown), "the save keeps the roll's wind beside its launch")
		if pending is Dictionary:
			lab._restore(read.payload)
			_check(lab.state == "rolling" and is_equal_approx(lab.lane.wind, thrown), "a resumed roll meets the same wind (%.4f)" % lab.lane.wind)
	await _wait_for(func(): return lab.frame_reports.size() == 1, "the straight ball settles", ROLL_FRAMES)
	_check(is_equal_approx(float(lab.frame_reports[-1].get("wind", 0.0)), thrown), "and its report says so")
	return await _finish([CLEANUP], [0.0], loadout, context, "Wren, a straight ball in the wind")

func _queenie() -> void:
	await _boss("Queenie", ["boss_rule.honeytrap"], ["Honeytrap"], Lane.MOSS)
	_check(_dressed(Lane.MOSS, "") and lab.moss.is_empty() and lab.lane.moss.is_empty(), "the lane wears the Moss's finish, and none has grown yet (%s)" % _lane_visual())
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var first: Dictionary = await _throw(EDGE_SHOT)
	await _aim()
	var left: Array = _sorted(first.knockdown_log.standing)
	var wanted := {}
	for p in left: wanted[int(p)] = 0
	_check(not left.is_empty() and lab.frame_leave == {"honey": wanted} and _sorted(lab.lane.rules.get("sticky", [])) == left, "every pin the first roll left is sticky, for nothing (%s)" % str(lab.frame_leave))
	_check(lab.moss.size() == 1 and lab.lane.moss == lab.moss and lab.moss[0] == first.moss_path, "the first roll's line has grown moss")
	await _capture("c49_honeytrap")
	if lab.save_store != null:
		var read: Dictionary = lab.save_store.read("attempt")
		var grown: Array = lab.moss.duplicate(true)
		lab.moss = []
		lab._restore(read.payload)
		await _aim()
		_check(_same_lines(lab.moss, grown) and _same_lines(lab.lane.moss, grown) and lab.frame_leave == {"honey": wanted}, "the moss and the trap come back from the save (%s)" % str(lab.frame_leave))
	var scored := await _finish([HONEY_SHOT], [HOOK_SPIN], loadout, context, "Queenie, a trapped spare", {"honey": wanted})
	_check("Honeytrap: %d standing pin%s turned sticky after the first roll" % [left.size(), "" if left.size() == 1 else "s"] in _log_texts(), "the log says how many the trap caught")
	_check(scored.reports[1].knockdown_log.knockdowns.all(func(k): return k.cause == "ball"), "only the ball's own square hits freed any")
	await _focus_accept(lab.next_rack)
	var line := await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], "Queenie, a hook")
	if not bool(line.match_over):
		await _focus_accept(lab.next_rack)
		var again := await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], "Queenie, the same hook again")
		_check(float(again.reports[0].get("moss_run", 0.0)) > 1.0 and float(line.reports[0].get("moss_run", 9.0)) < float(again.reports[0].moss_run), "the repeated line runs on moss (%.1f m, %.1f m the first time)" % [float(again.reports[0].get("moss_run", 0.0)), float(line.reports[0].get("moss_run", 0.0))])
		line = again
	await _match_done("Queenie", line)

## A save keeps a line to the tenth of a millimetre.
func _same_lines(a: Array, b: Array) -> bool:
	return a.size() == b.size() and range(a.size()).all(func(i): return a[i].size() == b[i].size() and range(a[i].size()).all(func(j): return absf(float(a[i][j]) - float(b[i][j])) < 0.00001))

func _log_texts() -> Array:
	return lab.scored_frames[-1].steps.map(func(s): return String(s.text))

func _briar() -> void:
	await _wait_for(func(): return lab.state == "intro", "the champion's introduction")
	# Fixture (logged): two Charms, as if bought, so one is worth more than the other.
	for id in ["charm.flat_bonus", "charm.pin_counter"]:
		lab.run.charms.append(Inventory._entry(id, 0))
	print("J03C49 fixture: a Flat Bonus and a Pin Counter seated before Briar")
	await _boss("Briar", ["boss_rule.overgrowth", "boss_rule.hibernation"], ["Overgrowth", "Hibernation"], Lane.MOSS)
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var drawn := Inventory.create(lab.content.catalogue, _rack_ids(), [], 0)
	drawn.effects_state = lab.run.effects_state
	var first: Dictionary = await _throw(EDGE_SHOT)
	await _aim()
	var fallen: Array = _sorted(first.roll_result.fallen_positions)
	var back: int = fallen[drawn._draw_effect(fallen.size())]
	_check(fallen.size() > 1 and lab.frame_leave == {"regrown": [back], "drawn": [back]} and lab.run.effects_state == drawn.effects_state, "one of the %d fallen pins grows back, the one an independent draw names: %d (%s)" % [fallen.size(), back, str(lab.frame_leave)])
	_check(_standing() == _sorted(first.knockdown_log.standing + [back]) and lab.lane.pins.has(back), "it stands on the lane again (%s)" % str(_standing()))
	await _capture("c49_overgrowth")
	var scored := await _finish([CLEANUP], [0.0], loadout, context, "Briar, an overgrown frame", {"regrown": [back]})
	_check("Overgrowth: Pin %d grew back before the second roll" % back in _log_texts(), "the log says which")
	# Hibernation: each Charm's share worked out here, by leaving it out.
	var shares: Array = []
	for i in 2:
		var short: Dictionary = loadout.duplicate(true)
		short.charms.remove_at(i)
		if short.has("charm_growth"): short.charm_growth.remove_at(i)
		var built := Builder.build(short, lab.content.catalogue, scored.reports, {}, context.merged({"regrown": [back]}))
		shares.append(int(scored.result.score) - int(Rules.resolve(built.frame).score))
	var best: int = 1 if shares[1] > shares[0] else 0
	var name: String = lab._names[lab.run.charms[best].item_id]
	print("J03C49 shares=%s asleep=%d" % [str(shares), lab.match_asleep])
	_check(shares[best] > 0 and lab.match_asleep == best + 1 and "Hibernation: %s was worth the most, %d of the points, and falls asleep until the match ends" % [name, shares[best]] in _log_texts(), "the Charm worth the most falls asleep (%s, slot %d)" % [str(shares), lab.match_asleep])
	await _focus_accept(lab.next_rack)
	await _aim()
	_check(lab.status.text.contains(name + " is asleep until the match ends."), "the status says which Charm sleeps: %s" % lab.status.text)
	if lab.save_store != null:
		var read: Dictionary = lab.save_store.read("attempt")
		lab.match_asleep = 0
		lab._restore(read.payload)
		await _aim()
		_check(lab.match_asleep == best + 1 and lab.frame_loadout().charm_asleep.find(true) == best, "and it still sleeps after a reload (%d)" % lab.match_asleep)
	await _capture("c49_hibernation")
	var second := await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], "Briar, a hook with one Charm asleep", best)
	_check("Hibernation: %s slept and did nothing" % name in _log_texts() and lab.match_asleep in [0, best + 1], "the log says it slept")
	while not bool(second.match_over):
		await _focus_accept(lab.next_rack)
		second = await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], "Briar, a hook with one Charm asleep", best)
	_check(lab.division.outcome != "lost", "Briar is beaten")
	await _focus_accept(lab.next_rack)
	_check(lab.match_asleep == 0 or lab.state == "division_over", "the Charm wakes when the match ends")

## One frame from its first roll: the throws in order, then the bank (_finish).
func _nature_frame(shots: Array, spins: Array, label: String, asleep: int = -1) -> Dictionary:
	await _aim()
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	if asleep >= 0:
		loadout["charm_asleep"] = range(loadout.charms.size()).map(func(i): return i == asleep)
	await _throw(shots[0], spins[0])
	return await _finish(shots.slice(1), spins.slice(1), loadout, context, label)

## The frame's second roll if it needs one, then its bank against an independent
## resolution; what the rules did between the rolls is read from the lab unless the caller
## worked it out (`between`).
func _finish(shots: Array, spins: Array, loadout: Dictionary, context: Dictionary, label: String, between: Variant = null) -> Dictionary:
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
	if between == null:
		between = {}
		for key in ["honey", "regrown"]:
			if lab.frame_leave.has(key): between[key] = lab.frame_leave[key].duplicate(true)
	if lab.state != "scoring":
		await _throw(shots[0], spins[0])
	return await _nature_bank(loadout, context, between, label)

## As J03C48's `_bank`, from the frame's own reports, which a reload keeps.
func _nature_bank(loadout: Dictionary, context: Dictionary, between: Dictionary, label: String) -> Dictionary:
	var scored := await _scored()
	var reports: Array = lab.frame_reports.duplicate()
	var rules: Array = lab.division.rules()
	var built := Builder.build(loadout, lab.content.catalogue, reports, {}, context.merged(between, true))
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	print("J03C49 %s: category=%s banked=%d expected=%d fallen=%s value=%s mult=%s" % [label, scored.result.category, scored.banked, banked, str(reports.map(func(r): return r.roll_result.fallen_positions.size())), str(scored.result.get("pin_value")), str(scored.result.get("mult"))])
	for text in _log_texts().filter(func(t): return ["Migration", "Honeytrap", "Overgrowth", "Hibernation"].any(func(n): return String(t).begins_with(n))): print("J03C49   " + text)
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over)}

## Hooks until the match is over, then through the shop.
func _match_done(label: String, last: Dictionary) -> void:
	while not bool(last.match_over):
		await _focus_accept(lab.next_rack)
		last = await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], label + " frame")
	_check(lab.division.outcome != "lost", "%s is won" % label)
	await _to_shop(label)
	await _leave_shop()

func _capture(label: String) -> void:
	print("J03C49 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
