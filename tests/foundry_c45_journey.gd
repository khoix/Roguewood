extends "res://tests/foundry_c41_journey.gd"
## J03C45 (E18-C45, W20-8, DC-FO2): Foundry's opening pool in the real game, on the C45
## fixture League (--content=foundry_c45). Its kit racks Wood Pins with an Oak Pin at 8
## and deals two Spark Balls and two Wrecking Balls. One logged fixture step fits the
## pool as if bought: the four Charms (Blast Radius, Dead Weight, Clean Hit, Safety
## Valve), the pin modifications (Lead Weight at 2, Heat Sinks at 3 and 5, Hairline Cracks
## at 4 and 7) and the ball modifications (Hot Iron on a Spark and a Wrecking Ball, Lead
## Core on the other Spark, the Flux Coat on the other Wrecking Ball). Then real input,
## card taps and throws:
##   Division 1 opener (Rolling Mill): a straight House Ball rides the grooves, the Flux
##            Coat's straight ball hops them; the lead-cored Spark Ball weighs 1.2 and
##            hooks 0.85 as much; in its shop the Rivet, put on offer by a logged
##            step, is bought with real taps: the 6-pin on the rack map, then the
##            neighbour to rivet it to, the 3-pin;
##   Division 1 feature (Slag Heap): the House Ball meets a lump, the Flux Coat's ball
##            rolls over the lumps on its line;
##   Foreman Kole (Blast Doors) on the Slag Heap: the Hot Iron Wrecking Ball's own hits
##            pay their +20 Value;
##   a second logged step coats the lead-cored Spark with the Shrapnel Coat instead;
##   Division 2 opener (House Oil): the Spark Ball bursts at the first pin it meets; Blast
##            Radius and the Heat Sinks pay for the pins blasts fell; Hot Iron heats over
##            four rolls in a row, across two frames, and overheats on the fourth;
##   Division 2 feature: the Shrapnel Coat blasts beside the gutter its ball drops into;
##            then a slow House Ball angled onto pin 10 knocks down only that pin, so
##            Clean Hit pays;
##   Gauge (Pressure Gauge): a small House frame, the Rivet pulling its pin down, is
##            floored by the Safety Valve to half the target, so it clears the needle.
## In every frame: the bank equals an independent resolution (with the cards' ball
## modifications); Lead Weight, Hairline Crack, Heat Sink, the Rivet, Dead Weight, Clean
## Hit, Blast Radius, the Safety Valve's cost, Hot Iron's heat, each ball's weight and the
## Wrecking Ball's per-hit Value are checked against the frame's rolls; every Hairline
## Crack draw is checked against an independent draw on the effects stream. Run with
## --fixed-fps 60.
const LANDSCAPE := Vector2i(800, 450)
const WOOD10 := ["pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood", "pin.wood"]
const CHARMS := ["charm.blast_radius", "charm.dead_weight", "charm.clean_hit", "charm.safety_valve"]
const PIN_MODS := {2: "pin_mod.lead_weight", 3: "pin_mod.heat_sink", 4: "pin_mod.hairline_crack", 5: "pin_mod.heat_sink", 7: "pin_mod.hairline_crack"}
const HOT_IRON := "ball_mod.hot_iron"
const HEAT_LIMIT := 4
const SOFT_EDGE := [0.95, 0.25, 0.3] # slow, angled a quarter degree right of pin 6 onto pin 10: it knocks down only pin 10

var hot_spark := ""
var cored_spark := "" # Lead Core in Division 1, the Shrapnel Coat in Division 2
var hot_wreck := ""
var flux_wreck := ""
var heat := 0 # the journey's own count of Hot Iron rolls in a row
var overheats := 0
var pulls := 0
var cracks := 0
var heat_sink_paid := 0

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
	_check(lab.content.id == "foundry_c45", "the C45 fixture League is loaded")
	_check(lab.run.rack[8].item_id == "pin.oak" and range(1, 11).filter(func(p): return p != 8).all(func(p): return lab.run.rack[p].item_id == "pin.wood"), "the kit racks Wood Pins with an Oak Pin at 8")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _fixture()
	await _mill_opener()
	await _slag_feature()
	await _blast_doors()
	await _house_opener()
	await _shrapnel_feature()
	await _gauge()
	_check(overheats > 0, "Hot Iron overheated %d time%s over the run" % [overheats, "" if overheats == 1 else "s"])
	_check(pulls > 0, "the Rivet pulled its pin down in %d frame%s" % [pulls, "" if pulls == 1 else "s"])
	_check(heat_sink_paid > 0, "a Heat Sink paid for a blast %d time%s" % [heat_sink_paid, "" if heat_sink_paid == 1 else "s"])
	print("J03C45 run: overheats=%d rivet_pulls=%d hairline_cracks=%d heat_sink_pays=%d" % [overheats, pulls, cracks, heat_sink_paid])
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C45_OK")
	quit(0 if failures.is_empty() else 1)

## The logged fixture step: the pool's Charms and modifications, as if bought.
func _fixture() -> void:
	var run = lab.run
	for id in CHARMS:
		_check(run.place(id, 0, "charm:new").is_empty(), "%s joins the Charms" % id)
	for p in PIN_MODS:
		_check(run.place(PIN_MODS[p], 0, "rack:%d" % p).is_empty(), "%s fits the pin at %d" % [PIN_MODS[p], p])
	var by_uid := func(a, b): return int(String(a).trim_prefix("card-")) < int(String(b).trim_prefix("card-"))
	var sparks: Array = run.cards.keys().filter(func(uid): return run.cards[uid].item_id == "ball.spark")
	var wrecks: Array = run.cards.keys().filter(func(uid): return run.cards[uid].item_id == "ball.wrecking")
	sparks.sort_custom(by_uid)
	wrecks.sort_custom(by_uid)
	_check(sparks.size() == 2 and wrecks.size() == 2, "the deck holds two Spark Balls and two Wrecking Balls")
	hot_spark = sparks[0]
	cored_spark = sparks[1]
	hot_wreck = wrecks[0]
	flux_wreck = wrecks[1]
	for pair in [[hot_spark, HOT_IRON], [cored_spark, "ball_mod.lead_core"], [hot_wreck, HOT_IRON], [flux_wreck, "ball_mod.flux_coat"]]:
		_check(run.place(pair[1], 0, "card:" + pair[0]).is_empty() and run.card_mod(pair[0]) == pair[1], "%s fits the %s card %s" % [pair[1], run.cards[pair[0]].item_id, pair[0]])
	_check(run.charms.map(func(c): return c.item_id) == CHARMS, "the Charms, in order: %s" % str(run.charms.map(func(c): return c.item_id)))
	lab.equipment.sync(run.deck_cards())
	for uid in run.cards: # every frame deals all four (a hand holds four)
		if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)
	lab._new_roll()
	lab._refresh_hand()
	for i in 3: await process_frame
	print("J03C45 fixture: Charms %s; pin modifications %s; ball modifications %s" % [str(CHARMS), str(PIN_MODS),
		str([hot_spark, cored_spark, hot_wreck, flux_wreck].map(func(uid): return "%s %s+%s" % [uid, run.cards[uid].item_id, run.card_mod(uid)]))])
	_check(is_equal_approx(float(lab.lane.pins[2].mass), Lane.PIN_MASS * 1.3) and is_equal_approx(float(lab.lane.pins[8].mass), Lane.PIN_MASS * 1.3) and is_equal_approx(float(lab.lane.pins[3].mass), Lane.PIN_MASS),
		"on the lane the Lead Weight's pin weighs 1.3 times as much as Wood, as the Oak Pin does; the Heat Sink's as Wood")
	_check([hot_spark, cored_spark, hot_wreck, flux_wreck].all(func(uid): return lab.card_hand.button_for(uid) != null), "the hand shows all four cards")
	await _capture("c45_hand")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture("c45_hand_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame

## Division 1's opener on the Rolling Mill: the Flux Coat hops the grooves; Lead Core.
func _mill_opener() -> void:
	await _aim()
	_check(lab.lane.lane_condition == Lane.ROLLING_MILL, "Division 1's opener plays the Rolling Mill")
	var frame := await _c45_frame([["", RIGHT_EDGE, 0.0], [flux_wreck, CLEANUP, 0.0]], "the Mill opener, House then Flux")
	_check(frame.lanes.size() == 2 and frame.lanes[0].rides and not frame.lanes[1].rides and bool(frame.lanes[1].rules.get("mill_hold", false)),
		"a straight House Ball rides the grooves; the Flux Coat's straight ball hops them (%s)" % str(frame.lanes))
	_check(frame.lanes.size() == 2 and is_equal_approx(float(frame.lanes[1].rules.get("spin_scale", 0.0)), 0.8), "the Flux Coat scales its ball's hook by 0.8 (%s)" % str(frame.lanes[-1].rules))
	await _capture("c45_mill")
	_check(not bool(frame.match_over), "the opener goes on to a second frame")
	await _focus_accept(lab.next_rack)
	var cored := await _c45_frame([[cored_spark, HOOK, HOOK_SPIN]], "the Mill opener, the lead-cored Spark Ball")
	var log: Dictionary = cored.reports[0].knockdown_log
	_check(cored.reports[0].roll_result.ball_id == "ball.spark" and is_equal_approx(float(log.get("mass", 1.0)), 1.2), "the lead-cored Spark Ball weighs 1.2 House Balls (%s)" % str(log.get("mass")))
	_check(is_equal_approx(float(cored.lanes[0].rules.get("spin_scale", 0.0)), 0.85) and is_equal_approx(float(cored.lanes[0].rules.get("mass_scale", 0.0)), 1.2), "Lead Core scales its hook by 0.85 (%s)" % str(cored.lanes[0].rules))
	await _c45_finish("the Mill opener", cored, [[cored_spark, HOOK, HOOK_SPIN]], _buy_rivet)

## The Rivet bought in the shop with real taps: its pin on the rack map, then the
## neighbour it is riveted to.
func _buy_rivet() -> void:
	var run = lab.run
	var slot := 0
	run.item("pin_mod.rivet").pool_weight = 1 # as W20-12 will stock it; back to 0 once bought
	lab.shop.offers[slot].item_id = "pin_mod.rivet"
	lab.shop.offers[slot].sold = false
	lab.shop.offers[slot].price = 4
	lab._refresh_shop()
	print("J03C45 fixture: the Rivet stocked for this shop (weight 1, as W20-12 will) and on offer %d at $4; $%d held" % [slot, run.money])
	var before: int = run.money
	await _focus_accept(lab.shop_panel.button_for_offer(slot))
	await process_frame
	var index: int = lab._choice.get("targets", []).find("rack:6")
	_check(lab.shop_panel.choice_sheet.visible and index >= 0, "the Rivet is offered for the 6-pin")
	if index < 0: return
	await _tap(lab.shop_panel.choice_button(index))
	await process_frame
	if lab._choice.get("kind", "") != "buy_link" and lab.shop_panel.choice_confirm.visible:
		await _tap(lab.shop_panel.choice_confirm)
		await process_frame
	_check(String(run.rack[6].mod).is_empty() and lab._choice.get("kind", "") == "buy_link" and lab.shop_panel.choice_prompt.text == "Rivet on the 6-pin · $4: Pick the neighbour to rivet it to",
		"the rack map asks for the neighbour before the Rivet is bought: %s" % lab.shop_panel.choice_prompt.text)
	var three: int = lab._choice.get("targets", []).find("rack:3")
	_check(three >= 0, "the 3-pin is among the 6-pin's neighbours (%s)" % str(lab._choice.get("targets", [])))
	if three < 0: return
	_check(lab.shop_panel.choice_detail.text == "Tap a neighbour to see the pair." and lab.shop_panel.choice_confirm.text == "Rivet", "the rack map offers the neighbours: %s / %s" % [lab.shop_panel.choice_detail.text, lab.shop_panel.choice_confirm.text])
	await _capture("c45_rivet_pick")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture("c45_rivet_pick_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame
	await _tap(lab.shop_panel.choice_button(three))
	await process_frame
	_check(lab.shop_panel.choice_detail.text == "Rivet holds the 3-pin to the 6-pin\nWhen either falls, the other falls too", "the pick says what the Rivet does: %s" % lab.shop_panel.choice_detail.text)
	if lab.shop_panel.choice_sheet.visible:
		await _tap(lab.shop_panel.choice_confirm)
		await process_frame
	_check(not lab.shop_panel.choice_sheet.visible and lab._choice.is_empty() and run.money == before - 4 and lab.shop_message == "Bought Rivet: It holds the 6-pin and the 3-pin together.",
		"the Rivet is bought for $4, the rack map closes and the shop says so: %s" % lab.shop_message)
	_check(run.rack[6].mod == "pin_mod.rivet" and int(run.mod_links.get(6, 0)) == 3 and run.loadout().get("pin_mod_links", {}) == {6: 3}, "the Rivet sits on the 6-pin, riveted to the 3-pin")
	run.item("pin_mod.rivet").pool_weight = 0

## Division 1's feature on the Slag Heap: the Flux Coat rolls over the lumps.
func _slag_feature() -> void:
	await _aim()
	_check(lab.lane.lane_condition == Lane.SLAG_HEAP, "Division 1's feature plays the Slag Heap")
	var lumps: Array = lab.lane.slag
	var on_strike: bool = lumps.any(func(l): return absf(float(l.x) - STRIKE[0] * Lane.LANE_HALF_WIDTH) <= Lane.SLAG_RADIUS)
	var on_centre: bool = lumps.any(func(l): return absf(float(l.x)) <= Lane.SLAG_RADIUS)
	_check(on_strike and on_centre, "this match's lumps lie on both straight lines thrown here (%s)" % str(lumps))
	var frame := await _c45_frame([["", STRIKE, 0.0], [flux_wreck, CLEANUP, 0.0]], "the Slag feature, House then Flux")
	_check(not frame.lanes[0].slag.is_empty(), "the House Ball meets a lump on its line (%s)" % str(frame.lanes[0].slag))
	_check(frame.lanes.size() == 2 and frame.lanes[1].slag.is_empty() and bool(frame.lanes[1].rules.get("slag_hold", false)),
		"the Flux Coat's ball rolls over the lumps on its line (%s)" % str(frame.lanes.map(func(l): return l.slag)))
	await _capture("c45_slag")
	await _c45_finish("the Slag feature", frame, [[cored_spark, HOOK, HOOK_SPIN]])

## Foreman Kole (Blast Doors): only the ball's own hits add Value; the Wrecking Ball's do.
func _blast_doors() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Foreman Kole's introduction", ROLL_FRAMES)
	_check(lab.hud.intro_body.text.contains("Blast Doors"), "Foreman Kole's introduction names Blast Doors")
	await _begin("Foreman Kole")
	_check(lab.division.rules() == ["boss_rule.blast_doors"] and lab.lane.lane_condition == Lane.SLAG_HEAP, "Foreman Kole: Blast Doors on the Slag Heap")
	var frame := await _c45_frame([[hot_wreck, HOOK, HOOK_SPIN]], "Foreman Kole, the Wrecking Ball")
	var report: Dictionary = frame.reports[0]
	var own: Array = Builder.knockdown_order(report.knockdown_log, report.roll_result.fallen_positions, true)
	var per_hit: Array = _events(frame.result, "roll:1").filter(func(e): return e.get("op", "") == "add_value" and e.get("per", "") == "direct")
	print("J03C45 Kole own=%s fallen=%s per_hit=%s" % [str(own), str(report.roll_result.fallen_positions), str(per_hit)])
	_check(not own.is_empty() and per_hit.size() == 1 and int(per_hit[0].count) == own.size() and float(per_hit[0].amount) == 20.0 * own.size(),
		"under Blast Doors the Wrecking Ball's %d own hits pay +20 Value each" % own.size())
	await _capture("c45_kole")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture("c45_kole_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame
	await _c45_finish("Foreman Kole", frame, [[hot_wreck, HOOK, HOOK_SPIN]])

## Division 2's opener: blasts pay Blast Radius and the Heat Sinks; Hot Iron overheats.
func _house_opener() -> void:
	await _aim()
	_check(lab.lane.lane_condition in ["lane.house", "lane_condition.house_oil"], "Division 2's opener plays House Oil")
	# The second logged fixture step: the Shrapnel Coat replaces the Spark Ball's Lead Core
	# (a modified card takes no other modification, so the Lead Core comes off first).
	lab.run.cards[cored_spark].mod = ""
	lab.run.cards[cored_spark].mod_paid = 0
	_check(lab.run.place("ball_mod.shrapnel_coat", 0, "card:" + cored_spark).is_empty() and lab.run.card_mod(cored_spark) == "ball_mod.shrapnel_coat", "the Shrapnel Coat coats the Spark Ball %s instead of Lead Core" % cored_spark)
	lab._refresh_hand()
	for i in 3: await process_frame
	print("J03C45 fixture: the Shrapnel Coat on the Spark Ball %s instead of Lead Core" % cored_spark)
	var first := await _c45_frame([[hot_spark, RIGHT_EDGE, 0.0], [hot_wreck, CLEANUP, 0.0]], "the House opener, Spark then Wrecking")
	var spark: Dictionary = first.reports[0]
	_check(spark.roll_result.ball_id == "ball.spark" and spark.knockdown_log.get("blasts", []).any(func(b): return String(b.get("kind", "")) == "contact"),
		"the Spark Ball bursts at the first pin it meets (%s)" % str(spark.knockdown_log.get("blasts", [])))
	_check(not first.blasted.is_empty(), "the blast fells %s" % str(first.blasted))
	await _capture("c45_blasts")
	_check(not bool(first.match_over), "the opener goes on to a second frame")
	await _focus_accept(lab.next_rack)
	var second := await _c45_frame([[hot_spark, RIGHT_EDGE, 0.0], [hot_wreck, CLEANUP, 0.0]], "the House opener, Spark then Wrecking again")
	_check(overheats == 1 and second.reports.size() == 2, "the fourth Hot Iron roll in a row, the second frame's second, overheats")
	await _c45_finish("the House opener", second, [[hot_spark, HOOK, HOOK_SPIN]])

## Division 2's feature: the Shrapnel Coat blasts beside the gutter.
func _shrapnel_feature() -> void:
	var frame := await _c45_frame([[cored_spark, GUTTER, 0.0], [flux_wreck, CLEANUP, 0.0]], "the feature, a Shrapnel gutter ball")
	var gutter: Dictionary = frame.reports[0]
	var log: Dictionary = gutter.knockdown_log
	var burst: Array = Builder.blasted(log, gutter.roll_result.fallen_positions)
	print("J03C45 Shrapnel gutter=%s blasts=%s blasted=%s" % [str(log.gutter), str(log.get("blasts", [])), str(burst)])
	_check(bool(log.gutter) and log.get("blasts", []).any(func(b): return String(b.get("kind", "")) == "gutter") and not burst.is_empty(),
		"the coated Spark drops into the gutter and blasts beside it, felling %s" % str(burst))
	_check(not _events(frame.result, "roll:1").any(func(e): return e.get("op", "") == "lose_mult"), "in the gutter, the Shrapnel Coat costs no Mult")
	await _capture("c45_shrapnel")
	_check(not bool(frame.match_over), "the feature goes on to a second frame")
	await _focus_accept(lab.next_rack)
	var clean := await _c45_frame([["", SOFT_EDGE, 0.0], ["", GUTTER, 0.0]], "the feature, a soft House ball onto pin 10")
	_check(not clean.reports[0].roll_result.fallen_positions.is_empty() and _sum(clean.result, "charm:3", "add_mult") == 3.0,
		"every pin down is the ball's own hit (%s), so Clean Hit pays +3 Mult" % str(clean.reports[0].roll_result.fallen_positions))
	await _c45_finish("the feature", clean, [[hot_spark, HOOK, HOOK_SPIN]])

## Gauge: a small House frame, the Rivet's pin pulled down, floored to the needle.
func _gauge() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Gauge's introduction", ROLL_FRAMES)
	_check(lab.hud.intro_body.text.contains("Pressure Gauge"), "Gauge's introduction names Pressure Gauge")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim" and lab.status.text.contains("Pressure Gauge"), "Gauge's match ready, its status written")
	var target: int = lab.division.target()
	var needle := RivalRules.needle(lab.division.rules(), target)
	_check(not lab.run.floor_used, "the Safety Valve is ready: a new match")
	var small := await _c45_frame([["", RIGHT_EDGE, 0.0], ["", GUTTER, 0.0]], "Gauge, a small House frame")
	var floor_lines: Array = small.lines.filter(func(l): return l.begins_with("Safety Valve: Banks "))
	print("J03C45 valve: target=%d needle=%d score=%d banked=%d floored=%s lines=%s" % [target, needle, int(small.result.score), small.banked, str(small.result.get("floored")), str(floor_lines)])
	var floored := floori(target / 2.0) # W20-14: half the target; a fifth, the needle itself, before it
	_check(bool(small.result.get("floored", false)) and int(small.result.score) == floored and small.banked == floored and floored > needle and lab.run.floor_used,
		"the Safety Valve floors the frame to half of %d (%d), which clears the needle at %d" % [target, int(small.result.score), needle])
	_check(floor_lines.size() == 1 and floor_lines[0].contains("half of the target %d" % target) and small.lines.has("Pressure Gauge: %d cleared the needle at %d" % [floored, needle]),
		"the log names the Safety Valve's floor, and Pressure Gauge judges the raised score: %s" % str(floor_lines))
	await _capture("c45_valve")
	var last := small
	while not bool(last.match_over):
		await _focus_accept(lab.next_rack)
		last = await _c45_frame([[hot_spark, HOOK, HOOK_SPIN]], "Gauge frame")
	_check(lab.division.outcome != "lost", "Gauge is beaten")

## Taps a hand card to arm it ("" disarms: the House Ball).
func _arm_uid(uid: String) -> bool:
	if uid.is_empty():
		if not lab.armed_ball.is_empty():
			await _tap(lab.card_hand.button_for(lab.armed_ball))
		return lab.armed_ball.is_empty()
	if lab.armed_ball != uid:
		var button: Button = lab.card_hand.button_for(uid)
		if button == null:
			return false
		await _tap(button)
	return lab.armed_ball == uid and lab.armed_ball_id() == lab.run.cards[uid].item_id

## Plays frames from `plan` until the match is over, then through the shop (doing
## `in_shop` there first).
func _c45_finish(label: String, last: Dictionary, plan: Array, in_shop := Callable()) -> void:
	while not bool(last.match_over):
		await _focus_accept(lab.next_rack)
		last = await _c45_frame(plan, label + " frame")
	_check(lab.division.outcome != "lost", "%s is won" % label)
	await _focus_accept(lab.next_rack)
	if lab.state == "shop":
		if in_shop.is_valid():
			await in_shop.call()
		await _leave_shop()
	else:
		_check(not in_shop.is_valid(), "%s: its shop opens" % label)

## One frame: each roll [card uid ("" the House Ball), shot, spin], armed by a tap (the
## House Ball's CLEANUP for a second roll none is given for). The bank is checked against
## an independent resolution with the rules' loadout and context and each roll's ball
## modification, taken before the frame; then each pool item against the frame's rolls.
func _c45_frame(plan: Array, label: String) -> Dictionary:
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var rack: Dictionary = lab.run.rack.duplicate(true)
	var links: Dictionary = lab.run.mod_links.duplicate()
	var drawn := Inventory.create(lab.content.catalogue, WOOD10, [], 0)
	drawn.effects_state = lab.run.effects_state
	var before: int = lab.history.size()
	var extras := {}
	var growth := {}
	var lanes: Array = []
	for i in 2:
		if i > 0:
			await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
			if lab.state == "scoring":
				break
		var step: Array = plan[i] if i < plan.size() else ["", CLEANUP, 0.0]
		await _aim()
		var uid: String = step[0]
		_check(await _arm_uid(uid), "%s, roll %d: %s armed by a tap" % [label, i + 1, "the House Ball" if uid.is_empty() else uid])
		if not uid.is_empty():
			if not lab.run.card_mod(uid).is_empty(): extras[i + 1] = [lab.run.card_mod(uid)]
			if int(lab.run.cards[uid].get("growth", 0)) > 0: growth[i + 1] = int(lab.run.cards[uid].growth)
		var report: Dictionary = await _throw(step[1], step[2])
		lanes.append({"rides": bool(lab.lane.get("_rides")), "rules": lab.lane.rules.duplicate(), "slag": report.get("slag_hits", [])})
		var wanted: Dictionary = RivalRules.lane_rules(rules)
		_check(wanted.keys().all(func(k): return lab.lane.rules.get(k) == wanted[k]), "%s, roll %d: the lane carries the rules in force (%s)" % [label, i + 1, str(lab.lane.rules)])
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	if not growth.is_empty():
		loadout["roll_growth"] = growth
	var built := Builder.build(loadout, lab.content.catalogue, reports, extras, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(st): return String(st.text))
	print("J03C45 %s: category=%s score=%d banked=%d expected=%d value=%s mult=%s balls=%s mods=%s fallen=%s blasted=%s riveted=%s lanes=%s" % [label, scored.result.category, int(scored.result.score), scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), str(reports.map(func(r): return r.roll_result.ball_id)), str(extras),
		str(reports.map(func(r): return r.roll_result.fallen_positions)), str(built.frame.rolls.map(func(r): return r.get("blasted", [])) if built.ok else []),
		str(built.frame.rolls.map(func(r): return r.get("riveted", [])) if built.ok else []), str(lanes.map(func(l): return [l.rides, l.slag]))])
	for l in lines: print("J03C45   " + l)
	_check(built.ok and scored.banked == banked and int(scored.result.score) == int(expected.score), "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	if built.ok:
		_pool_checks(label, scored.result, expected, built.frame, reports, rack, links, extras, drawn, lines, "boss_rule.blast_doors" in rules)
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines, "lanes": lanes,
		"blasted": _blasted(built.frame) if built.ok else []}

## Each pool item against the frame's rolls (the lab's result; the frame built independently).
func _pool_checks(label: String, result: Dictionary, expected: Dictionary, frame: Dictionary, reports: Array, rack: Dictionary, links: Dictionary, extras: Dictionary, drawn, lines: Array, doors: bool) -> void:
	var down := {}
	var physical := {}
	for roll in frame.rolls:
		for p in roll.fallen_positions: down[int(p)] = true
	for r in reports:
		for p in r.roll_result.fallen_positions: physical[int(p)] = true
	var blasted: Array = _blasted(frame)
	var all_direct: bool = frame.rolls.all(func(r): return r.fallen_positions.all(func(p): return int(p) in r.get("direct", [])))
	var shares := _shares(frame)
	var direct := {}
	for roll in frame.rolls:
		for p in roll.get("direct", []): direct[int(p)] = true
	# Lead Weight (+15 Value when its pin falls), Hairline Crack (+25, and a draw to crack
	# it) and Heat Sink (+20, only when a blast or a pin it set falling fells its pin): the
	# Wrecking Ball's toppled pins keep half (rounded down); Blast Doors' are left to the bank.
	for p in [2, 3, 4, 5, 7]:
		var full: float = {"pin_mod.lead_weight": 15.0, "pin_mod.hairline_crack": 25.0, "pin_mod.heat_sink": 20.0}.get(String(rack[p].mod), 0.0)
		if full == 0.0 or (doors and down.has(p) and not direct.has(p)):
			continue
		var pays: bool = (p in blasted) if String(rack[p].mod) == "pin_mod.heat_sink" else down.has(p)
		var want: float = floorf(full * int(shares.get(p, 100)) / 100.0) if pays else 0.0
		var paid: float = _sum(result, "pin:%d" % p, "add_value", func(e): return float(e.get("toppled_from", e.amount)) == full)
		_check(paid == want, "%s: %s at %d pays %s, %s (fell: %s, blasted: %s, kept share: %d%%)" % [label, rack[p].mod, p, paid, want, down.has(p), p in blasted, int(shares.get(p, 100))])
		if paid > 0.0 and String(rack[p].mod) == "pin_mod.heat_sink": heat_sink_paid += 1
	# The Rivet at 6, linked to 3: when exactly one of them fell, the other falls too.
	if String(rack[6].mod) == "pin_mod.rivet" and int(links.get(6, 0)) == 3 and physical.has(3) != physical.has(6):
		var other := 3 if physical.has(6) else 6
		_check(other in frame.rolls[-1].get("riveted", []) and down.has(other) and lines.has("Rivet: Pin %d falls too, held to a pin that fell" % other),
			"%s: the Rivet pulls pin %d down with its partner, and the log says so" % [label, other])
		pulls += 1
	# Blast Radius: +30 Value per pin a blast knocked down.
	var radius: float = _sum(result, "charm:1", "add_value")
	_check(radius == 30.0 * blasted.size(), "%s: Blast Radius pays %s for %d blasted pins" % [label, radius, blasted.size()])
	# Dead Weight: +2 Mult per heavy pin on the rack (the Oak Pin and Lead Weight's), -1 per light one.
	var heavy: int = [2, 8].filter(func(p): return rack[p].item_id == "pin.oak" or String(rack[p].mod) == "pin_mod.lead_weight").size()
	var dead: float = _sum(result, "charm:2", "add_mult") - _sum(result, "charm:2", "lose_mult")
	_check(dead == 2.0 * heavy, "%s: Dead Weight nets %s Mult for %d heavy pins" % [label, dead, heavy])
	# Clean Hit: +3 Mult when every fallen pin was the ball's own hit.
	var clean: float = _sum(result, "charm:3", "add_mult")
	_check(clean == (3.0 if all_direct and not down.is_empty() else 0.0), "%s: Clean Hit pays %s (all the ball's own: %s)" % [label, clean, all_direct])
	# The Safety Valve: -1 Mult every frame.
	_check(_sum(result, "charm:4", "lose_mult") == 1.0, "%s: the Safety Valve costs 1 Mult" % label)
	# Hot Iron: +4 Mult per roll in a row with it; the fourth overheats for nothing.
	for roll in frame.rolls:
		var index := int(roll.roll_index)
		var hot: bool = HOT_IRON in extras.get(index, [])
		var mult: float = _sum(result, "roll:%d" % index, "add_mult", func(e): return e.get("per", "") == "heat")
		if not hot:
			heat = 0
			_check(mult == 0.0, "%s, roll %d: no Hot Iron, no heat" % [label, index])
			continue
		heat += 1
		var over: bool = heat >= HEAT_LIMIT
		_check(int(roll.get("heat", 0)) == heat and bool(roll.get("overheat", false)) == over and mult == (0.0 if over else 4.0 * heat),
			"%s, roll %d: Hot Iron at heat %d%s pays %s Mult" % [label, index, heat, " (overheated)" if over else "", mult])
		if over:
			overheats += 1
			heat = 0
	_check(lab.run.heat == heat, "%s: the run's heat follows the rolls (%d vs %d)" % [label, lab.run.heat, heat])
	# The Wrecking Ball: +20 Value per pin it hits itself, at 1.6 House Balls; Lead Core
	# weighs its ball 1.2 times more.
	for r in reports:
		var index := int(r.roll_result.roll_index)
		var wrecking: bool = r.roll_result.ball_id == "ball.wrecking"
		var mass: float = (1.6 if wrecking else 1.0) * (1.2 if "ball_mod.lead_core" in extras.get(index, []) else 1.0)
		_check(is_equal_approx(float(r.knockdown_log.get("mass", 1.0)), mass), "%s, roll %d: the %s weighs %s House Balls (%s)" % [label, index, r.roll_result.ball_id, mass, str(r.knockdown_log.get("mass"))])
		if not wrecking:
			continue
		var own: Array = Builder.knockdown_order(r.knockdown_log, r.roll_result.fallen_positions, true)
		var hits: Array = _events(result, "roll:%d" % index).filter(func(e): return e.get("op", "") == "add_value" and e.get("per", "") == "direct")
		var paid: float = 0.0 if hits.is_empty() else float(hits[0].amount)
		_check(paid == 20.0 * own.size(), "%s, roll %d: the Wrecking Ball pays %s for its %d own hits" % [label, index, paid, own.size()])
	# Every crack draw, in the resolver's order, checked against an independent draw.
	var expected_cracks: Array = []
	for e in expected.get("future_effects", []):
		if e.get("op", "") != "crack":
			continue
		var p := int(String(e.source).get_slice(":", 1))
		if rack.has(p) and not lab.run.uncrackable(String(rack[p].item_id)) and drawn._draw_effect(100) < int(e.amount):
			expected_cracks.append(p)
	var now: Array = lab.run.transformed.map(func(t): return int(t.position))
	_check(now == expected_cracks and lab.run.effects_state == drawn.effects_state, "%s: Hairline Crack draws once for each of its fallen pins: cracks %s, independently %s" % [label, str(now), str(expected_cracks)])
	for p in now:
		var named: String = lab._names.get(rack[p].item_id, rack[p].item_id)
		var line := ("%s at %d cracked: Hairline Crack is lost." % [named, p]) if rack[p].item_id == "pin.wood" else ("%s at %d cracked: Now a Wood Pin, and Hairline Crack is lost." % [named, p])
		_check(lab.run.rack[p].item_id == "pin.wood" and String(lab.run.rack[p].mod).is_empty() and lines.has(line), "%s: the pin at %d cracked and lost its Hairline Crack, and the log says so (%s)" % [label, p, line])
		cracks += 1

## The share of its Value (percent) each pin keeps that a toppled_value roll toppled.
static func _shares(frame: Dictionary) -> Dictionary:
	var out := {}
	for roll in frame.rolls:
		var share := 100
		for e in roll.get("effects", []):
			if e.get("op", "") == "toppled_value" and e.get("trigger", "") == "ball":
				share = mini(share, int(e.amount))
		if share >= 100 or not roll.has("direct"):
			continue
		var own: Array = roll.direct.map(func(d): return int(d))
		for p in roll.fallen_positions:
			if int(p) not in own: out[int(p)] = share
	return out

## The pins blasts felled in a built frame, over its rolls.
static func _blasted(frame: Dictionary) -> Array:
	var out: Array = []
	for roll in frame.rolls:
		for p in roll.get("blasted", []):
			if int(p) not in out: out.append(int(p))
	return out

## The total amount of a source's events of one op (that pass `keep`).
static func _sum(result: Dictionary, source: String, op: String, keep: Callable = func(_e): return true) -> float:
	var total := 0.0
	for e in _events(result, source):
		if e.get("op", "") == op and keep.call(e):
			total += float(e.get("amount", 0.0))
	return total

## A result's events from one source ("" for all).
static func _events(result: Dictionary, source: String) -> Array:
	return result.get("events", []).filter(func(e): return source.is_empty() or String(e.get("source", "")) == source)

func _capture(label: String) -> void:
	print("J03C45 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
