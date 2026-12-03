extends "res://tests/salvage_c20_journey.gd"
## J03C23 (E18-C23, DC-S1): Salvage's unlock spine in the real game, on the C20
## fixture League (--content=salvage_c20, whose catalogue keeps Salvage's pending
## items). The six are not offered yet (shop weight 0 until E22-L03), so two logged
## fixture steps put them in the run, as if bought:
##   before Division 1: a Polished Pin at 1, a Chain Pin at 5, a Copper Coating on pin 3,
##            and Carbon Copy then Flat Bonus in the Charm row;
##   after Miser Moll: the deck becomes one Rebuilt Ball card that has carried two
##            ball modifications, a Bumper Guard (taken off) and then the Title Weld.
## Then real input:
##   Miser Moll (Frugal House): each frame where pin 3 falls adds the Coating's +25
##            Value and the house keeps its $1; Carbon Copy reads "Copy of Flat Bonus".
##   Grimewell (Dull Pins), throwing the Rebuilt Ball: the Polished Pin keeps its 12
##            while every Wood pin is halved, and the ball adds +2 Mult per
##            modification carried.
##   The champion (Rust and Dull Pins): Rust switches the Coating off but not the Title
##            Weld; the Rebuilt Ball keeps its count.
## Every bank equals an independent resolution (the rules' loadout with what resists
## them, the card's modification and growth). Run with --fixed-fps 60.
const SPINE := ["pin.chain", "pin.polished", "pin_mod.copper_coating", "ball.rebuilt", "ball_mod.title_weld", "charm.carbon_copy"]
var rebuilt := "" # the Rebuilt Ball card's uid, once dealt
var lines_seen: Array = [] # every scored line, for the checks after each boss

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
	_check(lab.content.id == "salvage_c20", "the C20 fixture League is loaded")
	var ids: Array = lab.content.catalogue.items.map(func(i): return i.id)
	_check(SPINE.all(func(id): return id in ids), "the fixture's catalogue keeps Salvage's six pending items")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_fixture_rack()
	await _moll_spine()
	await _grimewell_spine()
	await _champion_spine()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C23_OK")
	quit(0 if failures.is_empty() else 1)

func _fixture_rack() -> void:
	var run = lab.run
	run.rack[1] = {"item_id": "pin.polished", "paid": 6, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[5] = {"item_id": "pin.chain", "paid": 5, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[3].mod = "pin_mod.copper_coating"
	run.rack[3].mod_paid = 5
	run.charms = [{"item_id": "charm.carbon_copy", "paid": 10, "mod": "", "mod_paid": 0, "growth": 0},
		{"item_id": "charm.flat_bonus", "paid": 4, "mod": "", "mod_paid": 0, "growth": 0}]
	print("J03C23 fixture: Polished Pin at 1, Chain Pin at 5, Copper Coating on pin 3, Carbon Copy and Flat Bonus")

func _moll_spine() -> void:
	await _to_boss("Division 1")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Miser Moll's match ready")
	_check(lab.division.rules() == ["boss_rule.frugal_house"], "Miser Moll plays Frugal House")
	lines_seen.clear()
	await _win("Miser Moll")
	_check(lines_seen.any(func(l): return l.contains("Carbon Copy · Copy of Flat Bonus +4 Mult")), "Carbon Copy reads \"Copy of Flat Bonus\" and adds its +4 Mult")
	_check(lines_seen.any(func(l): return l.contains("Copper Coating +25 Value") and l.contains("under Frugal House")), "the Coating adds +25 Value under Frugal House")
	_check(lines_seen.any(func(l): return l.contains("Chain Pin")), "the Chain Pin scores")
	# Fixture (logged): the deck becomes one Rebuilt Ball that has carried two modifications.
	var run = lab.run
	for uid in run.cards.keys(): run.cards.erase(uid)
	_check(run.place("ball.rebuilt", 0, "card:new").is_empty(), "a Rebuilt Ball card joins the deck")
	rebuilt = run.cards.keys()[0]
	_check(run.place("ball_mod.bumper_guard", 0, "card:" + rebuilt).is_empty() and int(run.cards[rebuilt].growth) == 1, "fitting a Bumper Guard grows the card to 1")
	run.cards[rebuilt].mod = "" # stripped, as a later rule piece will let the player do
	_check(run.place("ball_mod.title_weld", 0, "card:" + rebuilt).is_empty() and int(run.cards[rebuilt].growth) == 2, "fitting the Title Weld grows it to 2")
	print("J03C23 fixture: the deck is one Rebuilt Ball (%s) with the Title Weld, growth 2" % rebuilt)

func _grimewell_spine() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Grimewell's match ready")
	_check(lab.division.rules() == ["boss_rule.dull_pins"], "Grimewell plays Dull Pins")
	lines_seen.clear()
	await _win("Grimewell")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 1 Polished Pin +12 Value")) and not lines_seen.any(func(l): return l.contains("Polished Pin") and l.contains("Half of")),
		"the Polished Pin keeps its 12 under Dull Pins")
	_check(lines_seen.any(func(l): return l.contains("Dull Pins: Three quarters of 10")), "while the Wood pins are dulled")
	_check(lines_seen.any(func(l): return l.contains("Rebuilt Ball +4 Mult") and l.contains("per growth")), "the Rebuilt Ball adds +2 Mult for each of its two modifications")
	_check(lines_seen.any(func(l): return l.contains("Title Weld +4 Mult")), "the Title Weld adds +4 Mult")

func _champion_spine() -> void:
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	var rules: Array = lab.division.rules()
	_check("boss_rule.rust" in rules, "the champion plays Rust")
	_check(RivalRules.frame_loadout(rules, lab.run.loadout(), lab.run.item).pin_mods.is_empty(), "Rust takes the Coating off the scored rack")
	lines_seen.clear()
	await _win("the champion")
	_check(lines_seen.any(func(l): return l.contains("Title Weld +4 Mult")), "under Rust the Title Weld still adds +4 Mult")
	_check(lines_seen.any(func(l): return l.contains("Rebuilt Ball +4 Mult")), "and the Rebuilt Ball keeps its count")
	_check(not lines_seen.any(func(l): return l.contains("Copper Coating")), "while the Coating does nothing")
	_check(lab.run.rack[3].mod == "pin_mod.copper_coating" and lab.run.cards[rebuilt].mod == "ball_mod.title_weld", "the run keeps both modifications")

## The rules the independent resolution applies (J03C26 lifts Rust after a Quick Fix).
func _expected_rules() -> Array:
	return lab.division.rules()

## The card to arm before a frame ("" throws whatever is armed); J03C24 overrides it.
func _to_arm() -> String:
	return rebuilt

## Arms the Rebuilt Ball when it is in the hand (a real tap), throws, and checks the bank
## against an independent resolution with what resists the rules, the card's modification
## and its growth.
func _rule_frame(shots: Array, spins: Array, label: String) -> Dictionary:
	var rules: Array = _expected_rules()
	var uid := _to_arm()
	if not uid.is_empty():
		await _aim()
		var button = lab.card_hand.button_for(uid)
		if button != null:
			await _tap(button)
			_check(lab.armed_ball == uid, "%s: the %s card is armed" % [label, lab.run.item(lab.run.cards[uid].item_id).name])
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout(), lab.run.item)
	var before: int = lab.history.size()
	await _throw(shots[0], spins[0])
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
	if shots.size() > 1 and lab.state != "scoring":
		await _aim()
		await _throw(shots[1], spins[1])
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var extras := {}
	for roll in lab.frame_mods:
		var mod_id: String = lab.frame_mods[roll]
		if RivalRules.mod_plays(rules, lab.run.item(mod_id)):
			extras[int(roll)] = [mod_id]
	for roll in lab.frame_tactics: # a tactical card thrown with the roll (J03C28's Rebuild)
		extras[int(roll)] = extras.get(int(roll), []) + lab.frame_tactics[roll]
	if not lab.frame_growth.is_empty():
		loadout["roll_growth"] = lab.frame_growth.duplicate()
	var built := Builder.build(loadout, lab.content.catalogue, reports, extras, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var pay: int = RivalRules.paid(rules, expected).result.get("future_effects", []).filter(func(e): return e.op == "payout").reduce(func(a, e): return a + int(e.amount), 0) if built.ok else -1
	lines_seen.append_array(scored.steps.map(func(s): return String(s.text)))
	print("J03C23 %s: category=%s banked=%d expected=%d income=%d expected_income=%d rules=%s extras=%s growth=%s" % [label, scored.result.category, scored.banked, banked,
		int(scored.income), pay, str(rules), str(extras), str(lab.frame_growth)])
	_check(built.ok and scored.banked == banked and int(scored.income) == pay, "%s banks and pays the independent resolution (%d vs %d, $%d vs $%d)" % [label, scored.banked, banked, int(scored.income), pay])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over)}
