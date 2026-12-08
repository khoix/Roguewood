extends "res://tests/salvage_c23_journey.gd"
## J03C24 (E18-C24, DC-S2): Salvage's second batch in the real game, on the C20 fixture
## League (--content=salvage_c20). The items are not offered yet (shop weight 0 until
## E22-L03), so logged fixture steps put them in the run:
##   before Division 1: an Iron Pin at 1 and a Strongbox on the 10 pin; the deck becomes
##            two Gold Ball cards, one with True Rail, one with Ballast;
##   the first shop: a Spread is put on an offer, then bought with real taps: the offer,
##            the 5 pin on the rack map, Confirm, the 9 pin as its neighbour, Reach.
## Then real input:
##   Miser Moll (Frugal House) on Warped Boards, throwing the True Rail card: the roll
##            carries the drift hold; the Gold Ball's $1 per three pins is kept by the
##            house; the Iron Pin, hit first, adds 8 and 12; Spread adds 10 on 5 and 9.
##   Grimewell (Dull Pins) on Grit, throwing the Ballast card: the roll carries the
##            weight, and the Gold Ball is paid.
##   The champion (Rust and Dull Pins): Rust switches Ballast and Spread off.
## Every bank and payout equals an independent resolution. Run with --fixed-fps 60.
const BATCH := ["ball.gold", "pin.iron", "ball_mod.ballast", "ball_mod.true_rail", "pin_mod.spread", "pin_mod.strongbox"]
var rail := ""
var ballast := ""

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
	_check(BATCH.all(func(id): return id in ids), "the fixture's catalogue keeps the second batch")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_fixture()
	await _division_one_shop()
	await _moll_batch()
	await _grimewell_batch()
	await _champion_batch()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C24_OK")
	quit(0 if failures.is_empty() else 1)

func _fixture() -> void:
	var run = lab.run
	run.rack[1] = {"item_id": "pin.iron", "paid": 5, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[10].mod = "pin_mod.strongbox"
	run.rack[10].mod_paid = 7
	for uid in run.cards.keys(): run.cards.erase(uid)
	run.place("ball.gold", 0, "card:new")
	run.place("ball.gold", 0, "card:new")
	var uids: Array = run.cards.keys()
	rail = uids[0]
	ballast = uids[1]
	run.place("ball_mod.true_rail", 0, "card:" + rail)
	run.place("ball_mod.ballast", 0, "card:" + ballast)
	lab.equipment.sync(run.deck_cards())
	print("J03C24 fixture: Iron Pin at 1, Strongbox on 10, Gold Ball + True Rail (%s), Gold Ball + Ballast (%s)" % [rail, ballast])

## The opener, then Spread bought in the shop with real taps, linked on the rack map.
func _division_one_shop() -> void:
	await _strike_out()
	await _to_shop("Division 1 opener")
	var run = lab.run
	run.credit(20, "fixture: journey budget")
	var slot := 0
	run.item("pin_mod.spread").pool_weight = 1 # as E22-L03 will stock it
	lab.shop.offers[slot].item_id = "pin_mod.spread"
	lab.shop.offers[slot].sold = false
	lab.shop.offers[slot].price = 6
	lab._refresh_shop()
	print("J03C24 fixture: Spread stocked (weight 1, as E22-L03 will) and on offer %d at $6 ($20 granted)" % slot)
	await _focus_accept(lab.shop_panel.button_for_offer(slot))
	await process_frame
	var index: int = lab._choice.get("targets", []).find("rack:5")
	_check(lab.shop_panel.choice_sheet.visible and index >= 0, "Spread is offered for the 5 pin")
	if index < 0: return
	await _tap(lab.shop_panel.choice_button(index))
	await process_frame
	if lab._choice.get("kind", "") != "buy_link" and lab.shop_panel.choice_confirm.visible:
		await _tap(lab.shop_panel.choice_confirm)
		await process_frame
	_check(String(run.rack[5].mod).is_empty() and lab._choice.get("kind", "") == "buy_link", "Spread offered for 5: the rack map asks for its neighbour before it is bought")
	var nine: int = lab._choice.get("targets", []).find("rack:9")
	_check(nine >= 0, "the 9 pin is among the 5 pin's neighbours")
	if nine < 0: return
	await _tap(lab.shop_panel.choice_button(nine))
	await process_frame
	if lab.shop_panel.choice_sheet.visible:
		await _tap(lab.shop_panel.choice_confirm)
		await process_frame
	_check(not lab.shop_panel.choice_sheet.visible and lab._choice.is_empty(), "the purchase closes the rack map: the neighbour is not asked twice")
	_check(run.rack[5].mod == "pin_mod.spread" and int(run.mod_links.get(5, 0)) == 9 and run.loadout().get("pin_mod_links", {}) == {5: 9}, "Spread bought on 5, reaching 9")
	await _leave_shop()
	await _strike_out()
	await _to_shop("Division 1 feature")
	await _leave_shop()
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Miser Moll's introduction")

func _to_arm() -> String:
	if lab.lane.lane_condition == Lane.WARPED_BOARDS: return rail
	if lab.lane.lane_condition == Lane.GRIT: return ballast
	return ""

func _moll_batch() -> void:
	# UI-55 (owner, 2026-12-03): the lane's name fits its chip on a phone in portrait.
	var size_before := root.size
	root.size = Vector2i(390, 844)
	for i in 4: await process_frame
	var chip: Control = lab.hud.intro_facts.find_child("Fact_Lane", false, false)
	var value: Label = chip.find_child("Value", true, false) if chip != null else null
	var width := value.get_theme_font("font").get_string_size(value.text, HORIZONTAL_ALIGNMENT_LEFT, -1, value.get_theme_font_size("font_size")).x if value != null else INF
	_check(value != null and value.text == "Warped Boards" and width <= value.size.x + 0.5 and value.get_theme_font_size("font_size") >= 14,
		"UI-55: Warped Boards fits its chip in portrait (%.0f of %.0f px)" % [width, value.size.x if value != null else 0.0])
	await _capture("ui55_moll_intro_portrait")
	root.size = size_before
	for i in 2: await process_frame
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Miser Moll's match ready")
	_check(lab.division.rules() == ["boss_rule.frugal_house"] and lab.lane.lane_condition == Lane.WARPED_BOARDS, "Miser Moll: Frugal House on Warped Boards")
	lines_seen.clear()
	_check(bool(lab.card_rules({"ball_id": "ball.gold", "mod": "ball_mod.true_rail"}).get("drift_hold", false)), "the True Rail card's roll holds the line")
	await _win("Miser Moll")
	_check(lines_seen.any(func(l): return l.contains("Gold Ball") and l.contains("kept by the house")), "the Gold Ball's payout is kept by the house under Frugal House")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 1 Iron Pin +12 Value")), "the Iron Pin, hit first, adds its +12")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 5 Spread +10 Value")) and lines_seen.any(func(l): return l.begins_with("Pin 9 Spread +10 Value")), "Spread adds +10 on 5 and on 9")

func _grimewell_batch() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Grimewell's match ready")
	_check(lab.lane.lane_condition == Lane.GRIT, "Grimewell plays Grit")
	_check(is_equal_approx(float(lab.card_rules({"ball_id": "ball.gold", "mod": "ball_mod.ballast"}).get("mass_scale", 0.0)), 1.3), "the Ballast card's roll carries the weight")
	lines_seen.clear()
	await _win("Grimewell")
	_check(lines_seen.any(func(l): return l.contains("Gold Ball +$") and not l.contains("kept by the house")), "the Gold Ball pays when no rule keeps it")

func _champion_batch() -> void:
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	_check("boss_rule.rust" in lab.division.rules(), "the champion plays Rust")
	_check(not lab.card_rules({"ball_id": "ball.gold", "mod": "ball_mod.ballast"}).has("mass_scale"), "under Rust the Ballast brings nothing to the roll")
	lines_seen.clear()
	await _win("the champion")
	_check(not lines_seen.any(func(l): return l.contains("Spread")), "Rust switches Spread off")
	_check(lab.run.rack[5].mod == "pin_mod.spread" and int(lab.run.mod_links.get(5, 0)) == 9, "the run keeps Spread and its link")
