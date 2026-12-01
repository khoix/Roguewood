extends "res://tests/salvage_c23_journey.gd"
## J03C25 (E18-C25, DC-S3): Salvage's six initial Charms in the real game, on the C20
## fixture League (--content=salvage_c20; its rack has Tin pins at 7 and 10). The
## Charms are not offered yet (shop weight 0 until E22-L03), so a logged fixture step
## puts them in the run: an Iron Pin at 1, Spread on 5 (linked to 9), and the Charm
## row Scrap Dealer, Tin Tally, Cast Iron, Workshop, Bare Metal.
## Then real input:
##   the first shop: a deck card is sold through the Sell sheet (real taps), and Scrap
##            Dealer pays $2 on top of its value;
##   Miser Moll and Grimewell: Tin Tally, Cast Iron and Workshop score; Bare Metal stays
##            silent while Spread is on the rack;
##   the champion: Rust takes Spread off, and Bare Metal doubles the bare frame.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const CHARMS := ["charm.scrap_dealer", "charm.tin_tally", "charm.cast_iron", "charm.workshop", "charm.bare_metal"]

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
	run.rack[1] = {"item_id": "pin.iron", "paid": 5, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[5].mod = "pin_mod.spread"
	run.mod_links[5] = 9
	run.charms = CHARMS.map(func(id): return {"item_id": id, "paid": 4, "mod": "", "mod_paid": 0, "growth": 0})
	print("J03C25 fixture: Iron Pin at 1, Spread on 5 linked to 9, Charms %s" % str(CHARMS))
	await _sale()
	await _moll_charms()
	await _grimewell_charms()
	await _champion_charms()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C25_OK")
	quit(0 if failures.is_empty() else 1)

## The opener, then a sale in the first shop through the Sell sheet.
func _sale() -> void:
	await _strike_out()
	await _to_shop("Division 1 opener")
	var run = lab.run
	var uid: String = run.cards.keys()[0]
	var ref := "card:" + uid
	var before: int = run.money
	var value: int = run.sale_value(ref)
	var tile: Button = lab.shop_panel.sell_button(ref)
	_check(tile != null, "the deck card has a Sell tile")
	if tile == null: return
	await _tap(tile)
	await process_frame
	await _tap(lab.shop_panel.sell_confirm)
	await process_frame
	_check(not run.cards.has(uid) and run.money == before + value + 2, "the sale pays its $%d and Scrap Dealer's $2 ($%d → $%d)" % [value, before, run.money])
	_check(run.ledger.any(func(row): return row.kind == "item_income" and row.item_id == "charm.scrap_dealer"), "the ledger names Scrap Dealer")
	await _leave_shop()
	await _strike_out()
	await _to_shop("Division 1 feature")
	await _leave_shop()
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Miser Moll's introduction")

func _moll_charms() -> void:
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Miser Moll's match ready")
	lines_seen.clear()
	await _win("Miser Moll")
	_check(lines_seen.any(func(l): return l.contains("Tin Tally +6 Mult")), "Tin Tally adds +3 for each Tin pin down")
	_check(lines_seen.any(func(l): return l.contains("Cast Iron +4 Mult")), "Cast Iron adds +4 for the Iron Pin")
	_check(lines_seen.any(func(l): return l.contains("Workshop +2 Mult")), "Workshop adds +2 for the modified pin")
	_check(not lines_seen.any(func(l): return l.contains("Bare Metal")), "Bare Metal is silent with Spread on the rack")

func _grimewell_charms() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Grimewell's match ready")
	lines_seen.clear()
	await _win("Grimewell")
	_check(lines_seen.any(func(l): return l.contains("Workshop +2 Mult")) and not lines_seen.any(func(l): return l.contains("Bare Metal")), "Workshop scores and Bare Metal stays silent under Dull Pins")

func _champion_charms() -> void:
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	lines_seen.clear()
	await _win("the champion")
	_check(lines_seen.any(func(l): return l.contains("Bare Metal ×2 Mult (nothing modified)")), "under Rust the frame is bare and Bare Metal doubles it")
	_check(not lines_seen.any(func(l): return l.contains("Workshop")), "and Workshop has nothing to count")
