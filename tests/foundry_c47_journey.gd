extends "res://tests/foundry_c41_journey.gd"
## J03C47 (E18-C47, W20-10, DC-FO4): Foundry's nine mastery items and its three goals'
## metrics in the real game, on the C47 fixture League (--content=foundry_c47). Its kit
## racks Wood Pins with Oak Pins at 1 and 3 and Fuse Pins at 4 and 7, and deals two
## Cannonballs, a Spark Ball and a Gold Ball (0.85 of the House Ball's mass). The nine
## are offered only from W20-12 (shop weight 0 before it), and the goals are bound then,
## so logged fixture steps fit the Charms, as if bought: Momentum, Heavy Duty, Chain
## Reaction, Powder Room and Overtime Shift. Then real input, card taps and throws, on
## House Oil:
##   opener, frame 1: the Spark Ball bursts at the first pin it meets; a blast that fells
##            three pins sets off Chain Reaction's; the blasts fill Powder Room's store;
##   opener, frame 2: the light Gold Ball costs Momentum's −20 Value; no pin blasts, so the
##            store loses one; Overtime Shift costs 1 Mult outside a boss match;
##   opener, frame 3: a Cannonball strike: ×1.5 Mult, Momentum's +400 for its mass of 2,
##            Heavy Duty's +15 for each Oak Pin it takes itself, and a Fuse Pin bursts as
##            it falls;
##   feature: Cannonball strikes win it;
##   a second logged step puts Redline and Pressure Cooker in Heavy Duty's and Chain
##            Reaction's slots;
##   Gauge (Pressure Gauge): a Cannonball strike banks at least half the target (Overtime
##            Shift +2); the next earns Redline's ×1.5 and Pressure Cooker's +1, and wins.
## In every frame: the bank equals an independent resolution (the run's blast store in
## its loadout); the blast store, each item's payment and the Fuse Pins' and Chain
## Reaction's blasts are checked against the frame's rolls; and the Career's tally counts
## heavy_strikes, blast_pins and pressure_frames exactly as the frame's facts say. Run
## with --fixed-fps 60.
const LANDSCAPE := Vector2i(800, 450)
const FIRST := ["charm.momentum", "charm.heavy_duty", "charm.chain_reaction", "charm.powder_room", "charm.overtime_shift"]
const SWAP := {1: "charm.redline", 2: "charm.pressure_cooker"} # Heavy Duty's and Chain Reaction's slots, for Gauge
const METRICS := ["heavy_strikes", "blast_pins", "pressure_frames"]
const FUSES := [4, 7]
const OAKS := [1, 3]
const GAUGE := "boss_rule.pressure_gauge"
const POWDER_MAX := 10

var cannons: Array = []
var spark := ""
var gold := ""
var counted := {"heavy_strikes": 0, "blast_pins": 0, "pressure_frames": 0} # the frames' facts, summed
var paid := {} # what paid (or blasted) in a checked frame
var powder_fell := 0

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
	_check(lab.content.id == "foundry_c47", "the C47 fixture League is loaded")
	_check(OAKS.all(func(p): return lab.run.rack[p].item_id == "pin.oak") and FUSES.all(func(p): return lab.run.rack[p].item_id == "pin.fuse")
		and range(1, 11).filter(func(p): return p not in OAKS and p not in FUSES).all(func(p): return lab.run.rack[p].item_id == "pin.wood"), "the kit racks Oak Pins at 1 and 3 and Fuse Pins at 4 and 7")
	_check(not lab.division.practice and lab.run.powder == 0, "a counted run (not practice), its blast store empty")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _fixture()
	await _opener()
	await _feature()
	await _gauge()
	_check(METRICS.all(func(m): return int(counted[m]) > 0), "every metric counted in the real game: %s" % str(counted))
	_check(int(counted.pressure_frames) == 2, "two frames under Pressure Gauge banked half its target (%d)" % int(counted.pressure_frames))
	_check(powder_fell > 0, "a frame without a blast took one from the store (%d time%s)" % [powder_fell, "" if powder_fell == 1 else "s"])
	for name in ["Cannonball", "Fuse Pin", "Momentum", "Momentum's loss", "Heavy Duty", "Chain Reaction", "Powder Room", "Redline", "Pressure Cooker", "Overtime Shift", "Overtime Shift's cost"]:
		_check(paid.has(name), "%s played its part in a checked frame" % name)
	print("J03C47 run: counted=%s paid=%s powder_fell=%d" % [str(counted), str(paid.keys()), powder_fell])
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C47_OK")
	quit(0 if failures.is_empty() else 1)

## The logged fixture step: the five Charms, as if bought; every card in the hand.
func _fixture() -> void:
	var run = lab.run
	var items: Array = lab.content.catalogue.items.filter(func(i): return i.id in FIRST + SWAP.values() + ["ball.cannonball", "pin.fuse"])
	_check(items.size() == 9 and items.all(func(i): return i.unlock.kind == "mastery"), "the fixture's catalogue has the nine, each behind its goal since W20-12, so a fresh Career's shop does not offer them")
	for id in FIRST:
		_check(run.place(id, 0, "charm:new").is_empty(), "%s joins the Charms" % id)
	_check(run.charms.map(func(c): return c.item_id) == FIRST, "the Charms, in order: %s" % str(run.charms.map(func(c): return c.item_id)))
	var by_uid := func(a, b): return int(String(a).trim_prefix("card-")) < int(String(b).trim_prefix("card-"))
	var uids: Array = run.cards.keys()
	uids.sort_custom(by_uid)
	cannons = uids.filter(func(uid): return run.cards[uid].item_id == "ball.cannonball")
	var sparks: Array = uids.filter(func(uid): return run.cards[uid].item_id == "ball.spark")
	var golds: Array = uids.filter(func(uid): return run.cards[uid].item_id == "ball.gold")
	_check(cannons.size() == 2 and sparks.size() == 1 and golds.size() == 1, "the deck holds two Cannonballs, a Spark Ball and a Gold Ball")
	spark = sparks[0] if not sparks.is_empty() else ""
	gold = golds[0] if not golds.is_empty() else ""
	lab.equipment.sync(run.deck_cards())
	for uid in run.cards: # every frame deals all four (a hand holds four)
		if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)
	lab._new_roll()
	lab._refresh_hand()
	for i in 3: await process_frame
	print("J03C47 fixture: Charms %s; cards %s" % [str(FIRST), str(uids.map(func(uid): return "%s %s" % [uid, run.cards[uid].item_id]))])
	_check(uids.all(func(uid): return lab.card_hand.button_for(uid) != null), "the hand shows all four cards")
	await _capture("c47_hand")
	await _landscape("c47_hand_landscape")

func _opener() -> void:
	await _aim()
	_check(lab.lane.lane_condition in ["lane.house", "lane_condition.house_oil"] and String(lab.division.current().kind) == "opener", "the opener plays House Oil")
	var first := await _c47_frame([[spark, STRIKE, 0.0]], "the opener, the Spark Ball")
	_check(first.reports[0].knockdown_log.get("blasts", []).any(func(b): return String(b.kind) == "contact"), "the Spark Ball bursts at the first pin it meets (%s)" % str(first.reports[0].knockdown_log.get("blasts", [])))
	_check(lab.run.powder > 0, "its blasts fill the store (%d)" % lab.run.powder)
	await _capture("c47_chain")
	_check(not bool(first.match_over), "the opener goes on to a second frame")
	await _focus_accept(lab.next_rack)
	var stored: int = lab.run.powder
	var light := await _c47_frame([[gold, RIGHT_EDGE, 0.0], ["", GUTTER, 0.0]], "the opener, the light Gold Ball")
	_check(light.blasts == 0 and lab.run.powder == stored - 1, "no pin blasts, so the store loses one (%d to %d)" % [stored, lab.run.powder])
	_check(is_equal_approx(float(light.reports[0].knockdown_log.get("mass", 1.0)), 0.85), "the Gold Ball weighs 0.85 House Balls (%s)" % str(light.reports[0].knockdown_log.get("mass")))
	await _capture("c47_light")
	_check(not bool(light.match_over), "the opener goes on to a third frame")
	await _focus_accept(lab.next_rack)
	var heavy := await _c47_frame([[cannons[0], STRIKE, 0.0]], "the opener, a Cannonball")
	_check(String(heavy.result.category) == "strike" and is_equal_approx(float(heavy.reports[0].knockdown_log.get("mass", 1.0)), 2.0), "the Cannonball strikes, weighing two House Balls (%s)" % str(heavy.reports[0].knockdown_log.get("mass")))
	await _capture("c47_cannonball")
	await _landscape("c47_cannonball_landscape")
	await _c47_finish("the opener", heavy, [[cannons[1], STRIKE, 0.0]])

func _feature() -> void:
	await _aim()
	_check(String(lab.division.current().kind) == "feature", "the feature")
	var frame := await _c47_frame([[cannons[1], STRIKE, 0.0]], "the feature, a Cannonball")
	await _c47_finish("the feature", frame, [[cannons[0], STRIKE, 0.0]])

func _gauge() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Gauge's introduction", ROLL_FRAMES)
	_check(lab.hud.intro_body.text.contains("Pressure Gauge"), "Gauge's introduction names Pressure Gauge")
	# The second logged fixture step: Redline and Pressure Cooker for Gauge.
	for slot in SWAP:
		lab.run.charms[slot] = Inventory._entry(SWAP[slot], 8)
	print("J03C47 fixture: Redline and Pressure Cooker take Heavy Duty's and Chain Reaction's slots for Gauge: %s" % str(lab.run.charms.map(func(c): return c.item_id)))
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim" and lab.status.text.contains("Pressure Gauge"), "Gauge's match ready, its status written")
	lab._refresh_hand()
	var target: int = lab.division.target()
	_check(lab.division.rules() == [GAUGE] and String(lab.division.current().kind) == "boss", "Gauge plays Pressure Gauge, a boss match (target %d)" % target)
	var first := await _c47_frame([[cannons[0], STRIKE, 0.0]], "Gauge, a Cannonball")
	_check(first.banked * 2 >= target and not bool(first.match_over), "a Cannonball strike banks at least half the target (%d of %d), and the match goes on" % [first.banked, target])
	await _focus_accept(lab.next_rack)
	var second := await _c47_frame([[cannons[1], STRIKE, 0.0]], "Gauge, a Cannonball after a big frame")
	_check(_events(second.result, "charm:2").any(func(e): return e.get("op", "") == "multiply_mult" and float(e.amount) == 1.5), "Redline's ×1.5 after a frame that banked half the target")
	await _capture("c47_redline")
	await _landscape("c47_redline_landscape")
	var last := second
	while not bool(last.match_over):
		await _focus_accept(lab.next_rack)
		last = await _c47_frame([[cannons[0], STRIKE, 0.0]], "Gauge frame")
	_check(lab.division.outcome != "lost", "Gauge is beaten")

## Plays frames from `plan` until the match is over, then leaves its shop.
func _c47_finish(label: String, last: Dictionary, plan: Array) -> void:
	while not bool(last.match_over):
		await _focus_accept(lab.next_rack)
		last = await _c47_frame(plan, label + " frame")
	_check(lab.division.outcome != "lost", "%s is won" % label)
	await _focus_accept(lab.next_rack)
	if lab.state == "shop":
		await _leave_shop()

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

## One frame: each roll [card uid ("" the House Ball), shot, spin], armed by a tap (the
## House Ball's CLEANUP for a second roll none is given for). The bank is checked against
## an independent resolution with the rules' loadout (the blast store in it) and context,
## taken before the frame; then the mastery items and the Career's tally.
func _c47_frame(plan: Array, label: String) -> Dictionary:
	var rules: Array = lab.active_rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var powder: int = lab.run.powder
	var tally: Dictionary = lab.career.get("tally", {}).get("counts", {}).duplicate()
	var before: int = lab.history.size()
	for i in 2:
		if i > 0:
			await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
			if lab.state == "scoring":
				break
		var step: Array = plan[i] if i < plan.size() else ["", CLEANUP, 0.0]
		await _aim()
		var uid: String = step[0]
		_check(await _arm_uid(uid), "%s, roll %d: %s armed by a tap" % [label, i + 1, "the House Ball" if uid.is_empty() else uid])
		await _throw(step[1], step[2])
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var built := Builder.build(loadout, lab.content.catalogue, reports, {}, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(st): return String(st.text))
	var blasts: int = reports.reduce(func(a, r): return a + Array(r.knockdown_log.get("blasts", [])).size(), 0)
	print("J03C47 %s: category=%s score=%d banked=%d expected=%d value=%s mult=%s balls=%s mass=%s fallen=%s blasts=%s powder=%d->%d charms=%s" % [label, scored.result.category, int(scored.result.score), scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), str(reports.map(func(r): return r.roll_result.ball_id)), str(reports.map(func(r): return r.knockdown_log.get("mass", 1.0))),
		str(reports.map(func(r): return r.roll_result.fallen_positions)), str(reports.map(func(r): return r.knockdown_log.get("blasts", []).map(func(b): return [b.kind, b.source_position, b.moved]))),
		powder, lab.run.powder, str(loadout.charms)])
	for l in lines: print("J03C47   " + l)
	_check(built.ok and scored.banked == banked and int(scored.result.score) == int(expected.score), "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	if built.ok:
		_mastery_checks(label, scored.result, built.frame, reports, loadout.charms, context, powder, blasts, tally, int(scored.banked), rules)
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines, "blasts": blasts}

## Each mastery item, the blast store and the Career's tally against the frame's rolls
## (the lab's result; the frame built independently).
func _mastery_checks(label: String, result: Dictionary, frame: Dictionary, reports: Array, charms: Array, context: Dictionary, powder: int, blasts: int, tally: Dictionary, banked: int, rules: Array) -> void:
	var slot := func(id: String) -> String: return "charm:%d" % (charms.find(id) + 1)
	var held := func(id: String) -> bool: return id in charms
	var strike: bool = String(result.category) == "strike"
	var mass := float(reports[0].knockdown_log.get("mass", 1.0))
	# The blast store: +1 a blast, at most 10; a frame without one takes one away.
	var store: int = mini(powder + blasts, POWDER_MAX) if blasts > 0 else maxi(powder - 1, 0)
	_check(lab.run.powder == store, "%s: the store holds %d (%d before, %d blasts)" % [label, lab.run.powder, powder, blasts])
	if blasts == 0 and powder > 0: powder_fell += 1
	if held.call("charm.powder_room"):
		var room: Array = _events(result, slot.call("charm.powder_room")).filter(func(e): return e.get("per", "") == "powder")
		_check(room.size() == (1 if store > 0 else 0) and (store == 0 or (int(room[0].count) == store and float(room[0].amount) == float(store))), "%s: Powder Room +%d Mult, the store after the frame (%s)" % [label, store, str(room)])
		if store > 0: paid["Powder Room"] = true
	# The Cannonball: ×1.5 Mult on its strike.
	var cannon: bool = reports[0].roll_result.ball_id == "ball.cannonball"
	var times: Array = _events(result, "roll:1").filter(func(e): return e.get("op", "") == "multiply_mult" and float(e.amount) == 1.5)
	_check(times.size() == (1 if cannon and strike else 0), "%s: the Cannonball's ×1.5 on its strike only (%d)" % [label, times.size()])
	if cannon:
		_check(is_equal_approx(mass, 2.0), "%s: the Cannonball's roll weighs 2.0 (%s)" % [label, str(mass)])
		if strike: paid["Cannonball"] = true
	# Momentum: +40 a whole tenth above standard, −20 a whole tenth below, Value never below 0.
	if held.call("charm.momentum"):
		var above: int = floori((mass - 1.0) * 10.0 + 1e-6) if mass > 1.0 + 1e-6 else 0
		var below: int = floori((1.0 - mass) * 10.0 + 1e-6) if mass < 1.0 - 1e-6 else 0
		var gain: Array = _events(result, slot.call("charm.momentum")).filter(func(e): return e.get("op", "") == "add_value")
		var loss: Array = _events(result, slot.call("charm.momentum")).filter(func(e): return e.get("op", "") == "lose_value")
		_check(gain.size() == (1 if above > 0 else 0) and (above == 0 or float(gain[0].amount) == 40.0 * above), "%s: Momentum +%d for a ball of %s (%s)" % [label, 40 * above, str(mass), str(gain)])
		_check(loss.size() == (1 if below > 0 else 0) and (below == 0 or float(loss[0].amount) == 20.0 * below), "%s: Momentum −%d for a ball of %s (%s)" % [label, 20 * below, str(mass), str(loss)])
		if above > 0: paid["Momentum"] = true
		if below > 0: paid["Momentum's loss"] = true
	# Heavy Duty: +15 for each pin heavier than Wood a heavy ball knocked down itself.
	if held.call("charm.heavy_duty"):
		var heavy := 0
		for roll in frame.rolls:
			if float(roll.get("mass", 1.0)) > 1.0 + 1e-6:
				heavy += Array(roll.get("direct", [])).filter(func(p): return float(frame.pins[int(p) - 1].get("mass", 1.0)) > 1.0 + 1e-6).size()
		var duty: Array = _events(result, slot.call("charm.heavy_duty")).filter(func(e): return e.get("per", "") == "heavy_direct")
		_check(duty.size() == (1 if heavy > 0 else 0) and (heavy == 0 or float(duty[0].amount) == 15.0 * heavy), "%s: Heavy Duty +%d for %d Oak Pin%s the heavy ball took itself (%s)" % [label, 15 * heavy, heavy, "" if heavy == 1 else "s", str(duty)])
		if heavy > 0: paid["Heavy Duty"] = true
	# The Fuse Pins: the first to fall bursts, once a frame.
	var down: Array = []
	for r in reports: down.append_array(r.roll_result.fallen_positions.map(func(p): return int(p)))
	var falls: Array = []
	for r in reports: falls.append_array(Array(r.knockdown_log.get("blasts", [])).filter(func(b): return String(b.kind) == "fall"))
	var fuse_down: bool = FUSES.any(func(p): return p in down)
	_check(falls.size() == (1 if fuse_down else 0) and falls.all(func(b): return int(b.source_position) in FUSES), "%s: a Fuse Pin that falls bursts, once a frame (%s)" % [label, str(falls.map(func(b): return b.source_position))])
	if not falls.is_empty(): paid["Fuse Pin"] = true
	# Chain Reaction: a blast that fells three pins sets off one more, once a frame.
	var chains := 0
	for r in reports:
		var log: Dictionary = r.knockdown_log
		var count := {}
		for k in log.knockdowns:
			if int(k.get("blast", 0)) > 0: count[int(k.blast)] = int(count.get(int(k.blast), 0)) + 1
		var kinds: Array = Array(log.get("blasts", [])).map(func(b): return String(b.kind))
		var fired: int = kinds.count("chain")
		var lit: bool = count.keys().any(func(b): return int(b) - 1 < kinds.size() and kinds[int(b) - 1] != "chain" and int(count[b]) >= 3)
		if fired > 0:
			_check(held.call("charm.chain_reaction") and lit and chains == 0 and fired == 1, "%s: Chain Reaction's blast follows a blast that felled three, once a frame (%s)" % [label, str(count)])
		elif held.call("charm.chain_reaction") and chains == 0:
			_check(not lit, "%s: with Chain Reaction a blast that felled three sets one off (%s)" % [label, str(count)])
		chains += fired
	_check(chains <= 1, "%s: once a frame (%d)" % [label, chains])
	if chains > 0: paid["Chain Reaction"] = true
	# Redline, Pressure Cooker and Overtime Shift: the match's banks so far, and its kind.
	var target := int(context.get("match_target", 0))
	var banks: Array = context.get("match_banks", [])
	if held.call("charm.redline"):
		var prev: int = int(banks[-1]) if not banks.is_empty() else -1
		var want := 1.5 if prev >= 0 and prev * 2 >= target else (0.5 if prev >= 0 and prev * 5 < target else 0.0)
		var red: Array = _events(result, slot.call("charm.redline")).filter(func(e): return e.get("op", "") == "multiply_mult")
		_check(red.size() == (0 if want == 0.0 else 1) and (want == 0.0 or float(red[0].amount) == want), "%s: Redline ×%s after a frame of %d (target %d): %s" % [label, str(want), prev, target, str(red)])
		if want == 1.5: paid["Redline"] = true
	if held.call("charm.pressure_cooker"):
		var streak := 0
		for i in range(banks.size() - 1, -1, -1):
			if int(banks[i]) * 100 < target * 20: break
			streak += 1
		var cook: Array = _events(result, slot.call("charm.pressure_cooker")).filter(func(e): return e.get("op", "") == "add_mult")
		_check(cook.size() == (1 if streak > 0 else 0) and (streak == 0 or float(cook[0].amount) == float(mini(streak, 8))), "%s: Pressure Cooker +%d for the frames in a row at a fifth or more (%s)" % [label, mini(streak, 8), str(banks)])
		if streak > 0: paid["Pressure Cooker"] = true
	if held.call("charm.overtime_shift"):
		var kind := String(context.get("match_kind", ""))
		var shift: Array = _events(result, slot.call("charm.overtime_shift"))
		var plus: bool = shift.any(func(e): return e.get("op", "") == "add_mult" and float(e.amount) == 2.0)
		var minus: bool = shift.any(func(e): return e.get("op", "") == "lose_mult" and float(e.amount) == 1.0)
		_check(plus == (kind == "boss") and minus == (kind in ["opener", "feature"]), "%s: Overtime Shift +2 in a boss match, −1 in an opener or feature (%s)" % [label, kind])
		if plus: paid["Overtime Shift"] = true
		if minus: paid["Overtime Shift's cost"] = true
	# The Career's tally against the same facts.
	var facts := {"heavy_strikes": 1 if strike and mass > 1.0 + 1e-6 else 0,
		"blast_pins": frame.rolls.reduce(func(a, r): return a + Array(r.get("blasted", [])).size(), 0),
		"pressure_frames": 1 if GAUGE in rules and target > 0 and banked * 2 >= target else 0}
	var after: Dictionary = lab.career.get("tally", {}).get("counts", {})
	for metric in METRICS:
		var delta := int(after.get(metric, 0)) - int(tally.get(metric, 0))
		_check(delta == int(facts[metric]), "%s: the Career's tally counts %d %s (%d by the frame's facts)" % [label, delta, metric, int(facts[metric])])
		counted[metric] = int(counted[metric]) + delta

func _landscape(label: String) -> void:
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture(label)
	root.size = PORTRAIT
	for i in 4: await process_frame

static func _events(result: Dictionary, source: String) -> Array:
	return result.get("events", []).filter(func(e): return String(e.get("source", "")) == source)

func _capture(label: String) -> void:
	print("J03C47 %s lab=%s rules=%s score=%d powder=%d" % [label, lab.state, str(lab.active_rules()), lab.division.match_score, lab.run.powder])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
