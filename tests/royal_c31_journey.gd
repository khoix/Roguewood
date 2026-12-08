extends "res://tests/royal_c29_journey.gd"
## J03C31 (E18-C31, DC-R2): Royal's opening pool in the real game, on the C29 fixture
## League (--content=royal_c29, whose catalogue keeps Royal's pending items). The seven
## are not offered yet (shop weight 0 until E22-L04), so logged fixture steps put them in
## the run, as if bought:
##   before Division 1: a Marble Pin at 7, a Coffer Pin at 3, Spearhead on the head pin,
##            two Pin Counters, Precedence, Heirloom and Coronation in the Charm row (so
##            a strike's Mult passes Mult Cap), and $30 held;
##   for the Herald's match: the deck is two Scepter Ball cards (then restored).
## Then real input:
##   Lord Tally (Mult Cap): the Marble Pin adds 35 and the Coffer Pin 5 + 5 for every $5
##            held when they fall; Heirloom adds 60 Value and costs 2 Mult; Coronation
##            ×1.5 on a strike; Spearhead and Precedence pay exactly when the head pin
##            leads.
##   The Herald (Court Order): the Scepter Ball, armed by a tap, adds 30 exactly when
##            the head pin leads.
##   The champion (One and Done and Court Order): Coronation's ×2 more under One and
##            Done on a strike.
## Every bank equals an independent resolution (the rules' loadout and context, the
## money held). Run with --fixed-fps 60.
const POOL := ["pin.marble", "pin.coffer", "ball.scepter", "pin_mod.spearhead", "charm.precedence", "charm.heirloom", "charm.coronation"]
var lines_seen: Array = []
var led_checked := 0 # frames where Spearhead and Precedence were judged against the first pin down
var scepter := "" # a Scepter Ball card's uid, once in the deck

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
	_check(lab.content.id == "royal_c29", "the C29 fixture League is loaded")
	var ids: Array = lab.content.catalogue.items.map(func(i): return i.id)
	_check(POOL.all(func(id): return id in ids), "the fixture's catalogue keeps Royal's opening pool")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_fixture_run()
	await _tally_pool()
	await _herald_pool()
	await _champion_pool()
	_check(led_checked > 0, "Spearhead and Precedence were judged in %d frames" % led_checked)
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C31_OK")
	quit(0 if failures.is_empty() else 1)

func _fixture_run() -> void:
	var run = lab.run
	run.rack[7] = {"item_id": "pin.marble", "paid": 6, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[3] = {"item_id": "pin.coffer", "paid": 5, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[1].mod = "pin_mod.spearhead"
	run.rack[1].mod_paid = 7
	run.charms = [Inventory._entry("charm.pin_counter", 5), Inventory._entry("charm.pin_counter", 5), Inventory._entry("charm.precedence", 4),
		Inventory._entry("charm.heirloom", 6), Inventory._entry("charm.coronation", 6)]
	run.money = 30
	print("J03C31 fixture: Marble Pin at 7, Coffer Pin at 3, Spearhead on pin 1, two Pin Counters, Precedence, Heirloom and Coronation, $30 held")

func _tally_pool() -> void:
	await _to_boss("Division 1")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Lord Tally's match ready")
	_check(lab.division.rules() == ["boss_rule.mult_cap"], "Lord Tally plays Mult Cap")
	lines_seen.clear()
	var held: int = lab.run.money
	var frame := await _pool_frame([STRIKE], "Lord Tally strike")
	await _capture("c31_lord_tally")
	var coffer_down: bool = frame.reports.any(func(r): return 3 in r.roll_result.fallen_positions)
	var coffer := 5 + 5 * mini(floori(held / 5.0), 10)
	_check(not coffer_down or (frame.lines.any(func(l): return l.contains("Coffer Pin +5 Value")) and frame.lines.any(func(l): return l.contains("Coffer Pin +%d Value (%d × +5 for every $5 held)" % [coffer - 5, (coffer - 5) / 5]))),
		"the Coffer Pin adds 5 and %d more with $%d held, and the log counts the purse" % [coffer - 5, held])
	_check(frame.result.category != "strike" or (float(frame.result.mult) == 30.0 and frame.lines.any(func(l): return l.begins_with("Mult Cap: Mult is held at 30"))), "the strike's Mult is held at 30")
	var marble_down: bool = frame.reports.any(func(r): return 7 in r.roll_result.fallen_positions)
	_check(marble_down == frame.lines.any(func(l): return l.contains("Marble Pin +35 Value")), "the Marble Pin adds 35 exactly when it falls (fell: %s)" % str(marble_down))
	_check(frame.lines.any(func(l): return l.contains("Heirloom +60 Value")) and frame.lines.any(func(l): return l.contains("Heirloom −2 Mult")), "Heirloom adds 60 Value and costs 2 Mult")
	_check((frame.result.category == "strike") == frame.lines.any(func(l): return l.contains("Coronation ×1.50 Mult")), "Coronation ×1.5 exactly on a strike")
	await _royal_win("Lord Tally", STRIKE, frame)

func _herald_pool() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Herald's match ready")
	_check(lab.division.rules() == ["boss_rule.court_order"], "the Herald plays Court Order")
	# Fixture (logged): the deck is two Scepter Ball cards for this match.
	var run = lab.run
	var kept: Dictionary = run.cards.duplicate(true)
	for key in run.cards.keys(): run.cards.erase(key)
	for i in 2:
		_check(run.place("ball.scepter", 0, "card:new").is_empty(), "a Scepter Ball card joins the deck")
	scepter = run.cards.keys()[0]
	lab.equipment.sync(run.deck_cards())
	for uid in run.cards:
		if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)
	lab._refresh_hand()
	print("J03C31 fixture: the deck is two Scepter Balls, dealt into the hand (%s)" % str(run.cards.keys()))
	lines_seen.clear()
	var frame := await _pool_frame([CROWN_STRIKE], "the Herald, the Scepter Ball")
	var led := Builder.first_fallen(frame.reports[0].knockdown_log) == 1
	_check(led == frame.lines.any(func(l): return l.contains("Scepter Ball +30 Value")), "the Scepter Ball adds 30 exactly when the head pin leads (head first: %s)" % str(led))
	_check(led, "the measured line leads with the head pin")
	await _capture("c31_herald")
	await _royal_win("the Herald", CROWN_STRIKE, frame)
	_check(lines_seen.any(func(l): return l.contains("Spearhead +30 Value")) and lines_seen.any(func(l): return l.contains("Precedence +5 Mult")), "Spearhead and Precedence paid on a frame led by the head pin")
	# Fixture (logged): the run's own deck back.
	for key in run.cards.keys(): run.cards.erase(key)
	for key in kept: run.cards[key] = kept[key]
	scepter = ""
	print("J03C31 fixture: the run's own deck restored")
func _champion_pool() -> void:
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	_check(lab.division.rules() == ["boss_rule.one_and_done", "boss_rule.court_order"], "the champion plays One and Done and Court Order")
	lines_seen.clear()
	var frame := await _pool_frame([CROWN_STRIKE], "the champion strike")
	await _capture("c31_champion")
	_check(frame.result.category != "strike" or frame.lines.any(func(l): return l.contains("Coronation ×2 Mult") and l.contains("under One and Done")),
		"Coronation adds ×2 more on a strike under One and Done")
	await _royal_win("the champion", CROWN_STRIKE, frame)
	_check(lines_seen.any(func(l): return l.contains("Coronation ×2 Mult")), "Coronation's One and Done ×2 was seen")

## Every frame of the run goes through here (the wins too).
func _royal_frame(shots: Array, label: String) -> Dictionary:
	return await _pool_frame(shots, label)

## Arms a Scepter Ball when one is in the hand (a real tap), throws, and checks the bank
## against an independent resolution; judges Spearhead and Precedence against the
## frame's first pin down.
func _pool_frame(shots: Array, label: String) -> Dictionary:
	if not scepter.is_empty():
		await _aim()
		var armed := false
		for uid in lab.run.cards:
			var button = lab.card_hand.button_for(uid)
			if button != null and not armed:
				if lab.armed_ball != uid:
					await _tap(button)
				armed = lab.armed_ball == uid
		_check(armed, "%s: a Scepter Ball is armed" % label)
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	_check(int(context.get("money", -1)) == lab.run.money, "%s: the frame's context holds the run's money ($%d)" % [label, lab.run.money])
	var before: int = lab.history.size()
	await _throw(shots[0])
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		await _aim()
		await _throw(CLEANUP)
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var extras := {}
	for roll in lab.frame_tactics:
		extras[int(roll)] = lab.frame_tactics[roll]
	var built := Builder.build(loadout, lab.content.catalogue, reports, extras, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(s): return String(s.text))
	lines_seen.append_array(lines)
	print("J03C31 %s lines: %s" % [label, str(lines.filter(func(l): return ["Coffer", "Marble", "Scepter", "Spearhead", "Precedence", "Heirloom", "Coronation"].any(func(n): return l.contains(n))))])
	var first := int(expected.get("facts", {}).get("first_fallen", 0))
	if lab.run.rack[1].mod == "pin_mod.spearhead":
		led_checked += 1
		_check((first == 1) == lines.any(func(l): return l.contains("Spearhead +30 Value")), "%s: Spearhead pays exactly when its pin (1) falls first (first %d)" % [label, first])
		_check((first == 1) == lines.any(func(l): return l.contains("Precedence +5 Mult")), "%s: Precedence pays exactly when the head pin falls first (first %d)" % [label, first])
	print("J03C31 %s: category=%s banked=%d expected=%d value=%s mult=%s first=%d rolls=%d money=%d" % [label, scored.result.category, scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), first, reports.size(), int(context.get("money", 0))])
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines}

func _capture(label: String) -> void:
	print("J03C31 %s lab=%s rules=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
