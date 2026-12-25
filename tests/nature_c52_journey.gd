extends "res://tests/nature_c50_journey.gd"
## J03C52 (E18-C52, W21-11, DC-NA2): Nature's opening pool, its sixteen initial items, in the
## real game on the C52 fixture League (--content=nature_c52). Its kit racks Orchard Pins at 2
## and 3, Clover Pins at 7 and 8 and a Honeycomb Pin at 10 among Wood Pins, and deals an Acorn
## and a Homing Ball. One logged fixture step seats the five Charms (Late Bloomer three matches
## grown), fits Honey Jar, Ivy and the three ball modifications and makes the opener a
## four-frame match, so its whole year is bowled. Then real input:
##   frame 1, Spring: the Homing Ball strikes and comes back to the hand;
##   frame 2, Summer: the Acorn Ball strikes, and its card counts it;
##   frame 3, Autumn: a ball with a Harvest Edge fells the Honeycomb Pin, whose bees honey the
##            leave (saved and read back); a ball in Beeswax frees it, and Busy Bees and the
##            Honey Jar pay;
##   frame 4, Winter: the Acorn Ball is heavier, and the Ivy has three frames.
## In its shop, Graft is bought with real taps: Its pin, then the neighbour whose kind it takes.
## The feature on the Thorns: a bare straight ball is caught, one in a Moss Wrap goes through,
## Late Bloomer is awake and Wood Grain counts the grafted pin. Briar (Overgrowth) on the Moss:
## Second Crop pays for the regrown pin, and moss slows the bare ball but not the wrapped one.
## Every bank equals an independent resolution, with the honey, the regrown pins and the luck
## worked out here. Run with --fixed-fps 60.
const ContentSet = preload("res://src/rules/content_set.gd")
const POOL := ["ball.acorn", "ball.homing", "pin.honeycomb", "pin.orchard", "pin.clover", "ball_mod.moss_wrap", "ball_mod.beeswax", "ball_mod.harvest_edge",
	"pin_mod.graft", "pin_mod.honey_jar", "pin_mod.ivy", "charm.almanac", "charm.busy_bees", "charm.food_chain", "charm.second_crop", "charm.late_bloomer"]
const HARVEST := ["ball.house", "ball_mod.harvest_edge"]
const WAXED := ["ball.house", "ball_mod.beeswax"]
const WRAPPED := ["ball.house", "ball_mod.moss_wrap"]
const BARE := ["ball.house", ""]
const ACORN := ["ball.acorn", ""]
const HOMING := ["ball.homing", ""]

var only_pick := false # a tap on a tile that is not to be confirmed yet

func _confirm(control: Control) -> void:
	if not only_pick: await super(control)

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
	_check(lab.content.id == "nature_c52", "the C52 fixture League is loaded")
	_check(_rack_ids() == ["pin.wood", "pin.orchard", "pin.orchard", "pin.wood", "pin.wood", "pin.wood", "pin.clover", "pin.clover", "pin.wood", "pin.honeycomb"], "the kit racks the Orchards, the Clovers and the Honeycomb: %s" % str(_rack_ids()))
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _pool_fixture()
	await _homing_spring()
	await _acorn_summer()
	await _honey_autumn()
	await _ivy_winter()
	await _graft_shop()
	await _wrap_on_thorns()
	await _crop_on_moss()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C52_OK")
	quit(0 if failures.is_empty() else 1)

func _set_target(match_index: int, target: int, frames: int = 0) -> void:
	for m in [lab.content.divisions[0].matches[match_index], lab.division.active.spec.matches[match_index]]:
		m["target"] = target
		if frames > 0: m["frames"] = frames

## The logged fixture step, as if all of it had been bought.
func _pool_fixture() -> void:
	var run = lab.run
	run.charms = ["charm.almanac", "charm.busy_bees", "charm.food_chain", "charm.second_crop", "charm.late_bloomer"].map(func(id): return Inventory._entry(id, 0))
	run.charms[4]["growth"] = 3
	run.rack[3].mod = "pin_mod.honey_jar"
	run.rack[9].mod = "pin_mod.ivy"
	for uid in run.cards.keys():
		if run.cards[uid].item_id == "ball.hook": run.cards.erase(uid)
	for mod in ["ball_mod.harvest_edge", "ball_mod.beeswax", "ball_mod.moss_wrap", "", ""]:
		var known: Array = run.cards.keys()
		_check(run.place("ball.house", 0, "card:new").is_empty(), "a House Ball joins the deck")
		if mod.is_empty(): continue
		var card: String = run.cards.keys().filter(func(uid): return uid not in known)[0]
		_check(run.place(mod, 0, "card:" + card).is_empty(), "%s goes on it" % mod)
	_set_target(0, TARGET, 4)
	_deal_all()
	lab._new_roll()
	for i in 3: await process_frame
	print("J03C52 fixture: Almanac, Busy Bees, Food Chain, Second Crop and Late Bloomer (three matches grown) seated, a Honey Jar at 3, Ivy at 9, House Balls with Harvest Edge, Beeswax and Moss Wrap, a four-frame opener")
	await _capture("c52_hand")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture("c52_hand_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame

## One frame: each throw is [[ball, modification], shot, spin]. What came between the rolls
## (honey from a fallen Honeycomb, Overgrowth's pin) and the Clovers' luck are worked out
## here from a copy of the run, then compared with the game's; `check_leave` runs before the
## second throw.
func _pool_frame(season: String, throws: Array, label: String, check_leave: Callable = Callable()) -> Dictionary:
	_deal_all()
	await _aim()
	_check(lab.season() == season and await _bar_says(season), "%s: the match bar shows %s (%s)" % [label, season.capitalize(), lab.season()])
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context()).merged({"season": season, "harvest": 0}, true)
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var twin = _twin()
	var extras := {}
	var luck := {}
	for i in 2:
		_check(await _arm_card(throws[i][0][0], throws[i][0][1]), "%s: %s arms from the hand" % [label, str(throws[i][0])])
		if not String(throws[i][0][1]).is_empty(): extras[i + 1] = [throws[i][0][1]]
		var report: Dictionary = await _throw(throws[i][1], throws[i][2])
		var fallen: Array = _sorted(report.roll_result.fallen_positions)
		luck = twin.draw_luck(fallen, luck)
		await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
		if lab.state == "scoring": break
		var left: Array = _sorted(report.knockdown_log.standing)
		var leave := {}
		if fallen.any(func(p): return lab.run.rack[p].item_id == "pin.honeycomb"):
			leave["honey"] = {}
			for p in left: leave.honey[p] = 25
		if "boss_rule.overgrowth" in rules and not fallen.is_empty():
			leave["regrown"] = [fallen[twin._draw_effect(fallen.size())]]
		for key in ["honey", "regrown"]:
			_check(lab.frame_leave.get(key) == leave.get(key), "%s: %s between the rolls (%s, expected %s)" % [label, key, str(lab.frame_leave), str(leave)])
		context.merge(leave, true)
		if check_leave.is_valid(): await check_leave.call(left, leave)
	_check(lab.frame_luck == luck, "%s: the Clovers' luck is the independent draw's (%s, %s)" % [label, str(lab.frame_luck), str(luck)])
	var scored := await _scored()
	var reports: Array = lab.frame_reports.duplicate()
	var built := Builder.build(loadout, lab.content.catalogue, reports, extras, context.merged({"luck": luck}, true))
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	print("J03C52 %s: category=%s banked=%d expected=%d fallen=%s" % [label, scored.result.category, scored.banked, banked, str(reports.map(func(r): return _sorted(r.roll_result.fallen_positions)))])
	for text in _log_texts(): print("J03C52   " + text)
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	if scored.result.category == "strike":
		_check(_clovers_paid(lab.frame_luck, scored.result), "%s: each Clover paid what its draw said (%s)" % [label, str(luck)])
		var toppled: int = reports[0].knockdown_log.knockdowns.filter(func(k): return k.cause == "pin").size()
		_check(scored.result.events.filter(func(e): return e.get("source", "") == "charm:3").reduce(func(t, e): return t + float(e.amount), 0.0) == float(toppled * (toppled + 1)), "%s: Food Chain pays 2, 4, 6 and on for the %d pins other pins toppled" % [label, toppled])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over)}

## A card already armed is left so.
func _arm_card(item_id: String, mod: String) -> bool:
	if lab.run.cards.has(lab.armed_ball) and lab.run.cards[lab.armed_ball].item_id == item_id and String(lab.run.card_mod(lab.armed_ball)) == mod:
		return true
	return await super(item_id, mod)

func _twin():
	return Inventory.from_dict(JSON.parse_string(JSON.stringify(lab.run.to_dict())), lab.content.catalogue)

func _mass(frame: Dictionary, roll: int = 0) -> float:
	return float(frame.reports[roll].knockdown_log.get("mass", 1.0))

func _clovers_paid(luck: Dictionary, result: Dictionary) -> bool:
	return luck.keys().all(func(p): return _paid(result, p) == (55.0 if int(luck[p][0]) < 25 else 5.0))

func _paid(result: Dictionary, spot: int) -> float:
	return result.events.filter(func(e): return e.get("source", "") == "pin:%d" % spot and e.get("op", "") == "add_value").reduce(func(total, e): return total + float(e.amount), 0.0)

func _homing_spring() -> void:
	var frame := await _pool_frame("spring", [[HOMING, HOOK, HOOK_SPIN], [BARE, CLEANUP, 0.0]], "frame 1, the Homing Ball")
	_check(frame.result.category == "strike" and lab.equipment.returned == [_uid("ball.homing")] and _uid("ball.homing") in lab.equipment.hand, "a strike brings the Homing Ball back to the hand")
	_check(_says("Almanac +40 Value (in Spring)") and _paid(frame.result, 2) == 5.0 and _paid(frame.result, 3) == 5.0, "in Spring the Almanac pays Value and each Orchard its 5")
	_check(lab.frame_luck.keys() == [7, 8] and lab.frame_luck.values().all(func(d): return d.size() == 1), "both Clovers drew once (%s)" % str(lab.frame_luck))
	_check(_says("Food Chain +") and not _says("Late Bloomer") and not _says("Busy Bees") and not _says("Second Crop"), "Food Chain pays; without honey, a regrown pin or a fourth match the others pay nothing")
	await _capture("c52_homing")
	await _focus_accept(lab.next_rack)
	_check(_uid("ball.homing") in lab.equipment.hand, "and it is in the next frame's hand")

func _acorn_summer() -> void:
	var frame := await _pool_frame("summer", [[ACORN, HOOK, HOOK_SPIN], [BARE, CLEANUP, 0.0]], "frame 2, the Acorn Ball")
	_check(frame.result.category == "strike" and is_equal_approx(_mass(frame), 0.85) and lab.run.card_strikes(_uid("ball.acorn")) == 1, "the light Acorn Ball strikes, and its card counts it (%s)" % str(_mass(frame)))
	_check(_uid("ball.acorn") not in lab.equipment.hand and lab.equipment.returned.is_empty(), "it does not come back")
	_check(_says("Almanac +6 Mult (in Summer)") and _paid(frame.result, 2) == 15.0, "in Summer the Almanac pays Mult and an Orchard 15")
	await _focus_accept(lab.next_rack)

func _honey_autumn() -> void:
	var saved := func(left: Array, leave: Dictionary) -> void:
		_check(not left.is_empty() and leave.has("honey") and _sorted(lab.lane.rules.get("sticky", [])) == left, "the Honeycomb Pin's bees make the leave sticky (%s)" % str(lab.lane.rules.get("sticky")))
		if lab.save_store != null:
			var read: Dictionary = lab.save_store.read("attempt")
			lab.frame_leave = {}
			lab.frame_mods = {}
			lab._restore(read.payload)
			await _aim()
			_deal_all()
			for i in 3: await process_frame
			_check(lab.frame_leave.get("honey") == leave.honey and lab.frame_mods.get(1, "") == "ball_mod.harvest_edge", "the honey and the Harvest Edge come back from the save (%s, %s)" % [str(lab.frame_leave), str(lab.frame_mods)])
		await _capture("c52_honeycomb")
	var frame := await _pool_frame("autumn", [[HARVEST, EDGE_SHOT, 0.0], [WAXED, HOOK, HOOK_SPIN]], "frame 3, the harvest", saved)
	var honeyed: Array = _sorted(frame.reports[0].knockdown_log.standing)
	var down: Array = _sorted(frame.reports[1].roll_result.fallen_positions)
	_check(10 in _sorted(frame.reports[0].roll_result.fallen_positions) and 3 in down and down.all(func(p): return p in honeyed), "the ball in Beeswax fells honeyed pins, the jarred one with them (%s)" % str(down))
	_check(is_equal_approx(float(lab.lane.rules.get("honey_reach", 0.0)), 0.5), "it frees them on any contact")
	_check(_says("Harvest Edge +6 Mult (in Autumn)") and _says("Almanac ×1.50 Mult (in Autumn)") and _says("Busy Bees +%d Mult" % (3 * down.size())), "Harvest Edge, the Almanac and Busy Bees pay")
	_check(_paid(frame.result, 3) == 45.0 + 25.0 + 25.0, "the Orchard with the Honey Jar pays its Autumn 45, its honey and 25 more (%s)" % str(_paid(frame.result, 3)))
	_check(not _says("Beeswax"), "Beeswax costs nothing in a frame with honey")
	await _capture("c52_harvest_log")
	await _focus_accept(lab.next_rack)

func _ivy_winter() -> void:
	await _aim()
	# Fixture (logged): the last frame's target, so the match can be won.
	_set_target(0, lab.division.match_score + 1)
	print("J03C52 fixture: the opener's target lowered to %d" % (lab.division.match_score + 1))
	var money: int = lab.run.money
	var frame := await _pool_frame("winter", [[ACORN, HOOK, HOOK_SPIN], [BARE, CLEANUP, 0.0]], "frame 4, the heavier Acorn")
	_check(is_equal_approx(_mass(frame), 0.9), "the Acorn Ball is heavier by its strike (%s)" % str(_mass(frame)))
	_check(9 not in frame.reports[0].roll_result.fallen_positions or _paid(frame.result, 9) == 10.0 + 9.0, "three frames in place: the Ivy adds 9 (%s)" % str(_paid(frame.result, 9)))
	_check(lab.run.money == money + 2 and bool(frame.match_over), "in Winter the Almanac pays $2, and the match is won")

## The Graft bought with real taps: its pin on the rack map, then the neighbour it takes after.
func _graft_shop() -> void:
	await _to_shop("the opener")
	var run = lab.run
	_check(not lab.shop.offers.is_empty() and not lab.shop.offers.any(func(o): return o.item_id in ContentSet.PENDING["league.nature"]) and POOL.all(func(id): return id in ContentSet.PENDING["league.nature"]), "the shop offers none of Nature's items yet (%s)" % str(lab.shop.offers.map(func(o): return o.item_id)))
	_check(int(run.charms[4].get("growth", 0)) == 4, "Late Bloomer has grown to four")
	run.item("pin_mod.graft").pool_weight = 1 # as W21-15 will stock it; back to 0 once bought
	run.money += 20
	lab.shop.offers[0].merge({"item_id": "pin_mod.graft", "sold": false, "price": 5}, true)
	lab._refresh_shop()
	print("J03C52 fixture: $20 more, and the Graft on offer 0 at $5 (weight 1, as W21-15 will)")
	var before: int = run.money
	await _focus_accept(lab.shop_panel.button_for_offer(0))
	await process_frame
	var two: int = lab._choice.get("targets", []).find("rack:2")
	_check(lab.shop_panel.choice_sheet.visible and two >= 0, "the Graft is offered for the 2-pin")
	if two < 0: return
	await _tap(lab.shop_panel.choice_button(two))
	await process_frame
	if lab._choice.get("kind", "") != "buy_link" and lab.shop_panel.choice_confirm.visible:
		await _tap(lab.shop_panel.choice_confirm)
		await process_frame
	_check(String(run.rack[2].mod).is_empty() and lab._choice.get("kind", "") == "buy_link" and lab.shop_panel.choice_prompt.text == "Graft on the 2-pin · $5: Pick the neighbour to graft from", "the rack map asks for the neighbour before the Graft is bought: %s" % lab.shop_panel.choice_prompt.text)
	_check(lab.shop_panel.choice_detail.text == "Tap a neighbour to see its kind." and lab.shop_panel.choice_confirm.text == "Graft", "and says how: %s / %s" % [lab.shop_panel.choice_detail.text, lab.shop_panel.choice_confirm.text])
	var targets: Array = lab._choice.get("targets", [])
	if not targets.has("rack:3") or not targets.has("rack:1"):
		_check(false, "the 1-pin and the 3-pin are among its neighbours (%s)" % str(targets))
		return
	only_pick = true
	await _tap(lab.shop_panel.choice_button(targets.find("rack:3")))
	for i in 4: await process_frame
	_check(lab.shop_panel.choice_detail.text == "The 2-pin will also count as Orchard Pin\nThey are the same kind already: Nothing changes", "a neighbour of its own kind is told apart: %s" % lab.shop_panel.choice_detail.text)
	await _tap(lab.shop_panel.choice_button(targets.find("rack:1")))
	for i in 4: await process_frame
	_check(lab.shop_panel.choice_detail.text == "The 2-pin will also count as Wood Pin\nFor effects that count or name a kind of pin", "the pick says what the Graft does: %s" % lab.shop_panel.choice_detail.text)
	await _capture("c52_graft_pick")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture("c52_graft_pick_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame
	only_pick = false
	await _tap(lab.shop_panel.choice_confirm)
	await process_frame
	_check(not lab.shop_panel.choice_sheet.visible and lab._choice.is_empty() and run.money == before - 5 and lab.shop_message == "Bought Graft: The 2-pin also counts as the 1-pin's kind, Wood Pin.", "the Graft is bought for $5, and the shop says so: %s" % lab.shop_message)
	_check(run.rack[2].mod == "pin_mod.graft" and int(run.mod_links.get(2, 0)) == 1, "it sits on the 2-pin, grafted from the 1-pin")
	_check(String(lab._pin_entry(run.rack[2], "rack", 2).text).contains("The 2-pin also counts as the 1-pin's kind, Wood Pin."), "the Pins view says the same: %s" % String(lab._pin_entry(run.rack[2], "rack", 2).text))
	run.item("pin_mod.graft").pool_weight = 0
	# Fixture (logged): Wood Grain, which counts a kind of pin, in Busy Bees' place.
	run.charms[1] = Inventory._entry("charm.wood_grain", 0)
	print("J03C52 fixture: Wood Grain seated in Busy Bees' place")
	await _leave_shop()

func _wrap_on_thorns() -> void:
	await _aim()
	_check(lab.lane.lane_condition == Lane.THORNS, "the feature is on the Thorns")
	_set_target(1, TARGET)
	lab._new_roll()
	var season: String = lab.season()
	var caught := await _pool_frame(season, [[BARE, STRAIGHT, 0.0], [WRAPPED, CLEANUP, 0.0]], "the Thorns, a bare straight ball")
	_check(not caught.reports[0].get("thorn_hits", []).is_empty(), "thorns catch the bare ball (%s)" % str(caught.reports[0].get("thorn_hits")))
	await _focus_accept(lab.next_rack)
	await _aim()
	season = lab.season()
	var through := await _pool_frame(season, [[WRAPPED, STRAIGHT, 0.0], [BARE, CLEANUP, 0.0]], "the Thorns, the same ball in a Moss Wrap")
	_check(through.reports[0].get("thorn_hits", [0]).is_empty() and through.reports[0].roll_result.fallen_positions.size() > caught.reports[0].roll_result.fallen_positions.size(), "in a Moss Wrap it goes straight through (%s) and fells more (%d, %d)" % [str(through.reports[0].get("thorn_hits")), through.reports[0].roll_result.fallen_positions.size(), caught.reports[0].roll_result.fallen_positions.size()])
	_check(_says("Late Bloomer ×1.75 Mult"), "after its fourth match Late Bloomer blooms")
	var wood: Array = _wood_down(through)
	_check(2 in wood and through.result.events.filter(func(e): return e.get("source", "") == "charm:2").reduce(func(t, e): return t + float(e.amount), 0.0) == 3.0 * wood.size(), "Wood Grain counts the grafted Orchard among the %d Wood Pins down" % wood.size())
	await _capture("c52_thorns")
	await _focus_accept(lab.next_rack)
	await _aim()
	_set_target(1, lab.division.match_score + 1)
	print("J03C52 fixture: the feature's target lowered to %d" % (lab.division.match_score + 1))
	var last := await _pool_frame(lab.season(), [[HOMING, HOOK, HOOK_SPIN], [BARE, CLEANUP, 0.0]], "the Thorns, a hook")
	_check(bool(last.match_over) and lab.division.outcome != "lost", "the feature is won")
	await _to_shop("the feature")
	await _leave_shop()

## The Wood Pins down in the frame, the grafted one with them.
func _wood_down(frame: Dictionary) -> Array:
	var down: Array = []
	for r in frame.reports: down.append_array(_sorted(r.roll_result.fallen_positions))
	return down.filter(func(p): return lab.run.rack[p].item_id == "pin.wood" or p == 2)

func _crop_on_moss() -> void:
	await _boss("Briar", ["boss_rule.overgrowth"], ["Overgrowth"], Lane.MOSS)
	_set_target(2, TARGET)
	var frame := await _pool_frame(lab.season(), [[BARE, EDGE_SHOT, 0.0], [WRAPPED, EDGE_SHOT, 0.0]], "Briar, a regrown pin")
	_check(frame.reports[1].has("moss_run") and float(frame.reports[1].moss_run) == 0.0, "the wrapped ball rolls the first one's line and feels no moss (%s)" % str(frame.reports[1].get("moss_run")))
	await _focus_accept(lab.next_rack)
	await _aim()
	var bare := await _pool_frame(lab.season(), [[BARE, EDGE_SHOT, 0.0], [WAXED, HOOK, HOOK_SPIN]], "Briar, the bare ball on moss")
	_check(float(bare.reports[0].get("moss_run", 0.0)) > 1.0, "the bare ball on that line runs on moss (%s m)" % str(bare.reports[0].get("moss_run")))
	var again: Array = lab.frame_leave.get("regrown", []).filter(func(p): return p in bare.reports[1].roll_result.fallen_positions)
	_check(again.size() == 1 and _says("Second Crop +30 Value"), "the pin Overgrowth stood up falls again, and Second Crop pays for it (%s)" % str(again))
	await _capture("c52_second_crop_log")
	await _focus_accept(lab.next_rack)
	await _aim()
	_set_target(2, lab.division.match_score + 1)
	var last := await _pool_frame(lab.season(), [[HOMING, HOOK, HOOK_SPIN], [BARE, CLEANUP, 0.0]], "Briar, the last frame")
	_check(bool(last.match_over) and lab.division.outcome != "lost", "Briar is beaten")

func _capture(label: String) -> void:
	print("J03C52 %s lab=%s season=%s lane=%s score=%d" % [label, lab.state, lab.season(), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
