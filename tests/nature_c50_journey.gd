extends "res://tests/nature_c49_journey.gd"
## J03C50 (E18-C50, W21-9, Nature's item rules): seasons and the other rules the Nature
## items need, in the real game before any item uses them, on the C49 fixture League
## (--content=nature_c49) and its opener's House Oil. Logged fixture steps add
## mechanics_c50's items to this run, as if bought, and make the opener a six-frame match,
## so the whole year is bowled in it. Then real input, but for the two cards that have no
## picker until W21-13 (logged):
##   frame 1, Spring: the match bar says so and the Almanac pays Spring's Value. A strike
##            brings the Homing Ball back to the hand; the Goose Pin moves along;
##   frame 2, Summer: the Heartwood Ball strikes with its card's three years;
##   frame 3, Autumn: the Winter Store keeps what the frame banked; the light Acorn Ball's
##            strike is on its card, and the next one is heavier;
##   frame 4, Winter: a fifth of the Autumn frame joins this one, and the store is spent;
##   frame 5: a Leap Year turns Spring into Summer. Honey, a regrown pin, Clover's luck and
##            the card thrown all come back from the save; a replanted pin stands with them;
##   frame 6: the honey Queen Bee kept is on the pins from the first roll.
## Afterwards the next match opens in its own season, with every count still there.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const C50 = preload("res://tests/mechanics_c50_test.gd")
const Tactics = preload("res://src/rules/tactics.gd")
const LEFT_LINE := [-0.65, 0.0, 0.6] # straight at the 4, past the 2
const TARGET := 100000000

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
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _year_fixture()
	await _spring()
	await _summer()
	await _autumn()
	await _winter()
	await _leap_year()
	await _kept_honey()
	await _next_match()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C50_OK")
	quit(0 if failures.is_empty() else 1)

## The logged fixture step: mechanics_c50's items in this run, and a six-frame opener.
func _year_fixture() -> void:
	var catalogue: Dictionary = lab.content.catalogue
	var added: Array = C50.fixtures().items.filter(func(i): return String(i.id).get_slice(".", 1).begins_with("test_"))
	catalogue.items.append_array(added)
	for item in added:
		lab._names[item.id] = item.name
	var run = lab.run
	run._index(catalogue)
	run.charms = ["charm.test_almanac", "charm.test_winter_store", "charm.test_food_chain"].map(func(id): return Inventory._entry(id, 0))
	for spot in range(1, 11):
		run.rack[spot] = Inventory._entry({1: "pin.test_goose", 3: "pin.test_orchard", 7: "pin.test_clover", 8: "pin.test_clover"}.get(spot, "pin.wood"), 0)
	run.rack[3].mod = "pin_mod.test_evergreen"
	run.rack[9].mod = "pin_mod.test_ivy"
	for key in run.cards.keys(): run.cards.erase(key)
	for id in ["ball.test_homing", "ball.test_heartwood", "ball.test_acorn", "consumable.test_smoker", "consumable.test_smoker", "ball.house", "ball.house", "ball.hook", "ball.hook"]:
		_check(run.place(id, 0, "card:new").is_empty(), "the %s card joins the deck" % id)
	run.cards[_uid("ball.test_heartwood")]["age"] = 6
	for m in [lab.content.divisions[0].matches[0], lab.division.active.spec.matches[0]]:
		m["frames"] = 6
		m["target"] = TARGET
	_deal()
	lab._new_roll()
	lab._refresh_hand()
	for i in 3: await process_frame
	print("J03C50 fixture: mechanics_c50's items in the run (a Goose at 1, an Evergreen Orchard at 3, Clovers at 7 and 8, Ivy at 9; Almanac, Winter Store, Food Chain; Homing, Heartwood aged six matches, Acorn), and a six-frame opener")

func _uid(item_id: String) -> String:
	for uid in lab.run.cards:
		if lab.run.cards[uid].item_id == item_id: return uid
	return ""

## One frame thrown with a card armed for each roll, banked against an independent resolution
## whose season, store, luck and years are the journey's own.
func _season_frame(season: String, balls: Array, shots: Array, spins: Array, label: String, harvest: int = 0) -> Dictionary:
	await _aim()
	_check(lab.season() == season and await _bar_says(season), "%s: the match bar shows %s" % [label, season.capitalize()])
	_check(await _arm_card(balls[0], ""), "%s: the %s arms from the hand" % [label, balls[0]])
	var inputs := _inputs(season, harvest)
	await _throw(shots[0], spins[0])
	var out := await _finish(shots.slice(1), spins.slice(1), inputs.loadout, inputs.context, label)
	return out

func _inputs(season: String, harvest: int) -> Dictionary:
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context()).merged({"season": season, "harvest": harvest}, true)
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var years := int(lab.run.cards[lab.armed_ball].get("age", 0)) / 2 if lab.run.cards.has(lab.armed_ball) and lab.run.cards[lab.armed_ball].item_id == "ball.test_heartwood" else 0
	if years > 0: loadout["roll_years"] = {1: years}
	return {"loadout": loadout, "context": context}

## As J03C49's, with the luck the frame drew.
func _nature_bank(loadout: Dictionary, context: Dictionary, between: Dictionary, label: String) -> Dictionary:
	await _wait_for(func(): return lab.state == "scoring", "scoring", ROLL_FRAMES)
	var out := await super(loadout, context, between.merged({"luck": lab.frame_luck.duplicate(true)}), label)
	for text in _log_texts(): print("J03C50   " + text)
	return out

func _bar_says(season: String) -> bool:
	for i in 2: await process_frame
	return lab.hud.is_visible_in_tree() and _texts(lab.hud).any(func(t): return String(t).ends_with(" · " + season.capitalize()))

func _texts(node: Node) -> Array:
	var out: Array = [node.text] if node is Label or node is Button else []
	for child in node.get_children(): out.append_array(_texts(child))
	return out

func _says(text: String) -> bool:
	return _log_texts().any(func(t): return text in t)

func _goose() -> int:
	return range(1, 11).filter(func(p): return lab.run.rack[p].item_id == "pin.test_goose").front()

func _spring() -> void:
	await _aim()
	await _bar_says("spring")
	await _capture("c50_spring")
	var frame := await _season_frame("spring", ["ball.test_homing"], [HOOK, CLEANUP], [HOOK_SPIN, 0.0], "frame 1, Spring")
	_check(frame.result.category == "strike" and _says("Almanac +40 Value (in Spring)") and _says("Orchard +45 Value (in Autumn) (Evergreen: Always its best season)"), "a Spring strike pays the Almanac's Value and the Evergreen Orchard its Autumn best")
	_check(lab.frame_luck.keys().size() == 2 and lab.frame_luck.values().all(func(d): return d.size() == 1), "each Clover that fell drew once (%s)" % str(lab.frame_luck))
	_check(_uid("ball.test_homing") in lab.equipment.hand and lab.equipment.returned == [_uid("ball.test_homing")], "the Homing Ball is back in the hand")
	_check(range(1, 11).map(func(p): return lab.run.rack[lab._next_spot_of(p)].item_id).find("pin.test_goose") == 1, "the Pins view shows the Goose Pin on spot 2 for the next frame")
	await _focus_accept(lab.next_rack)
	_check(_goose() == 2 and _uid("ball.test_homing") in lab.equipment.hand and lab.equipment.returned.is_empty(), "and it stands there, and the ball is still in the hand (%s)" % str(lab.equipment.hand))

func _summer() -> void:
	_deal_all()
	var frame := await _season_frame("summer", ["ball.test_heartwood"], [HOOK, CLEANUP], [HOOK_SPIN, 0.0], "frame 2, Summer")
	_check(_says("Almanac +6 Mult (in Summer)") and _says("Heartwood ×1.30 Mult (3 × +0.10 per year in the deck)") and _says("+10 Value (Spot 2 × +5)"), "Summer pays Mult, the Heartwood Ball its three years, and the Goose its spot")
	_check(not lab.run.cards[_uid("ball.test_heartwood")].has("strikes") and frame.result.category == "strike", "its strike is not counted: only an Acorn Ball's is")
	await _focus_accept(lab.next_rack)

func _autumn() -> void:
	_deal_all()
	await _aim()
	await _arm_card("ball.test_acorn", "")
	var light: float = lab.lane.rules.get("mass_scale", 1.0)
	var frame := await _season_frame("autumn", ["ball.test_acorn"], [HOOK, CLEANUP], [HOOK_SPIN, 0.0], "frame 3, Autumn")
	var acorn := _uid("ball.test_acorn")
	_check(frame.result.category == "strike" and lab.run.card_strikes(acorn) == 1, "the Acorn Ball's strike is on its card")
	_check(is_equal_approx(float(frame.reports[0].knockdown_log.get("mass", 1.0)), 0.85) and light == 1.0, "thrown at 0.85 of a ball's mass (%s)" % str(frame.reports[0].knockdown_log.get("mass")))
	_check(_says("Almanac ×1.50 Mult (in Autumn)") and lab.run.harvest == frame.banked and frame.banked > 0, "Autumn multiplies, and the Winter Store keeps the frame's %d" % frame.banked)
	await _capture("c50_autumn_log")
	await _focus_accept(lab.next_rack)

func _winter() -> void:
	_deal_all()
	var stored: int = lab.run.harvest
	var money: int = lab.run.money
	var frame := await _season_frame("winter", ["ball.test_acorn"], [HOOK, CLEANUP], [HOOK_SPIN, 0.0], "frame 4, Winter", stored)
	_check(is_equal_approx(float(frame.reports[0].knockdown_log.get("mass", 1.0)), 0.9), "the Acorn Ball is heavier by its strike (%s)" % str(frame.reports[0].knockdown_log.get("mass")))
	_check(_says("Winter Store: Banks %d more, a fifth of the %d the Autumn frame banked" % [stored / 5, stored]) and frame.banked == int(frame.result.pin_value * frame.result.mult) + stored / 5, "a fifth of the Autumn frame joins Winter's")
	_check(lab.run.harvest == 0 and lab.run.money == money + 2, "the store is spent, and the Almanac pays $2")
	await _capture("c50_winter_log")
	await _focus_accept(lab.next_rack)

func _deal_all() -> void:
	_deal()
	lab._refresh_hand()

## A card with no picker yet (W21-13), played by the same step its picker will call.
func _play(kind: String, fields: Dictionary) -> void:
	var uid: String = lab.equipment.hand.filter(func(u): return lab.run.cards.has(u) and lab.run.cards[u].item_id == "consumable.test_smoker").front()
	lab.state = "tactic"
	lab._tactic = {"uid": uid, "item_id": "consumable.test_smoker", "kind": kind, "values": []}
	lab._play_tactic(fields)
	print("J03C50 fixture: %s played (%s)" % [kind, str(fields)])

func _leap_year() -> void:
	# Fixture (logged): the Charms and the Honeycomb Pin for the honey frames, as if bought.
	lab.run.charms = ["charm.test_queen_bee", "charm.test_wildwood", "charm.test_almanac"].map(func(id): return Inventory._entry(id, 0))
	lab.run.rack[10] = Inventory._entry("pin.test_honeycomb", 0)
	lab.run.rack[6] = Inventory._entry("pin.test_clover", 0)
	lab._new_roll()
	print("J03C50 fixture: Queen Bee, Wildwood and Almanac seated, a Honeycomb Pin at 10, a Clover Pin at 6")
	_deal_all()
	await _aim()
	_check(lab.season() == "spring", "the year has come round to Spring")
	_play("turn_season", {})
	await _aim()
	_check(lab.season() == "summer" and await _bar_says("summer") and lab.run.season_shift == 1, "a Leap Year turns it to Summer")
	_check(await _arm_card("ball.house", ""), "a House Ball arms from the hand")
	var inputs := _inputs("summer", 0)
	var twin := Inventory.from_dict(JSON.parse_string(JSON.stringify(lab.run.to_dict())), lab.content.catalogue)
	var first: Dictionary = await _throw(EDGE_SHOT)
	await _aim()
	var fallen: Array = _sorted(first.roll_result.fallen_positions)
	var left: Array = _sorted(first.knockdown_log.standing)
	var luck: Dictionary = twin.draw_luck(fallen, {})
	var regrown: int = fallen[twin._draw_effect(fallen.size())]
	var honey := {}
	for p in left: honey[p] = 25
	_check(6 in fallen and 10 in fallen and lab.frame_luck == luck and luck.has(6), "the fallen Clover's luck is drawn as an independent draw says (%s, %s)" % [str(lab.frame_luck), str(luck)])
	_check(lab.frame_leave == {"honey": honey, "regrown": [regrown]} and _standing() == _sorted(left + [regrown]), "the bees honey the leave and Wildwood grows one pin back (%s)" % str(lab.frame_leave))
	var card: String = lab.frame_cards.get(1, "")
	if lab.save_store != null:
		var read: Dictionary = lab.save_store.read("attempt")
		for key in ["frame_luck", "frame_cards", "frame_leave"]: lab.set(key, {})
		lab.run.season_shift = 0
		lab._restore(read.payload)
		await _aim()
		_check(lab.frame_luck == luck and lab.frame_cards == {1: card} and lab.frame_leave == {"honey": honey, "regrown": [regrown]} and lab.season() == "summer", "the luck, the card thrown, the honey and the season come back from the save (%s, %s, %s)" % [str(lab.frame_luck), str(lab.frame_cards), lab.season()])
	var options: Array = Tactics.replant_options(lab.frame_reports, lab.frame_leave, lab.rack)
	_check(options == fallen.filter(func(p): return p != regrown), "Replant offers the other fallen pins (%s)" % str(options))
	_play("replant", {"position": options[0]})
	await _aim()
	var up := _sorted([regrown, options[0]])
	_check(lab.frame_leave.regrown == up and _standing() == _sorted(left + up) and lab.lane.pins.size() == left.size() + 2 and _sorted(lab.lane.rules.get("sticky", [])) == left, "the replanted pin stands with the regrown one, and honey only on the leave (%s)" % str(_standing()))
	await _capture("c50_replant")
	var scored := await _finish([HONEY_SHOT], [HOOK_SPIN], inputs.loadout, inputs.context, "frame 5, a Leap Year", {"honey": honey, "regrown": up})
	_check(_says("Leap Year: The season moved on to Summer") and _says("Replant: Pin %d was stood back up before roll 2." % options[0]), "the log says what the cards did")
	var down: Array = _sorted(scored.reports[1].roll_result.fallen_positions)
	var kept := {}
	for p in left:
		if p not in down: kept[p] = 35
	_check(not kept.is_empty() and lab.run.kept_honey() == kept, "Queen Bee keeps the honey on the pins still up, worth 10 more (%s)" % str(lab.run.kept_honey()))

func _kept_honey() -> void:
	var before: Dictionary = lab.run.kept_honey()
	var goose := _goose()
	# Fixture (logged): the last frame's target, so the match can be won.
	for m in [lab.content.divisions[0].matches[0], lab.division.active.spec.matches[0]]: m["target"] = lab.division.match_score + 1
	await _focus_accept(lab.next_rack)
	_deal_all()
	await _aim()
	var moved := {}
	for p in before: moved[{goose: goose + 1, goose + 1: goose}.get(p, p)] = before[p]
	_check(_goose() == goose + 1 and lab.run.kept_honey() == moved, "the honey goes where its pins go (%s, %s)" % [str(before), str(lab.run.kept_honey())])
	_check(_sorted(lab.lane.rules.get("sticky", [])) == _sorted(moved.keys()) and lab.frame_leave == {"honey": moved, "kept": moved}, "and holds them from the first roll (%s)" % str(lab.lane.rules.get("sticky")))
	await _capture("c50_kept_honey")
	_check(lab.season() == "autumn" and await _bar_says("autumn") and await _arm_card("ball.house", ""), "frame 6: Autumn, and a House Ball arms")
	var inputs := _inputs("autumn", 0)
	await _throw(LEFT_LINE)
	await _aim()
	var still: Array = lab.frame_reports[0].knockdown_log.standing.map(func(p): return int(p)).filter(func(p): return lab.frame_leave.honey.has(p))
	_check(_sorted(lab.lane.rules.get("sticky", [])) == _sorted(still), "on the second roll honey holds only the pins that never fell (%s)" % str(lab.lane.rules.get("sticky")))
	var frame := await _finish([HONEY_SHOT], [HOOK_SPIN], inputs.loadout, inputs.context, "frame 6, kept honey")
	var first: Array = frame.reports[0].roll_result.fallen_positions
	var freed: Array = first.filter(func(p): return moved.has(int(p)))
	_check(not freed.is_empty() and freed.all(func(p): return frame.result.events.any(func(e): return e.get("source", "") == "pin:%d" % int(p) and e.get("op", "") == "add_value" and float(e.amount) >= 35.0)), "a pin honeyed since the frame before pays its 35 on the first roll (%s)" % str(freed))
	_check(bool(frame.match_over) and lab.division.outcome != "lost", "the match is won")

func _next_match() -> void:
	var goose := _goose()
	await _to_shop("the opener")
	_check(_goose() == goose + 1 and int(lab.run.cards[_uid("ball.test_heartwood")].age) == 7 and lab.run.card_strikes(_uid("ball.test_acorn")) >= 1, "between matches the Goose has moved on, the Heartwood Ball is a match older and the Acorn keeps its strikes")
	await _leave_shop()
	await _aim()
	_check(lab.season() == "winter" and await _bar_says("winter"), "the second match opens half a year on, and a season more for the Leap Year: Winter (%s)" % lab.season())
	_check(int(lab.run.loadout().pin_rooted[9]) == 6 if lab.run.loadout().has("pin_rooted") and lab.run.rack[9].mod == "pin_mod.test_ivy" else false, "the Ivy has six frames on its spot (%s)" % str(lab.run.loadout().get("pin_rooted")))

func _capture(label: String) -> void:
	print("J03C50 %s lab=%s season=%s lane=%s score=%d" % [label, lab.state, lab.season(), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
