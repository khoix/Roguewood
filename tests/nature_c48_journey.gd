extends "res://tests/foundry_c43_journey.gd"
## J03C48 (E18-C48, W21-2, Nature's primitives): honey, regrowth and vines in the real
## game, before any Nature item uses them, on the C41 fixture League (--content=foundry_c41)
## and the opener's House Oil. No catalogue item has them yet, so one logged fixture step
## adds mechanics_c48's fixture items to this run, as if bought: a Honeycomb Pin at 10, a
## Mushroom Pin at 6, a Honey Jar on the pin at 5, Busy Bees (+3 Mult per honeyed pin
## down) and Second Crop (+30 Value per regrown pin down again), and a deck of the Hive
## Ball, a House Ball wearing Beeswax and a plain House Ball. Then real input:
##   frame 1: a ball down the right edge fells the 6 and the 10. Every pin left standing is
##            honeyed and the 6 grows back; the checkpoint has both, and the same lane comes
##            back from it. On the second roll only square hits free the honeyed pins; each
##            pays, and the regrown pin that falls again pays twice;
##   frame 2: a tie between the 7 and the 10 (a logged step: its card comes with W21-12):
##            the ball fells the 10, and the 7 falls with it across the lane;
##   frame 3: the Hive Ball honeys what it leaves, and Beeswax frees it on any contact.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const C48 = preload("res://tests/mechanics_c48_test.gd")
const Regrowth = preload("res://src/rules/regrowth.gd")
const NATURE := ["ball.test_hive", "ball_mod.test_beeswax", "pin.test_honeycomb", "pin.test_mushroom", "pin_mod.test_honey_jar", "charm.test_busy_bees", "charm.test_second_crop"]
const EDGE_SHOT := [0.75, 0.0, 0.6] # straight down the right edge
const HONEY_SHOT := [0.2, 0.25, 0.6] # with the hook's spin: square on four of the pins the edge shot leaves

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
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _fixture()
	await _honey_frame()
	await _vine_frame()
	await _hive_frame()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C48_OK")
	quit(0 if failures.is_empty() else 1)

## The logged fixture step: the fixture items join this run's catalogue and the run.
func _fixture() -> void:
	var catalogue: Dictionary = lab.content.catalogue
	var added: Array = C48.fixtures().items.filter(func(i): return String(i.id) in NATURE)
	_check(added.size() == NATURE.size(), "mechanics_c48 has every fixture item")
	catalogue.items.append_array(added)
	for item in added:
		lab._names[item.id] = item.name
	var run = lab.run
	run._index(catalogue)
	run.charms = [Inventory._entry("charm.test_busy_bees", 0), Inventory._entry("charm.test_second_crop", 0)]
	run.rack[10] = Inventory._entry("pin.test_honeycomb", 0)
	run.rack[6] = Inventory._entry("pin.test_mushroom", 0)
	run.rack[5].mod = "pin_mod.test_honey_jar"
	for key in run.cards.keys(): run.cards.erase(key)
	for id in ["ball.test_hive", "ball.house", "ball.house"]:
		_check(run.place(id, 0, "card:new").is_empty(), "the %s card joins the deck" % id)
	var waxed: String = run.cards.keys().filter(func(uid): return run.cards[uid].item_id == "ball.house")[0]
	_check(run.place("ball_mod.test_beeswax", 0, "card:" + waxed).is_empty(), "Beeswax goes on a House Ball")
	_deal()
	lab._new_roll()
	lab._refresh_hand()
	for i in 3: await process_frame
	print("J03C48 fixture: mechanics_c48's items in the run: a Honeycomb Pin at 10, a Mushroom Pin at 6, a Honey Jar at 5, Busy Bees, Second Crop; a deck of the Hive Ball, a waxed House Ball and a House Ball")

## The deck's three cards in this frame's hand, as every frame deals them.
func _deal() -> void:
	lab.equipment.sync(lab.run.deck_cards())
	for uid in lab.run.cards:
		if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)

## The card of `item_id` wearing `mod` ("" for none), armed by a tap.
func _arm_card(item_id: String, mod: String) -> bool:
	for option in lab.equipment.options():
		if option.item_id == item_id and String(lab.run.card_mod(option.uid)) == mod:
			await _tap(lab.card_hand.button_for(option.uid))
			return lab.armed_ball == option.uid
	return false

func _standing() -> Array:
	var spots: Array = lab.rack.standing.map(func(e): return int(e.position))
	spots.sort()
	return spots

func _honey_frame() -> void:
	await _aim()
	_check(await _arm_card("ball.house", ""), "a plain House Ball arms from the hand")
	_check(not lab.lane.rules.has("sticky") and not lab.lane.rules.has("vines"), "a first roll has no honey and no vine")
	var context: Dictionary = RivalRules.frame_context(lab.division.rules(), lab.frame_context())
	var loadout: Dictionary = lab.run.loadout()
	var before: int = lab.history.size()
	var first: Dictionary = await _throw(EDGE_SHOT)
	await _aim()
	var fallen: Array = first.roll_result.fallen_positions
	var left: Array = first.knockdown_log.standing
	print("J03C48 roll 1 fallen=%s leave=%s rack=%s" % [str(fallen), str(lab.frame_leave), str(_standing())])
	_check(6 in fallen and 10 in fallen and left.size() > 0, "the ball down the right edge fells the 6 and the 10 (%s)" % str(fallen))
	var wanted := {}
	for p in left: wanted[int(p)] = 25
	_check(lab.frame_leave == {"honey": wanted, "regrown": [6]}, "the Honeycomb Pin honeys every pin left standing, and the Mushroom Pin grows back (%s)" % str(lab.frame_leave))
	_check(_standing() == _sorted(left + [6]) and lab.lane.pins.size() == left.size() + 1, "the 6 stands again on the lane (%s)" % str(_standing()))
	_check(lab.lane.pins[6].position.is_equal_approx(Lane.world(Lane.spot(6).x, Lane.spot(6).y)), "in its own spot")
	_check(_sorted(lab.lane.rules.get("sticky", [])) == _sorted(left) and left.all(func(p): return lab.lane.honeyed(int(p))) and not lab.lane.honeyed(6), "the lane holds the honeyed pins, and not the regrown one")
	await _capture("c48_honey")
	await _reload(left)
	# The second roll: every honeyed pin that falls is the ball's own, struck square.
	var second: Dictionary = await _throw(HONEY_SHOT, HOOK_SPIN)
	var honey_down: Array = second.roll_result.fallen_positions.filter(func(p): return int(p) in left)
	var freed: Array = second.knockdown_log.knockdowns.filter(func(k): return int(k.position) in left)
	print("J03C48 roll 2 knockdowns=%s" % str(second.knockdown_log.knockdowns.map(func(k): return [k.position, k.cause, k.source_position])))
	_check(not freed.is_empty() and freed.all(func(k): return k.cause == "ball"), "only the ball frees honeyed pins (%d down)" % freed.size())
	_check(honey_down.size() < left.size(), "and pins falling among them topple none (%d of %d down)" % [honey_down.size(), left.size()])
	_check(Contracts.validate("knockdown_log", second.knockdown_log).is_empty() and _sorted(second.knockdown_log.get("honeyed", [])) == _sorted(left), "the log satisfies its contract and names the honeyed pins")
	var scored := await _bank(before, loadout, context, {"honey": wanted, "regrown": [6]}, "the honey frame")
	var again: bool = 6 in second.roll_result.fallen_positions
	var result: Dictionary = scored.result
	_check(_pin_sum(result, "honeyed") == 25.0 * honey_down.size() + (25.0 if 5 in honey_down else 0.0), "each honeyed pin that fell pays its +25, and the Honey Jar 25 more (%s)" % str(_pin_sum(result, "honeyed")))
	_check(_charm_sum(result, 1, "add_mult") == 3.0 * honey_down.size(), "Busy Bees pays +3 Mult for each")
	_check(again and _charm_sum(result, 2, "add_value") == 30.0 and scored.lines.any(func(l): return "+20 Value (grew back)" in l), "the regrown pin falls again and pays again, and Second Crop with it")
	_check("Regrowth: Pin 6 stands up again before the second roll" in scored.lines, "the log says it grew back")
	await _capture("c48_honey_log")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture("c48_honey_log_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame
	await _match_done("the opener", scored)

## The checkpoint the second roll wrote, read back into the game: the same rack and honey.
func _reload(left: Array) -> void:
	if lab.save_store == null:
		return
	var read: Dictionary = lab.save_store.read("attempt")
	_check(read.get("payload", {}).get("lab", {}).has("frame_leave"), "the checkpoint keeps the honey and what grew back")
	if not read.get("payload", {}).get("lab", {}).has("frame_leave"): return
	var was: Dictionary = lab.frame_leave.duplicate(true)
	var rack: Array = _standing()
	lab.frame_leave = {}
	lab.rack = Lane.fresh_rack()
	lab._restore(read.payload)
	await _aim()
	_check(lab.roll_index == 2 and lab.frame_leave == was and _standing() == rack and _sorted(lab.lane.rules.get("sticky", [])) == _sorted(left), "the run comes back on the same second roll: the same pins, honeyed the same (%s)" % str(lab.frame_leave))

func _vine_frame() -> void:
	await _begin_next()
	lab.run.rack[6] = Inventory._entry("pin.wood", 0) # the fixture's Mushroom and Honeycomb have been seen
	lab.run.rack[10] = Inventory._entry("pin.wood", 0)
	var context: Dictionary = RivalRules.frame_context(lab.division.rules(), lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(lab.division.rules(), lab.run.loadout())
	lab.frame_actions.append({"kind": "tangle", "item_id": "consumable.test_tangle", "roll": 1, "spots": [7, 10]})
	print("J03C48 fixture: pins 7 and 10 tied for this frame, as Tanglevine will")
	lab._new_roll()
	var before: int = lab.history.size()
	var first: Dictionary = await _throw(EDGE_SHOT)
	var knocked: Array = first.knockdown_log.knockdowns
	print("J03C48 vine knockdowns=%s" % str(knocked.map(func(k): return [k.position, k.cause, k.source_position, k.tick])))
	var pull: Array = knocked.filter(func(k): return int(k.position) == 7)
	_check(pull.size() == 1 and pull[0].cause == "vine" and int(pull[0].source_position) == 10, "the 10 falls to the ball, and the 7 across the lane falls with it")
	_check(Contracts.validate("knockdown_log", first.knockdown_log).is_empty(), "the vine's log satisfies its contract")
	await _aim()
	_check(not lab.lane.rules.has("vines"), "the vine has snapped: the second roll has no tie")
	await _throw(CLEANUP)
	var scored := await _bank(before, loadout, context, {}, "the vine frame")
	_check("Vine: Pin 7 falls too, tied to a pin that fell" in scored.lines and "Tanglevine: Pins 7 and 10 were tied together this frame." in scored.lines, "the log says so")
	await _capture("c48_vine_log")
	await _match_done("the feature", scored)

func _hive_frame() -> void:
	await _begin_next()
	_deal()
	lab._refresh_hand()
	_check(await _arm_card("ball.test_hive", ""), "the Hive Ball arms from the hand")
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var before: int = lab.history.size()
	var first: Dictionary = await _throw(EDGE_SHOT)
	var left: Array = first.knockdown_log.standing
	await _aim()
	_check(lab.frame_leave.keys() == ["honey"] and _sorted(lab.frame_leave.honey.keys()) == _sorted(left), "the Hive Ball honeys every pin it leaves (%s)" % str(lab.frame_leave))
	var honey: Dictionary = lab.frame_leave.honey.duplicate()
	_check(await _arm_card("ball.house", "ball_mod.test_beeswax"), "the waxed House Ball arms from the hand")
	var second: Dictionary = await _throw(HOOK, HOOK_SPIN)
	_check(is_equal_approx(float(lab.lane.rules.get("honey_reach", 0.0)), 0.5) and not second.roll_result.fallen_positions.is_empty(), "Beeswax widens the hit that frees a honeyed pin (%s down)" % str(second.roll_result.fallen_positions.size()))
	await _capture("c48_beeswax")
	var scored := await _bank(before, loadout, context, {"honey": honey}, "the hive frame", {2: ["ball_mod.test_beeswax"]})
	_check(scored.result.events.filter(func(e): return e.get("op", "") == "lose_mult").is_empty(), "a frame with honey costs Beeswax nothing")

## The next match, or the next frame, ready to throw.
func _begin_next() -> void:
	await _aim()
	_check(lab.roll_index == 1, "a fresh frame")

## The frame's bank against an independent resolution, with what came between its rolls
## worked out by the journey, not read from the lab.
func _bank(before: int, loadout: Dictionary, context: Dictionary, between: Dictionary, label: String, extras: Dictionary = {}) -> Dictionary:
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	context = context.duplicate(true)
	context.merge(between, true)
	var rules: Array = lab.division.rules()
	var built := Builder.build(loadout, lab.content.catalogue, reports, extras, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(st): return String(st.text))
	print("J03C48 %s: category=%s banked=%d expected=%d value=%s mult=%s" % [label, scored.result.category, scored.banked, banked, str(scored.result.get("pin_value")), str(scored.result.get("mult"))])
	for l in lines: print("J03C48   " + l)
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines}

## Hooks until the match is over, then through the shop. (No chain blast here.)
func _match_done(label: String, last: Dictionary) -> void:
	while not bool(last.match_over):
		await _focus_accept(lab.next_rack)
		await _throw(HOOK, HOOK_SPIN)
		await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
		if lab.state != "scoring": await _throw(CLEANUP)
		last = await _scored()
	_check(lab.division.outcome != "lost", "%s is won" % label)
	await _to_shop(label)
	await _leave_shop()

static func _sorted(spots: Array) -> Array:
	var out: Array = spots.map(func(p): return int(p))
	out.sort()
	return out

## The Value the pins' effects with this condition added.
static func _pin_sum(result: Dictionary, condition: String) -> float:
	var total := 0.0
	for e in result.get("events", []):
		if e.phase == "fallen" and e.op == "add_value" and e.get("condition", {}).get(condition, false):
			total += float(e.amount)
	return total

func _capture(label: String) -> void:
	print("J03C48 %s lab=%s lane=%s score=%d" % [label, lab.state, lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
