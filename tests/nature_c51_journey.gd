extends "res://tests/nature_c50_journey.gd"
## J03C51 (E18-C51, W21-10, DC-NA1): Nature's six earned items themselves in the real game,
## on the C51 fixture League (--content=nature_c51). Its kit racks a Goose Pin at 1 and
## Mushroom Pins at 6 and 10 among Wood Pins, and deals the Hive, Heartwood and Hook Balls.
## One logged fixture step seats Winter Store and Wildwood, ages the Heartwood Ball by six
## matches and makes the opener a four-frame match, so its whole year is bowled. Then real
## input:
##   frame 1, Spring: the Hive Ball down the right edge honeys every pin it leaves; both
##            Mushroom Pins grow back; all of it comes back from the save; the freed pins
##            pay their honey, and a Mushroom down again its 20. The Goose moves to spot 2;
##   frame 2, Summer: the Heartwood Ball strikes with three years on its card;
##   frame 3, Autumn: a spare with regrown pins, so Wildwood doubles the Mult, and the
##            Winter Store keeps what the frame banked;
##   frame 4, Winter: a fifth of it joins the frame, and the store is spent.
## The shop then offers none of the six. On through the feature to Wren (Migration) on the
## Wind, where the Goose moves two spots a frame: The rule's and its own.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const ContentSet = preload("res://src/rules/content_set.gd")
const EARNED := ["ball.hive", "ball.heartwood", "pin.goose", "pin.mushroom", "charm.winter_store", "charm.wildwood"]
const ALL_SPOTS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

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
	_check(lab.content.id == "nature_c51", "the C51 fixture League is loaded")
	_check(_rack_ids() == ["pin.goose", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.mushroom", "pin.wood", "pin.wood", "pin.wood", "pin.mushroom"], "the kit racks the Goose and the Mushrooms: %s" % str(_rack_ids()))
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _earned_fixture()
	await _hive_spring()
	await _heartwood_summer()
	await _wildwood_autumn()
	await _store_winter()
	await _shop_and_feature()
	await _goose_and_wren()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C51_OK")
	quit(0 if failures.is_empty() else 1)

## The logged fixture step.
func _earned_fixture() -> void:
	var run = lab.run
	run.charms = [Inventory._entry("charm.winter_store", 0), Inventory._entry("charm.wildwood", 0)]
	run.cards[_uid("ball.heartwood")]["age"] = 6
	for m in [lab.content.divisions[0].matches[0], lab.division.active.spec.matches[0]]:
		m["frames"] = 4
		m["target"] = TARGET
	lab._new_roll()
	_deal_all()
	for i in 3: await process_frame
	print("J03C51 fixture: Winter Store and Wildwood seated, the Heartwood Ball aged six matches, a four-frame opener")
	await _capture("c51_hand")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture("c51_hand_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame

## The frame's inputs before its first roll, with the season, store and years this journey
## says it has.
func _earned_inputs(season: String, harvest: int = 0, years: int = 0) -> Dictionary:
	var rules: Array = lab.division.rules()
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	if years > 0: loadout["roll_years"] = {1: years}
	return {"loadout": loadout, "context": RivalRules.frame_context(rules, lab.frame_context()).merged({"season": season, "harvest": harvest}, true)}

func _goose() -> int:
	return ALL_SPOTS.filter(func(p): return lab.run.rack[p].item_id == "pin.goose").front()

func _mushrooms() -> Array:
	return ALL_SPOTS.filter(func(p): return lab.run.rack[p].item_id == "pin.mushroom")

## What a first roll grows back: its Mushrooms, then Wildwood's one drawn from the others.
func _grown(twin, fallen: Array) -> Array:
	var mushrooms: Array = _mushrooms().filter(func(p): return p in fallen)
	var rest: Array = fallen.filter(func(p): return p not in mushrooms)
	return _sorted(mushrooms + ([rest[twin._draw_effect(rest.size())]] if not rest.is_empty() else []))

func _twin():
	return Inventory.from_dict(JSON.parse_string(JSON.stringify(lab.run.to_dict())), lab.content.catalogue)

func _paid(result: Dictionary, spot: int) -> float:
	return result.events.filter(func(e): return e.get("source", "") == "pin:%d" % spot and e.get("op", "") == "add_value").reduce(func(total, e): return total + float(e.amount), 0.0)

func _hive_spring() -> void:
	await _aim()
	_check(lab.season() == "spring" and await _arm_card("ball.hive", ""), "frame 1, Spring: the Hive Ball arms from the hand")
	var rolls_as: Dictionary = lab.lane.physics.get("balls", {}).get("ball.hive", {})
	_check(is_equal_approx(float(rolls_as.get("spin_response", 0.0)), 0.7), "and the lane rolls it with 0.7 of the hook (%s)" % str(rolls_as))
	var inputs := _earned_inputs("spring")
	var twin = _twin()
	var first: Dictionary = await _throw(EDGE_SHOT)
	await _aim()
	var fallen: Array = _sorted(first.roll_result.fallen_positions)
	var left: Array = _sorted(first.knockdown_log.standing)
	var honey := {}
	for p in left: honey[p] = 25
	var up := _grown(twin, fallen)
	print("J03C51 the Hive Ball: fallen=%s leave=%s" % [str(fallen), str(lab.frame_leave)])
	_check(first.roll_result.ball_id == "ball.hive" and _mushrooms().any(func(p): return p in fallen), "it is the Hive Ball's roll, and it fells a Mushroom Pin (%s)" % str(fallen))
	_check(lab.frame_leave == {"honey": honey, "regrown": up} and _standing() == _sorted(left + up), "every pin it left is honeyed for 25, and the Mushrooms stand again (%s, expected %s)" % [str(lab.frame_leave), str(up)])
	_check(_sorted(lab.lane.rules.get("sticky", [])) == left, "the lane makes the leave sticky (%s)" % str(lab.lane.rules.get("sticky")))
	if lab.save_store != null:
		var read: Dictionary = lab.save_store.read("attempt")
		lab.frame_leave = {}
		lab._restore(read.payload)
		await _aim()
		_check(lab.frame_leave == {"honey": honey, "regrown": up} and _standing() == _sorted(left + up), "honey and Mushrooms come back from the save (%s)" % str(lab.frame_leave))
	await _capture("c51_hive")
	var scored := await _finish([HONEY_SHOT], [HOOK_SPIN], inputs.loadout, inputs.context, "frame 1, the Hive Ball", {"honey": honey, "regrown": up})
	var down: Array = _sorted(scored.reports[1].roll_result.fallen_positions)
	var freed: Array = down.filter(func(p): return p in left)
	_check(not freed.is_empty() and freed.all(func(p): return _paid(scored.result, p) == (5.0 if p == 1 else 10.0) + 25.0), "each honeyed pin freed pays its 25 on top of its own Value, the Goose at 1 its 5 (%s)" % str(freed))
	_check(_mushrooms().filter(func(p): return p in fallen).all(func(p): return _paid(scored.result, p) == (25.0 if p in down else 5.0)), "a Mushroom pays 5, and 20 more if it fell again")
	_check(_says("Honey +25 Value (honeyed)") and _says("Mushroom Pin +5 Value (first fall)") and _says("Mushroom Pin +20 Value (grew back)"), "the log names the honey and both of a Mushroom's falls (%s)" % str(_log_texts()))
	await _capture("c51_hive_log")
	_check(ALL_SPOTS.map(func(p): return lab.run.rack[lab._next_spot_of(p)].item_id).find("pin.goose") == 1, "the Pins view shows the Goose on spot 2 for the next frame")
	await _focus_accept(lab.next_rack)
	_check(_goose() == 2 and lab.run.rack[1].item_id == "pin.wood", "and it stands there")

func _heartwood_summer() -> void:
	_deal_all()
	await _aim()
	_check(lab.season() == "summer" and await _arm_card("ball.heartwood", ""), "frame 2, Summer: the Heartwood Ball arms")
	var inputs := _earned_inputs("summer", 0, 3)
	await _throw(HOOK, HOOK_SPIN)
	var frame := await _finish([CLEANUP], [0.0], inputs.loadout, inputs.context, "frame 2, the Heartwood Ball")
	_check(frame.result.category == "strike" and is_equal_approx(float(frame.result.mult), 4.0 * 1.3), "a strike, ×1.3 for three years (%s)" % str(frame.result.mult))
	_check(_says("Heartwood Ball ×1.30 Mult (3 × +0.10 per year in the deck)"), "the log counts its years")
	_check(_paid(frame.result, 2) == 10.0 and _mushrooms().all(func(p): return _paid(frame.result, p) == 5.0) and lab.frame_leave.is_empty(), "the Goose pays its spot, 2 × 5; a strike's Mushrooms pay 5 and stay down")
	await _capture("c51_heartwood_log")
	await _focus_accept(lab.next_rack)

func _wildwood_autumn() -> void:
	_deal_all()
	await _aim()
	_check(lab.season() == "autumn" and _goose() == 3, "frame 3, Autumn: the Goose is on spot 3")
	var inputs := _earned_inputs("autumn")
	var twin = _twin()
	var first: Dictionary = await _throw(EDGE_SHOT)
	await _aim()
	var up := _grown(twin, _sorted(first.roll_result.fallen_positions))
	_check(lab.frame_leave == {"regrown": up}, "a House Ball honeys nothing; what fell grows back as drawn (%s, expected %s)" % [str(lab.frame_leave), str(up)])
	await _capture("c51_wildwood")
	var frame := await _finish([HOOK], [HOOK_SPIN], inputs.loadout, inputs.context, "frame 3, Wildwood", {"regrown": up})
	_check(frame.result.category == "spare" and float(frame.result.mult) == (8.0 if _says("Perfect +10 Value +2 Mult") else 4.0) and _says("Wildwood ×2 Mult"), "the spare over regrown pins pays ×2 Mult (%s, ×%s)" % [frame.result.category, str(frame.result.mult)])
	_check(lab.run.harvest == frame.banked and frame.banked > 0, "the Winter Store keeps the frame's %d" % frame.banked)
	await _capture("c51_wildwood_log")
	await _focus_accept(lab.next_rack)

func _store_winter() -> void:
	_deal_all()
	await _aim()
	# Fixture (logged): the last frame's target, so the match can be won.
	for m in [lab.content.divisions[0].matches[0], lab.division.active.spec.matches[0]]: m["target"] = lab.division.match_score + 1
	var stored: int = lab.run.harvest
	var inputs := _earned_inputs("winter", stored)
	_check(lab.season() == "winter", "frame 4, Winter")
	await _throw(HOOK, HOOK_SPIN)
	var frame := await _finish([CLEANUP], [0.0], inputs.loadout, inputs.context, "frame 4, the Winter Store")
	_check(_says("Winter Store: Banks %d more, a fifth of the %d the Autumn frame banked" % [stored / 5, stored]) and frame.banked == int(frame.result.pin_value * frame.result.mult) + stored / 5, "a fifth of the Autumn frame joins it")
	_check(lab.run.harvest == 0 and bool(frame.match_over), "the store is spent, and the match is won")
	await _capture("c51_store_log")

func _shop_and_feature() -> void:
	var goose := _goose()
	await _to_shop("the opener")
	_check(_goose() == goose + 1 and int(lab.run.cards[_uid("ball.heartwood")].age) == 7, "in the shop the Goose has moved on, and the Heartwood Ball is a match older")
	_check(not lab.shop.offers.is_empty() and not lab.shop.offers.any(func(o): return o.item_id in EARNED), "the shop offers none of the six yet (%s)" % str(lab.shop.offers.map(func(o): return o.item_id)))
	_check(EARNED.all(func(id): return not lab.run.item(id).unlock.prerequisites.is_empty()), "each waits for its own gate")
	await _leave_shop()
	await _aim()
	await _match_done("the feature", await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], "the feature"))

func _goose_and_wren() -> void:
	await _boss("Wren", ["boss_rule.migration"], ["Migration"], Lane.WIND)
	await _aim()
	var goose := _goose()
	var frame := await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], "Wren, frame 1")
	_check(not bool(frame.match_over), "Wren takes more than a frame")
	var shown: int = ALL_SPOTS.map(func(p): return lab.run.rack[lab._next_spot_of(p)].item_id).find("pin.goose") + 1
	await _focus_accept(lab.next_rack)
	_check(_goose() == wrapi(goose + 2, 1, 11) and shown == _goose(), "under Migration the Goose moves two spots, as the Pins view said (%d to %d, shown %d)" % [goose, _goose(), shown])
	await _capture("c51_goose_migration")
	frame = await _nature_frame([HOOK, CLEANUP], [HOOK_SPIN, 0.0], "Wren, frame 2")
	var spot := _goose() if not bool(frame.match_over) else 0
	_check(spot == 0 or _paid(frame.result, spot) == 5.0 * spot, "and pays the spot it stands on")

func _capture(label: String) -> void:
	print("J03C51 %s lab=%s season=%s lane=%s score=%d" % [label, lab.state, lab.season(), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
