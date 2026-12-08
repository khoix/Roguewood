extends "res://tests/royal_c29_journey.gd"
## J03C33 (E18-C33, DC-R4): Royal's seven mastery items and its three goals' metrics in
## the real game, on the C29 fixture League (--content=royal_c29). The items are not
## offered yet (shop weight 0 until E22-L04), and the goals are bound then, so logged
## fixture steps put the items in the run, as if bought:
##   before Division 1: a Throne Pin at the head, a Signet Pin at 3, a Ruby Pin at 7 and
##            a Gold Pin at 10 (the Crown Jewels rack), and Chamberlain, Single Combat,
##            Grace, Regalia and Royal Mint in the Charm row;
##   for Lord Tally's match: the deck is two Orb Ball cards (then restored).
## Then real input, every frame checked against its measured facts:
##   Lord Tally (Mult Cap): the Orb Ball, armed by a tap, adds 3 Mult and Chamberlain
##            ×1.5 exactly when the head pin leads a strike; Regalia adds 25 per material
##            down; Royal Mint pays $1 a material on a strike, at most $3; the Signet
##            Pin adds 60 when its neighbours (1, 2, 5, 6) fall too;
##   the champion (One and Done and Court Order): a roll that leaves pins ends the frame
##            and Grace adds 8 per pin down; a strike earns Single Combat's 100;
##   every frame: the Career's attempt tally counts head_first, one_and_done_strikes and
##            crown_strikes exactly as the frame's facts say.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const POOL := ["ball.orb", "charm.chamberlain", "charm.single_combat", "charm.grace", "pin.signet", "charm.regalia", "charm.royal_mint"]
const METRICS := ["head_first", "one_and_done_strikes", "crown_strikes"]
var lines_seen: Array = []
var counted := {"head_first": 0, "one_and_done_strikes": 0, "crown_strikes": 0} # frames where each metric was judged true
var orb := "" # an Orb Ball card's uid, while the deck holds them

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
	_check(POOL.all(func(id): return id in ids), "the fixture's catalogue keeps the seven")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(not lab.division.practice, "a counted run (not practice)")
	_fixture_run()
	await _tally()
	await _herald()
	await _champion()
	_check(counted.head_first > 0 and counted.one_and_done_strikes > 0 and counted.crown_strikes > 0, "every metric counted at least once: %s" % str(counted))
	_check(lines_seen.any(func(l): return l.contains("Grace +")), "Grace paid on an open frame under One and Done")
	_check(lines_seen.any(func(l): return l.contains("Single Combat +100 Value")), "Single Combat paid on a strike under One and Done")
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C33_OK")
	quit(0 if failures.is_empty() else 1)

func _fixture_run() -> void:
	var run = lab.run
	for spot in {1: "pin.throne", 3: "pin.signet", 7: "pin.ruby", 10: "pin.gold"}.keys():
		run.rack[spot] = {"item_id": {1: "pin.throne", 3: "pin.signet", 7: "pin.ruby", 10: "pin.gold"}[spot], "paid": 6, "mod": "", "mod_paid": 0, "growth": 0}
	run.charms = [Inventory._entry("charm.chamberlain", 8), Inventory._entry("charm.single_combat", 6), Inventory._entry("charm.grace", 5),
		Inventory._entry("charm.regalia", 6), Inventory._entry("charm.royal_mint", 6)]
	print("J03C33 fixture: Throne Pin at 1, Signet Pin at 3, Ruby Pin at 7, Gold Pin at 10; Chamberlain, Single Combat, Grace, Regalia and Royal Mint")

func _tally() -> void:
	await _to_boss("Division 1")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Lord Tally's match ready")
	_check(lab.division.rules() == ["boss_rule.mult_cap"], "Lord Tally plays Mult Cap")
	# Fixture (logged): the deck is two Orb Ball cards for this match.
	var run = lab.run
	var kept: Dictionary = run.cards.duplicate(true)
	for key in run.cards.keys(): run.cards.erase(key)
	for i in 2:
		_check(run.place("ball.orb", 0, "card:new").is_empty(), "an Orb Ball card joins the deck")
	lab.equipment.sync(run.deck_cards())
	for uid in run.cards:
		if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)
	lab._refresh_hand()
	orb = run.cards.keys()[0]
	print("J03C33 fixture: the deck is two Orb Balls, dealt into the hand (%s)" % str(run.cards.keys()))
	lines_seen.clear()
	var frame := await _royal_frame([CROWN_STRIKE], "Lord Tally, the Orb Ball")
	await _capture("c33_lord_tally")
	await _royal_win("Lord Tally", CROWN_STRIKE, frame)
	_check(lines_seen.any(func(l): return l.contains("Orb Ball +3 Mult")), "the Orb Ball paid on a frame led by the head pin")
	for key in run.cards.keys(): run.cards.erase(key)
	for key in kept: run.cards[key] = kept[key]
	orb = ""
	print("J03C33 fixture: the run's own deck restored")

func _herald() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Herald's match ready")
	var frame := await _royal_frame([CROWN_STRIKE], "the Herald")
	await _royal_win("the Herald", CROWN_STRIKE, frame)

func _champion() -> void:
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	_check(lab.division.rules() == ["boss_rule.one_and_done", "boss_rule.court_order"], "the champion plays One and Done and Court Order")
	lines_seen.clear()
	var open := await _royal_frame([LEAVE], "the champion, a roll that leaves pins")
	await _capture("c33_champion_open")
	if not bool(open.match_over):
		await _focus_accept(lab.next_rack)
		var strike := await _royal_frame([CROWN_STRIKE], "the champion strike")
		await _capture("c33_champion_strike")
		open = strike
	await _royal_win("the champion", CROWN_STRIKE, open)

## Every frame of the run goes through here (the wins too): an Orb Ball armed by a tap
## while the deck holds them, the bank against an independent resolution, each item
## judged against the frame's facts, and the Career's tally against the same facts.
func _royal_frame(shots: Array, label: String) -> Dictionary:
	if not orb.is_empty():
		await _aim()
		var armed := false
		for uid in lab.run.cards:
			var button = lab.card_hand.button_for(uid)
			if button != null and not armed:
				if lab.armed_ball != uid:
					await _tap(button)
				armed = lab.armed_ball == uid
		_check(armed, "%s: an Orb Ball is armed" % label)
	var rules: Array = lab.active_rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var tally_before: Dictionary = lab.career.get("tally", {}).get("counts", {}).duplicate()
	var before: int = lab.history.size()
	await _throw(shots[0])
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		_check(not RivalRules.single_roll(rules), "%s: a second roll only without One and Done" % label)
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
	print("J03C33 %s lines: %s" % [label, str(lines.filter(func(l): return ["Orb", "Chamberlain", "Single Combat", "Grace", "Signet", "Regalia", "Royal Mint"].any(func(n): return l.contains(n))))])
	var down: Array = []
	for r in reports: down.append_array(r.roll_result.fallen_positions)
	var category := String(scored.result.category)
	var first := int(expected.get("facts", {}).get("first_fallen", 0))
	var materials: Array = []
	for p in down:
		if String(loadout.pins[p]) not in materials: materials.append(String(loadout.pins[p]))
	var single: bool = RivalRules.single_roll(rules)
	var orb_thrown: bool = reports.any(func(r): return r.launch.ball_id == "ball.orb")
	_check((orb_thrown and first == 1) == lines.any(func(l): return l.contains("Orb Ball +3 Mult")), "%s: the Orb Ball pays exactly when thrown and the head pin leads (first %d)" % [label, first])
	_check((category == "strike" and first == 1) == lines.any(func(l): return l.contains("Chamberlain ×1.50 Mult")), "%s: Chamberlain exactly on a headed strike" % label)
	_check(lines.any(func(l): return l.contains("Regalia +%d Value" % (25 * materials.size()))), "%s: Regalia +%d for %d materials %s" % [label, 25 * materials.size(), materials.size(), str(materials)])
	_check((category == "strike") == lines.any(func(l): return l.contains("Royal Mint +$%d" % mini(materials.size(), 3))), "%s: Royal Mint pays $%d exactly on a strike" % [label, mini(materials.size(), 3)])
	var signet_all: bool = 3 in down and [1, 2, 5, 6].all(func(p): return p in down)
	_check(signet_all == lines.any(func(l): return l.begins_with("Pin 3 Signet Pin +60 Value")), "%s: the Signet Pin's 60 exactly when it and 1, 2, 5, 6 fall" % label)
	var oad: bool = "boss_rule.one_and_done" in rules
	_check((oad and category == "strike") == lines.any(func(l): return l.contains("Single Combat +100 Value")), "%s: Single Combat exactly on a strike under One and Done" % label)
	_check((oad and category == "open" and not down.is_empty()) == lines.any(func(l): return l.contains("Grace +%d Value" % (8 * down.size()))), "%s: Grace +%d exactly on an open frame under One and Done" % [label, 8 * down.size()])
	# The Career's tally against the same facts.
	var tally_after: Dictionary = lab.career.get("tally", {}).get("counts", {})
	var want := {"head_first": 1 if first == 1 else 0, "one_and_done_strikes": 1 if category == "strike" and single else 0, "crown_strikes": 1 if category == "strike" else 0}
	for metric in METRICS:
		var delta := int(tally_after.get(metric, 0)) - int(tally_before.get(metric, 0))
		counted[metric] += want[metric]
		_check(delta == want[metric], "%s: the Career counted %s %d (expected %d)" % [label, metric, delta, want[metric]])
	print("J03C33 %s: category=%s banked=%d expected=%d value=%s mult=%s first=%d rolls=%d materials=%d tally=%s" % [label, category, scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), first, reports.size(), materials.size(), str(METRICS.map(func(m): return int(tally_after.get(m, 0))))])
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines}

func _capture(label: String) -> void:
	print("J03C33 %s lab=%s rules=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
