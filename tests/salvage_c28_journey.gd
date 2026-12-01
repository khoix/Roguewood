extends "res://tests/salvage_c23_journey.gd"
## J03C28 (E18-C28, DC-S5): Salvage's mastery items and goal counts in the real game, on
## the C20 fixture League (--content=salvage_c20; its rack has Tin pins at 7 and 10). The
## items are not offered yet (E22-L03 binds their goals), so a logged fixture step puts
## them in the run: an Alloy Pin at 1 and an Iron Pin at 4 (four materials with Wood and
## Tin); Shared on 5, a Patch on 6 and Brass Caps on 3, 9 and 10 (five modified pins, all
## beside the Patch); the Charms Mixed Bag, Full Kit, Mended, Rust Proof and Scrap Pile.
## Then real input:
##   the first shop: a deck card is sold through the Sell sheet (one sale this run);
##   Miser Moll: Alloy Pin, Mixed Bag (four materials), Shared (three modified
##            neighbours), Full Kit (five modified pins) and Scrap Pile (one sale) score;
##            Mended and Rust Proof stay silent;
##   the champion (Rust): the Patch keeps all five working, so Mended counts five and
##            Rust Proof doubles; a Rebuild dealt into the hand is armed and thrown.
## The Career tallies a modded strike for every strike, and a Rust strike under Rust.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const CHARMS := ["charm.mixed_bag", "charm.full_kit", "charm.mended", "charm.rust_proof", "charm.scrap_pile"]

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
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	var run = lab.run
	run.rack[1] = {"item_id": "pin.alloy", "paid": 6, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[4] = {"item_id": "pin.iron", "paid": 5, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[5].mod = "pin_mod.shared"
	run.rack[6].mod = "pin_mod.patch"
	for p in [3, 9, 10]: run.rack[p].mod = "pin_mod.brass_cap"
	run.charms = CHARMS.map(func(id): return {"item_id": id, "paid": 6, "mod": "", "mod_paid": 0, "growth": 0})
	print("J03C28 fixture: Alloy Pin at 1, Iron Pin at 4; Shared on 5, Patch on 6, Brass Caps on 3, 9, 10; Charms %s" % str(CHARMS))
	await _strike_out()
	await _to_shop("Division 1 opener")
	var uid: String = run.cards.keys()[0]
	var tile: Button = lab.shop_panel.sell_button("card:" + uid)
	_check(tile != null, "the deck card has a Sell tile")
	if tile != null:
		await _tap(tile)
		await process_frame
		await _tap(lab.shop_panel.sell_confirm)
		await process_frame
	_check(int(lab.frame_context().get("sold_count", 0)) == 1, "one sale this run")
	await _leave_shop()
	await _strike_out()
	await _to_shop("Division 1 feature")
	await _leave_shop()
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Miser Moll's introduction")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Miser Moll's match ready")
	lines_seen.clear()
	await _win("Miser Moll")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 1 Alloy Pin")), "the Alloy Pin scores")
	_check(lines_seen.any(func(l): return l.contains("Mixed Bag +8 Mult")), "Mixed Bag counts four materials")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 5 Shared +24 Value")), "Shared counts three modified neighbours")
	_check(lines_seen.any(func(l): return l.contains("Full Kit ×2 Mult")), "Full Kit doubles with five modified pins")
	_check(lines_seen.any(func(l): return l.contains("Scrap Pile +1 Mult")), "Scrap Pile counts the sale")
	_check(not lines_seen.any(func(l): return l.contains("Mended") or l.contains("Rust Proof")), "Mended and Rust Proof wait for Rust")
	var tally: Dictionary = lab.career.tally.get("counts", {})
	_check(int(tally.get("modded_strikes", 0)) >= 1 and int(tally.get("rust_strikes", 0)) == 0, "the Career counts modded strikes, no Rust strikes yet (%s)" % str(tally))
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Grimewell's match ready")
	await _win("Grimewell")
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	await _champion()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C28_OK")
	quit(0 if failures.is_empty() else 1)

func _champion() -> void:
	var run = lab.run
	var before: Array = run.cards.keys()
	_check(run.place("consumable.rebuild", 0, "card:new").is_empty(), "a Rebuild joins the deck")
	var uid := ""
	for key in run.cards:
		if key not in before: uid = key
	lab.equipment.sync(run.deck_cards())
	lab.equipment.hand.append(uid)
	lab._refresh_hand()
	print("J03C28 fixture: the Rebuild (%s) dealt into the hand" % uid)
	await process_frame
	var button = lab.card_hand.button_for(uid)
	_check(button != null, "the Rebuild is in the hand")
	if button != null:
		await _tap(button)
		await process_frame
		_check(lab.armed_tactical == uid, "armed with the next throw")
	var strikes_before := int(lab.career.tally.get("counts", {}).get("rust_strikes", 0))
	lines_seen.clear()
	await _win("the champion")
	_check(lines_seen.any(func(l): return l.contains("Mended +15 Mult")), "under Rust the Patch keeps five working: Mended +15")
	_check(lines_seen.any(func(l): return l.contains("Rust Proof ×2 Mult")), "Rust Proof doubles")
	_check(lines_seen.any(func(l): return l.contains("Rebuild +15 Mult")), "the Rebuild adds +3 for each of five modified pins")
	_check(int(lab.career.tally.get("counts", {}).get("rust_strikes", 0)) > strikes_before, "the Career counts the Rust strike")
