extends "res://tests/salvage_c23_journey.gd"
## J03C26 (E18-C26, DC-S4a): repair beats Rust, in the real game on the C20 fixture
## League (--content=salvage_c20). The pieces are not offered yet (shop weight 0 until
## E22-L03), so logged fixture steps put them in the run:
##   before Division 1: a Patched Pin at 1 carrying a Brass Cap, a Patch on 6 beside a
##            Keystone on 10, and another Brass Cap on 4 (next to neither);
##   the champion's match: its target is raised so the match plays both frames (then set
##            one point above the first frame's bank, so the second wins it), and a
##            Quick Fix card is dealt into the second frame's hand.
## Then real input:
##   Miser Moll and Grimewell (no Rust): every modification scores;
##   the champion (Rust and Dull Pins), frame 1: the Patched Pin's Brass Cap, the Patch
##            and the Keystone it mends score; the Brass Cap on 4 is switched off;
##   frame 2: the Quick Fix card is tapped and confirmed on the tactic sheet; the badge
##            and the hand's marker say Rust is lifted, and the Brass Cap on 4 scores.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const Tactics = preload("res://src/rules/tactics.gd")
const PIECES := ["pin.patched", "pin_mod.patch", "consumable.quick_fix"]
var lifted := false # the journey's own record of the Quick Fix, for the resolution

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
	var ids: Array = lab.content.catalogue.items.map(func(i): return i.id)
	_check(PIECES.all(func(id): return id in ids), "the fixture's catalogue keeps the repair pieces")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	var run = lab.run
	run.rack[1] = {"item_id": "pin.patched", "paid": 4, "mod": "pin_mod.brass_cap", "mod_paid": 3, "growth": 0}
	run.rack[6].mod = "pin_mod.patch"
	run.rack[10].mod = "pin_mod.keystone"
	run.rack[4].mod = "pin_mod.brass_cap"
	print("J03C26 fixture: Patched Pin at 1 with a Brass Cap, Patch on 6, Keystone on 10, Brass Cap on 4")
	await _strike_out()
	await _to_shop("Division 1 opener")
	await _leave_shop()
	await _strike_out()
	await _to_shop("Division 1 feature")
	await _leave_shop()
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Miser Moll's introduction")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Miser Moll's match ready")
	lines_seen.clear()
	await _win("Miser Moll")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 4 Brass Cap")) and lines_seen.any(func(l): return l.begins_with("Pin 6 Patch +5 Value")),
		"without Rust every modification scores, the Patch's +5 among them")
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Grimewell's match ready")
	await _win("Grimewell")
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	await _champion()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C26_OK")
	quit(0 if failures.is_empty() else 1)

func _expected_rules() -> Array:
	return Tactics.active_rules(lab.division.rules(), [], lifted)

func _champion() -> void:
	_check("boss_rule.rust" in lab.division.rules(), "the champion plays Rust")
	lab.division.current().target = 100000
	print("J03C26 fixture: the champion's target raised to 100000 so the match plays both frames")
	await _focus_accept(lab.next_rack)
	var shot: Array = WARPED_STRIKE if lab.lane.lane_condition == Lane.WARPED_BOARDS else STRIKE
	lines_seen.clear()
	var first := await _rule_frame([shot, CLEANUP], [0.0, 0.0], "the champion, frame 1 (Rust)")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 1 Brass Cap")), "the Patched Pin's Brass Cap works through Rust")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 6 Patch")) and lines_seen.any(func(l): return l.begins_with("Pin 10 Keystone")),
		"the Patch resists Rust and mends the Keystone beside it")
	_check(not lines_seen.any(func(l): return l.begins_with("Pin 4 Brass Cap")), "the Brass Cap on 4, next to neither, is switched off")
	_check(not bool(first.match_over), "the match goes on to its second frame")
	if bool(first.match_over):
		return
	lab.division.current().target = lab.division.match_score + 1
	print("J03C26 fixture: the champion's target set to %d, one above the first frame" % lab.division.current().target)
	await _focus_accept(lab.next_rack)
	await _aim()
	var run = lab.run
	var before: Array = run.cards.keys()
	_check(run.place("consumable.quick_fix", 0, "card:new").is_empty(), "a Quick Fix joins the deck")
	var uid := ""
	for key in run.cards:
		if key not in before: uid = key
	lab.equipment.sync(run.deck_cards())
	lab.equipment.hand.append(uid)
	lab._refresh_hand()
	print("J03C26 fixture: the Quick Fix (%s) dealt into the second frame's hand" % uid)
	await process_frame
	var button = lab.card_hand.button_for(uid)
	_check(button != null, "the Quick Fix is in the hand")
	if button == null:
		return
	await _tap(button)
	await process_frame
	_check(lab.state == "tactic" and lab.tactic_sheet.visible and lab.tactic_sheet.prompt.text.contains("Rust is lifted for the rest of this match"), "tapping it opens the tactic sheet")
	await _tap(lab.tactic_sheet.button(0))
	await process_frame
	await process_frame
	lifted = true
	_check(lab.match_mended and lab.state == "aim", "confirmed: Rust is lifted")
	_check(lab.hud.badge.text.contains("Rust lifted"), "the badge says so: " + lab.hud.badge.text)
	_check(lab.motion.tacticals.marker.text.contains("Quick Fix · Rust lifted · THIS MATCH"), "and the hand's marker")
	_check(not lab.equipment.options().any(func(o): return o.uid == uid), "the card is spent")
	lines_seen.clear()
	var second := await _rule_frame([shot, CLEANUP], [0.0, 0.0], "the champion, frame 2 (Rust lifted)")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 4 Brass Cap")), "with Rust lifted the Brass Cap on 4 scores")
	_check(lines_seen.any(func(l): return l.contains("Quick Fix: Rust lifted for the rest of this match.")), "the frame's log names the Quick Fix")
	_check(bool(second.match_over) and lab.division.outcome != "lost", "the champion is beaten")
