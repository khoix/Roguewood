extends "res://tests/royal_c29_journey.gd"
## J03C30 (E18-C30, DC-R1): Royal's unlock spine in the real game, on the C29 fixture
## League (--content=royal_c29, whose catalogue keeps Royal's pending items). The six
## are not offered yet (shop weight 0 until E22-L04), so logged fixture steps put them
## in the run, as if bought:
##   before Division 1: a Throne Pin at the head, a Page Pin at 2, a Sash on pin 10, and
##            Bookends alone in the Charm row (both ends at once);
##   at the Herald: a Herald's Call dealt into the hand;
##   after the Herald: the deck becomes one Regent Ball card.
## Then real input:
##   Lord Tally (Mult Cap): the Throne Pin adds its 40 at the head, the Page copies the
##            Throne's Value, Bookends adds +40 Value and ×2 Mult; the Sash pays exactly
##            when pin 10 falls last.
##   The Herald (Court Order): the Herald's Call, armed with a throw that leads with the
##            head pin, doubles the Mult.
##   The champion (One and Done and Court Order): the Regent Ball doubles a strike's Mult.
## Every bank equals an independent resolution (the rules' loadout and context, and the
## tactical card thrown with the roll). Run with --fixed-fps 60.
const SPINE := ["pin.page", "pin.throne", "consumable.heralds_call", "ball.regent", "pin_mod.sash", "charm.bookends"]
var lines_seen: Array = [] # every scored line, for the checks after each boss
var sash_checked := 0 # frames where the Sash was judged against the last pin down
var regent := "" # the Regent Ball card's uid, once in the deck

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
	_check(SPINE.all(func(id): return id in ids), "the fixture's catalogue keeps Royal's six pending items")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_fixture_rack()
	await _tally_spine()
	await _herald_spine()
	await _champion_spine()
	_check(sash_checked > 0, "the Sash was judged in %d frames" % sash_checked)
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C30_OK")
	quit(0 if failures.is_empty() else 1)

func _fixture_rack() -> void:
	var run = lab.run
	run.rack[1] = {"item_id": "pin.throne", "paid": 8, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[2] = {"item_id": "pin.page", "paid": 5, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[10].mod = "pin_mod.sash"
	run.rack[10].mod_paid = 8
	run.charms = [{"item_id": "charm.bookends", "paid": 10, "mod": "", "mod_paid": 0, "growth": 0}]
	print("J03C30 fixture: Throne Pin at 1, Page Pin at 2, Sash on pin 10, Bookends alone in the Charm row")

func _tally_spine() -> void:
	await _to_boss("Division 1")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Lord Tally's match ready")
	_check(lab.division.rules() == ["boss_rule.mult_cap"], "Lord Tally plays Mult Cap")
	lines_seen.clear()
	var frame := await _royal_frame([STRIKE], "Lord Tally strike")
	await _capture("c30_lord_tally")
	await _royal_win("Lord Tally", STRIKE, frame)
	_check(lines_seen.any(func(l): return l.contains("Throne Pin +40 Value") and l.contains("at spot 1")), "the Throne Pin adds +40 at the head spot")
	_check(lines_seen.any(func(l): return l.contains("Page Pin +50 Value") and l.contains("copies pin 1's Value")), "the Page Pin copies the Throne's 50")
	_check(lines_seen.any(func(l): return l.contains("Bookends +40 Value")) and lines_seen.any(func(l): return l.contains("Bookends ×2 Mult")), "Bookends, alone in the row, adds +40 Value and ×2 Mult")

func _herald_spine() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Herald's match ready")
	_check(lab.division.rules() == ["boss_rule.court_order"], "the Herald plays Court Order")
	# Fixture (logged): a Herald's Call dealt into the hand, as if bought.
	var run = lab.run
	var before: Array = run.cards.keys()
	_check(run.place("consumable.heralds_call", 0, "card:new").is_empty(), "a Herald's Call joins the deck")
	var uid := ""
	for key in run.cards:
		if key not in before: uid = key
	lab.equipment.sync(run.deck_cards())
	lab.equipment.hand.append(uid)
	lab._refresh_hand()
	print("J03C30 fixture: a Herald's Call (%s) dealt into the hand" % uid)
	await process_frame
	var button = lab.card_hand.button_for(uid)
	_check(button != null, "the Herald's Call is in the hand")
	if button != null:
		await _tap(button)
		await process_frame
		_check(lab.armed_tactical == uid, "armed with the next throw")
	lines_seen.clear()
	var frame := await _royal_frame([CROWN_STRIKE], "the Herald, the call played")
	var led := Builder.first_fallen(frame.reports[0].knockdown_log) == 1
	_check(led == lines_seen.any(func(l): return l.contains("Herald's Call ×2 Mult")), "the Herald's Call doubles the Mult exactly when the head pin leads (head first: %s)" % str(led))
	_check(led, "the measured line leads with the head pin")
	await _capture("c30_herald")
	await _royal_win("the Herald", CROWN_STRIKE, frame)
	# Fixture (logged): the deck becomes one Regent Ball card.
	for key in run.cards.keys(): run.cards.erase(key)
	_check(run.place("ball.regent", 0, "card:new").is_empty(), "a Regent Ball card joins the deck")
	regent = run.cards.keys()[0]
	print("J03C30 fixture: the deck is one Regent Ball (%s)" % regent)

func _champion_spine() -> void:
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	_check(lab.division.rules() == ["boss_rule.one_and_done", "boss_rule.court_order"], "the champion plays One and Done and Court Order")
	lines_seen.clear()
	var frame := await _royal_frame([CROWN_STRIKE], "the champion, the Regent Ball")
	await _capture("c30_champion")
	await _royal_win("the champion", CROWN_STRIKE, frame)
	_check(lines_seen.any(func(l): return l.contains("Regent Ball ×2 Mult")), "the Regent Ball doubles a strike's Mult")

## Arms the Regent Ball when it is in the hand (a real tap), throws, and checks the bank
## against an independent resolution with the rules' loadout and context and the
## tactical card thrown with the roll; keeps the scored lines and judges the Sash.
func _royal_frame(shots: Array, label: String) -> Dictionary:
	if not regent.is_empty():
		await _aim()
		var button = lab.card_hand.button_for(regent)
		if button != null and lab.armed_ball != regent:
			await _tap(button)
		_check(lab.armed_ball == regent, "%s: the Regent Ball is armed" % label)
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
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
	var last := int(expected.get("facts", {}).get("last_fallen", 0))
	if lab.run.rack[10].mod == "pin_mod.sash" and reports.any(func(r): return 10 in r.roll_result.fallen_positions):
		sash_checked += 1
		_check((last == 10) == lines.any(func(l): return l.contains("Sash +40 Value")), "%s: the Sash pays exactly when pin 10 falls last (last %d)" % [label, last])
	print("J03C30 %s: category=%s banked=%d expected=%d value=%s mult=%s first=%d last=%d rolls=%d tactics=%s" % [label, scored.result.category, scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), Builder.first_fallen(reports[0].knockdown_log) if not reports.is_empty() else -1, last, reports.size(), str(extras)])
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over)}

func _capture(label: String) -> void:
	print("J03C30 %s lab=%s rules=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
