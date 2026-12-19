extends "res://tests/foundry_c41_journey.gd"
## J03C44 (E18-C44, W20-7, DC-FO1): Foundry's unlock spine in the real game, on the C44
## fixture League (--content=foundry_c44). Its kit racks the four spine pins among six
## Ruby Pins (the Tempered Pin at 2, the Detonator Pin at 3, the Crucible Pin at 5, the
## Boiler Pin at 7) and deals the Counterweight and Splitter Balls. No Foundry blast item
## has landed yet (the Spark Ball is W20-8's), so one logged fixture step deals
## mechanics_c43's Spark Ball and seats Molten Core, as if bought. Then real input:
##   Division 1 opener: the Spark Ball's blast, and the Crucible Pin +15 for each pin a
##            blast knocked down; Molten Core halves the Mult of a light ball's strike;
##   Division 1 feature: the Splitter Ball splits in two at 15 ft;
##   Gauge (Pressure Gauge): a small frame banks 0 while the Boiler Pin stands and
##            stores +40; then the Counterweight, 5% heavier for the one heavy pin,
##            fells the Boiler, which adds its store;
##   Foreman Kole (Blast Doors) on the Slag Heap: the pins the Detonator topples count as
##            the ball's own hits, so their Value scores;
##   Glassjaw (Brittle Rack) on the Rolling Mill: every fallen pin draws to crack but the
##            Tempered Pin, which never does;
##   Iron Mae, champion (Heavy Set plus Pressure Gauge): every pin two and a half times as
##            heavy, so the Counterweight weighs 1.5 House Balls.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const C43 = preload("res://tests/mechanics_c43_test.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const LANDSCAPE := Vector2i(800, 450)
const SPINE_RACK := {2: "pin.tempered", 3: "pin.detonator", 5: "pin.crucible", 7: "pin.boiler"}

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
	_check(lab.content.id == "foundry_c44", "the C44 fixture League is loaded")
	_check(SPINE_RACK.keys().all(func(p): return lab.run.rack[p].item_id == SPINE_RACK[p]), "the kit racks the Tempered, Detonator, Crucible and Boiler Pins: %s" % str(lab.run.rack.values().map(func(e): return e.item_id)))
	_check(is_equal_approx(float(lab.lane.pins[2].mass), Lane.PIN_MASS * 1.4) and is_equal_approx(float(lab.lane.pins[3].mass), Lane.PIN_MASS), "on the lane the Tempered Pin weighs 1.4 times as much as Wood; the others as Wood")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _fixture()
	await _spark_opener()
	await _split_feature()
	await _gauge()
	await _kole_spine()
	await _glassjaw_spine()
	await _champion()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C44_OK")
	quit(0 if failures.is_empty() else 1)

## The logged fixture step: mechanics_c43's Spark Ball joins this run's catalogue and
## deck (W20-8 lands the real one), and Molten Core the Charms.
func _fixture() -> void:
	var catalogue: Dictionary = lab.content.catalogue
	var spark: Dictionary = C43._catalogue_with_fixtures().items.filter(func(i): return i.id == "ball.test_spark")[0]
	catalogue.items.append(spark)
	lab._names[spark.id] = spark.name
	var run = lab.run
	run._index(catalogue)
	run.charms = [Inventory._entry("charm.molten_core", 0)]
	_check(run.place("ball.test_spark", 0, "card:new").is_empty(), "the Spark Ball's card joins the deck")
	_check(["ball.counterweight", "ball.splitter", "ball.test_spark"].all(func(id): return run.cards.values().any(func(c): return c.item_id == id)), "the deck holds the Counterweight, the Splitter and the Spark")
	lab.equipment.sync(run.deck_cards())
	for uid in run.cards: # dealt into this frame's hand, as every frame deals all three (a hand holds four)
		if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)
	lab._new_roll()
	lab._refresh_hand()
	for i in 3: await process_frame
	print("J03C44 fixture: mechanics_c43's Spark Ball in the run's catalogue and deck; Molten Core in the Charms")
	await _capture("c44_hand")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture("c44_hand_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame

## Division 1's opener: the Spark Ball's blast pays the Crucible Pin.
func _spark_opener() -> void:
	await _aim()
	_check(await _arm("ball.test_spark"), "the Spark Ball arms from the hand")
	var frame := await _spine_frame([HOOK], [HOOK_SPIN], "the Spark Ball")
	var report: Dictionary = frame.reports[0]
	var log: Dictionary = report.knockdown_log
	var blasted: Array = Builder.blasted(log, report.roll_result.fallen_positions)
	var crucible: Array = _events(frame.result, "pin:5").filter(func(e): return e.op == "add_value" and e.get("per", "") == "blasted")
	print("J03C44 Spark blasts=%s blasted=%s crucible=%s" % [str(log.get("blasts", [])), str(blasted), str(crucible)])
	_check(not log.get("blasts", []).is_empty() and not blasted.is_empty(), "the Spark Ball bursts at the first pin it hits, and %d pins fall to the blast" % blasted.size())
	_check(5 in report.roll_result.fallen_positions and crucible.size() == 1 and int(crucible[0].count) == blasted.size() and float(crucible[0].amount) == 15.0 * blasted.size(),
		"the Crucible Pin falls and pays +15 for each of the %d pins a blast knocked down" % blasted.size())
	_check(frame.lines.any(func(l): return l.begins_with("Pin 5 Crucible Pin +%d Value" % (15 * blasted.size()))), "the log names the Crucible Pin's pay")
	_molten_check(frame, false, "the Spark Ball")
	await _capture("c44_crucible")
	await _won("the opener", frame)

## Division 1's feature: the Splitter Ball splits in two and both halves roll on.
func _split_feature() -> void:
	await _aim()
	_check(await _arm("ball.splitter"), "the Splitter Ball arms from the hand")
	var frame := await _spine_frame([HOOK], [HOOK_SPIN], "the Splitter Ball")
	var report: Dictionary = frame.reports[0]
	var log: Dictionary = report.knockdown_log
	print("J03C44 Splitter split=%s fallen=%s ball_2=%s" % [str(log.get("split")), str(report.roll_result.fallen_positions), str(report.final_state.get("ball_2"))])
	_check(report.roll_result.ball_id == "ball.splitter" and bool(log.get("split", false)) and report.final_state.has("ball_2"), "the Splitter Ball splits in two at 15 ft, and the report keeps the second half's place")
	_check(not report.roll_result.fallen_positions.is_empty() and Contracts.validate("knockdown_log", log).is_empty(), "the halves reach the pins (%d down), and the log satisfies its contract" % report.roll_result.fallen_positions.size())
	await _won("the feature", frame)

## Gauge: the Boiler Pin stores through a small frame, then the Counterweight fells it.
func _gauge() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Gauge's introduction")
	_check(lab.hud.intro_body.text.contains("Pressure Gauge"), "Gauge's introduction names Pressure Gauge")
	await _focus_accept(lab.hud.intro_button) # House Oil: the status has no lane line to wait for
	await _wait_for(func(): return lab.state == "aim" and lab.status.text.contains("Pressure Gauge"), "Gauge's match ready, its status written")
	var target: int = lab.division.target()
	var needle := RivalRules.needle(lab.division.rules(), target)
	_check(lab.division.rules() == ["boss_rule.pressure_gauge"], "Gauge: Pressure Gauge")
	var small := await _spine_frame([RIGHT_EDGE, GUTTER], [0.0, 0.0], "Gauge, a small frame")
	var down := _down(small.reports)
	_check(7 not in down and int(small.result.score) < needle and small.banked == 0, "a small frame (%d, under the needle at %d) banks 0, and the Boiler Pin at 7 stands" % [int(small.result.score), needle])
	_check(int(lab.run.rack[7].get("charge", 0)) == 40 and lab.run.loadout().get("pin_charge", {}) == {7: 40}, "standing through the frame, it stores +40 (%s)" % str(lab.run.rack[7]))
	await _focus_accept(lab.next_rack)
	await _aim()
	_check(await _arm("ball.counterweight"), "the Counterweight arms from the hand")
	var big := await _spine_frame([HOOK], [HOOK_SPIN], "Gauge, the Counterweight")
	var log: Dictionary = big.reports[0].knockdown_log
	var released: Array = _events(big.result, "pin:7").filter(func(e): return e.get("per", "") == "charge")
	print("J03C44 Counterweight mass=%s fallen=%s release=%s category=%s" % [str(log.get("mass")), str(_down(big.reports)), str(released), big.result.category])
	_check(big.reports[0].roll_result.ball_id == "ball.counterweight" and is_equal_approx(float(log.get("mass", 0.0)), 1.05), "the Counterweight weighs 5%% more for the one heavy pin standing, the Tempered Pin (%s)" % str(log.get("mass")))
	_check(7 in _down(big.reports) and released.size() == 1 and float(released[0].amount) == 40.0 and not lab.run.rack[7].has("charge"), "the Boiler Pin falls and adds the 40 it stored, and its store is empty")
	_check(big.lines.any(func(l): return l.begins_with("Pin 7 Boiler Pin +40 Value")), "the log names the Boiler Pin's release")
	_molten_check(big, true, "the Counterweight")
	_check(int(big.banked) >= needle, "the frame (%d) clears the needle at %d" % [int(big.banked), needle])
	await _capture("c44_boiler")
	await _won("Gauge", big)

## Foreman Kole: the pins the Detonator Pin topples count as the ball's own hits.
func _kole_spine() -> void:
	await _to_boss("Division 2")
	_check(lab.hud.intro_body.text.contains("Blast Doors"), "Foreman Kole's introduction names Blast Doors")
	await _begin("Foreman Kole")
	_check(lab.division.rules() == ["boss_rule.blast_doors"] and lab.lane.lane_condition == Lane.SLAG_HEAP, "Foreman Kole: Blast Doors on the Slag Heap")
	var frame := await _spine_frame([HOOK], [HOOK_SPIN], "Foreman Kole, a hook")
	var report: Dictionary = frame.reports[0]
	var log: Dictionary = report.knockdown_log
	var fallen: Array = report.roll_result.fallen_positions
	var own: Array = Builder.knockdown_order(log, fallen, true)
	var relayed: Array = Builder.knockdown_order(log, fallen, true, [3])
	var toppled_by_3: Array = log.knockdowns.filter(func(k): return k.cause == "pin" and int(k.source_position) == 3 and int(k.position) in fallen).map(func(k): return int(k.position))
	var blocked: Array = _events(frame.result, "").filter(func(e): return e.has("blocked_from")).map(func(e): return int(String(e.source).trim_prefix("pin:")))
	print("J03C44 Kole own=%s relayed=%s toppled_by_3=%s blocked=%s" % [str(own), str(relayed), str(toppled_by_3), str(blocked)])
	_check(3 in fallen and not toppled_by_3.is_empty() and toppled_by_3.all(func(p): return p in relayed and p not in own), "the Detonator at 3 falls and the %d pins it topples (%s) count as the ball's own" % [toppled_by_3.size(), str(toppled_by_3)])
	var unrelayed: int = fallen.filter(func(p): return int(p) not in relayed).size()
	_check(blocked.all(func(p): return p not in relayed) and frame.lines.has("Blast Doors: %d pin%s toppled by another pin added no Value" % [unrelayed, "" if unrelayed == 1 else "s"]),
		"Blast Doors blocks only the %d pins neither the ball nor the Detonator knocked down (%s), and the log counts them" % [unrelayed, str(blocked)])
	var ruby_relayed: Array = toppled_by_3.filter(func(p): return lab.run.rack[p].item_id == "pin.ruby")
	_check(ruby_relayed.all(func(p): return _events(frame.result, "pin:%d" % p).any(func(e): return e.op == "add_value" and float(e.amount) == 10.0)), "each Ruby it toppled keeps its +10 Value")
	_check(not _events(frame.result, "pin:3").any(func(e): return e.op == "add_value" and float(e.amount) > 0.0), "the Detonator scores no Value of its own")
	await _capture("c44_detonator")
	await _won("Foreman Kole", frame, true)

## Glassjaw: every fallen pin that is not Wood draws to crack, but the Tempered Pin.
func _glassjaw_spine() -> void:
	await _to_boss("Division 3")
	_check(lab.hud.intro_body.text.contains("Brittle Rack"), "Glassjaw's introduction names Brittle Rack")
	await _begin("Glassjaw")
	_check(lab.division.rules() == ["boss_rule.brittle_rack"] and lab.lane.lane_condition == Lane.ROLLING_MILL, "Glassjaw: Brittle Rack on the Rolling Mill")
	var tempered_fell := 0
	var last := {}
	while true:
		var rack: Dictionary = lab.run.rack.duplicate(true)
		var drawn := Inventory.create(lab.content.catalogue, ["pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"], [], 0)
		drawn.effects_state = lab.run.effects_state
		last = await _spine_frame([HOOK], [HOOK_SPIN], "Glassjaw frame")
		var spots: Array = _down(last.reports).keys()
		spots.sort()
		var expected: Array = []
		for p in spots:
			if rack[p].item_id != "pin.wood" and rack[p].item_id != "pin.tempered" and drawn._draw_effect(100) < RivalRules.CRACK_CHANCE:
				expected.append(p)
		var now: Array = lab.run.transformed.map(func(t): return int(t.position))
		_check(now == expected and lab.run.effects_state == drawn.effects_state, "each fallen pin that is not Wood draws once, in rack order, but the Tempered Pin: cracks %s, independently %s" % [str(now), str(expected)])
		if 2 in spots:
			tempered_fell += 1
		_check(lab.run.rack[2].item_id == "pin.tempered", "the Tempered Pin at 2 never cracks")
		if bool(last.match_over):
			break
		await _focus_accept(lab.next_rack)
	_check(tempered_fell > 0, "the Tempered Pin fell in %d frames and stayed Tempered" % tempered_fell)
	await _capture("c44_tempered")
	_check(lab.division.outcome != "lost", "Glassjaw is beaten")
	await _focus_accept(lab.next_rack)
	if lab.state == "shop":
		await _leave_shop()

## Iron Mae, champion: under Heavy Set every pin is heavy, so the Counterweight is heaviest.
func _champion() -> void:
	await _to_boss("Division 4")
	_check(lab.hud.intro_body.text.contains("Heavy Set") and lab.hud.intro_body.text.contains("Pressure Gauge"), "the champion's introduction names both rules")
	await _begin("Iron Mae")
	_check(lab.division.rules() == ["boss_rule.heavy_set", "boss_rule.pressure_gauge"] and lab.lane.lane_condition == Lane.SLAG_HEAP, "Iron Mae, champion: Heavy Set plus Pressure Gauge on the Slag Heap")
	_check(is_equal_approx(float(lab.lane.pins[2].mass), Lane.PIN_MASS * 1.4 * 2.5) and is_equal_approx(float(lab.lane.pins[1].mass), Lane.PIN_MASS * 2.5), "Heavy Set: every pin two and a half times as heavy, the Tempered Pin's 1.4 with it")
	await _aim()
	_check(await _arm("ball.counterweight"), "the Counterweight arms from the hand")
	var frame := await _spine_frame([HOOK], [HOOK_SPIN], "Iron Mae, the Counterweight")
	var log: Dictionary = frame.reports[0].knockdown_log
	print("J03C44 champion Counterweight mass=%s fallen=%s category=%s" % [str(log.get("mass")), str(_down(frame.reports)), frame.result.category])
	_check(is_equal_approx(float(log.get("mass", 0.0)), 1.5), "the Counterweight weighs 1.5 House Balls: ten standing pins, all heavy under Heavy Set (%s)" % str(log.get("mass")))
	_molten_check(frame, true, "the Counterweight under Heavy Set")
	await _capture("c44_champion")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture("c44_champion_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame
	while not bool(frame.match_over):
		await _focus_accept(lab.next_rack)
		frame = await _spine_frame([HOOK], [HOOK_SPIN], "Iron Mae frame")
	_check(lab.division.outcome != "lost", "Iron Mae is beaten")

## Molten Core: ×2 Mult on a heavy ball's strike, ×0.5 on any other strike, else nothing.
func _molten_check(frame: Dictionary, heavy: bool, label: String) -> void:
	var by_charm: Array = _events(frame.result, "charm:1").filter(func(e): return e.op == "multiply_mult")
	if frame.result.category != "strike":
		_check(by_charm.is_empty(), "%s: no strike, so Molten Core does nothing (%s)" % [label, frame.result.category])
		return
	_check(by_charm.size() == 1 and float(by_charm[0].amount) == (2.0 if heavy else 0.5), "%s strikes: Molten Core ×%s Mult (%s)" % [label, "2" if heavy else "0.5", str(by_charm)])

## The fallen spots of a frame's rolls.
static func _down(reports: Array) -> Dictionary:
	var out := {}
	for r in reports:
		for p in r.roll_result.fallen_positions: out[int(p)] = true
	return out

## A result's events from one source ("" for all).
static func _events(result: Dictionary, source: String) -> Array:
	return result.get("events", []).filter(func(e): return source.is_empty() or String(e.get("source", "")) == source)

## Hooks until the match is over, then through the shop (or to the next Division's boss).
func _won(label: String, last: Dictionary, leave_shop := true) -> void:
	while not bool(last.match_over):
		await _focus_accept(lab.next_rack)
		last = await _spine_frame([HOOK], [HOOK_SPIN], label + " frame")
	_check(lab.division.outcome != "lost", "%s is won" % label)
	await _focus_accept(lab.next_rack)
	if lab.state == "shop" and leave_shop:
		await _leave_shop()

## One frame (CLEANUP for a second roll none is given for), its bank checked against an
## independent resolution with the rules' loadout and context, taken before the frame.
func _spine_frame(shots: Array, spins: Array, label: String) -> Dictionary:
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var before: int = lab.history.size()
	await _throw(shots[0], spins[0])
	var wanted: Dictionary = RivalRules.lane_rules(rules)
	_check(wanted.keys().all(func(k): return lab.lane.rules.get(k) == wanted[k]), "%s: the roll's lane carries the rules in force (%s)" % [label, str(lab.lane.rules)])
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		await _throw(shots[1] if shots.size() > 1 else CLEANUP, spins[1] if spins.size() > 1 else 0.0)
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var built := Builder.build(loadout, lab.content.catalogue, reports, {}, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(st): return String(st.text))
	print("J03C44 %s: category=%s score=%d banked=%d expected=%d value=%s mult=%s balls=%s fallen=%s" % [label, scored.result.category, int(scored.result.score), scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), str(reports.map(func(r): return r.roll_result.ball_id)), str(reports.map(func(r): return r.roll_result.fallen_positions))])
	for l in lines: print("J03C44   " + l)
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines}

func _capture(label: String) -> void:
	print("J03C44 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
