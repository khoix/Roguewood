extends "res://tests/salvage_c23_journey.gd"
## J03C27 (E18-C27, DC-S4b): Salvage's last tactical cards and its two shop upgrades,
## in the real game on the C20 fixture League (--content=salvage_c20). The items are
## not offered yet (shop weight 0 until E22-L03), so logged fixture steps put them in
## reach: Brass Caps on 3 and 8 and a Keystone on 7 before Division 1; the two upgrades
## stocked in the first shop (weight 1, as E22-L03 will) with $30; and each tactical
## card dealt into a hand.
## Then real input:
##   the first shop: the Repair Bench is bought and its spot (3) picked on the rack map;
##            the Scrap Stall is bought, and the Keystone sold off the 7-pin alone
##            through the Sell sheet;
##   Miser Moll: Strip and Refit moves the Brass Cap from 8 to 1 (two picks on the
##            tactic sheet), and pin 1 scores it;
##   Grimewell (Grit): Elbow Grease is armed and thrown; the roll weighs ×1.5;
##   the champion (Rust): the bench's Brass Cap on 3 scores, the one moved to 1 does not.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const Upgrades = preload("res://src/rules/upgrades.gd")
const BATCH := ["consumable.strip_and_refit", "consumable.elbow_grease", "shop_upgrade.repair_bench", "shop_upgrade.scrap_stall"]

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
	_check(BATCH.all(func(id): return id in ids), "the fixture's catalogue keeps the four")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	var run = lab.run
	run.rack[3].mod = "pin_mod.brass_cap"
	run.rack[8].mod = "pin_mod.brass_cap"
	run.rack[7].mod = "pin_mod.keystone"
	run.rack[7].mod_paid = 8
	print("J03C27 fixture: Brass Caps on 3 and 8, a Keystone on 7 ($8 paid)")
	await _strike_out()
	await _to_shop("Division 1 opener")
	await _first_shop()
	await _leave_shop()
	await _strike_out()
	await _to_shop("Division 1 feature")
	await _leave_shop()
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Miser Moll's introduction")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Miser Moll's match ready")
	await _refit()
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Grimewell's match ready")
	await _grease()
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	lines_seen.clear()
	await _win("the champion")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 3 Brass Cap")), "under Rust the Repair Bench's Brass Cap on 3 works")
	_check(not lines_seen.any(func(l): return l.begins_with("Pin 1 Brass Cap")), "the Brass Cap moved to 1 is switched off")
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C27_OK")
	quit(0 if failures.is_empty() else 1)

func _confirm_choice(index: int) -> void:
	await _tap(lab.shop_panel.choice_button(index))
	await process_frame
	if lab.shop_panel.choice_sheet.visible:
		await _tap(lab.shop_panel.choice_confirm)
		await process_frame

func _first_shop() -> void:
	var run = lab.run
	run.credit(30, "fixture: journey budget")
	run.item("shop_upgrade.repair_bench").pool_weight = 1 # as E22-L03 will stock them
	run.item("shop_upgrade.scrap_stall").pool_weight = 1
	var license: int = lab.shop.offers.find(lab.shop.offers.filter(func(o): return o.slot == lab.shop.LICENSE).front()) if lab.shop.offers.any(func(o): return o.slot == lab.shop.LICENSE) else -1
	_check(license >= 0, "the shop has a License offer")
	if license < 0: return
	lab.shop.offers[license].item_id = "shop_upgrade.repair_bench"
	lab.shop.offers[license].sold = false
	lab.shop.offers[license].price = 6
	lab.shop.offers[0].item_id = "shop_upgrade.scrap_stall"
	lab.shop.offers[0].sold = false
	lab.shop.offers[0].price = 4
	lab._refresh_shop()
	print("J03C27 fixture: Repair Bench on the License offer ($6), Scrap Stall on offer 0 ($4), $30 granted")
	await _tap(lab.shop_panel.button_for_offer(license))
	await process_frame
	_check(Upgrades.owned(run, "mend_spot") and lab._choice.get("kind", "") == "mend" and lab.shop_panel.choice_sheet.visible, "bought, the Repair Bench asks for its spot on the rack map")
	var three: int = lab._choice.get("targets", []).find("rack:3")
	if three < 0: return
	await _confirm_choice(three)
	_check(run.mended_spot == 3 and run.loadout().get("mended_spots", []) == [3], "the bench mends the 3-pin's spot")
	await _tap(lab.shop_panel.button_for_offer(0))
	await process_frame
	_check(Upgrades.owned(run, "sell_mods"), "the Scrap Stall is bought")
	var ref := "mod-rack:7"
	var tile: Button = lab.shop_panel.sell_button(ref)
	_check(tile != null, "the Sell sheet offers the Keystone on its own")
	if tile == null: return
	var before: int = run.money
	var value: int = run.sale_value(ref)
	var pin: String = run.rack[7].item_id
	await _tap(tile)
	await process_frame
	await _tap(lab.shop_panel.sell_confirm)
	await process_frame
	_check(run.rack[7].item_id == pin and run.rack[7].mod == "" and run.money == before + value and lab.shop_message == "Sold Keystone off the 7-pin for $%d." % value,
		"sold for $%d; the 7-pin stays, bare (%s, $%d → $%d, %s)" % [value, str(run.rack[7]), before, run.money, lab.shop_message])

## Deals a tactical card into the hand (a logged fixture step); returns its uid.
func _deal(item_id: String) -> String:
	var run = lab.run
	var before: Array = run.cards.keys()
	_check(run.place(item_id, 0, "card:new").is_empty(), "%s joins the deck" % item_id)
	var uid := ""
	for key in run.cards:
		if key not in before: uid = key
	lab.equipment.sync(run.deck_cards())
	lab.equipment.hand.append(uid)
	lab._refresh_hand()
	print("J03C27 fixture: %s (%s) dealt into the hand" % [item_id, uid])
	await process_frame
	return uid

func _refit() -> void:
	var uid := await _deal("consumable.strip_and_refit")
	var button = lab.card_hand.button_for(uid)
	_check(button != null, "Strip and Refit is in the hand")
	if button == null: return
	await _tap(button)
	await process_frame
	_check(lab.state == "tactic" and lab.pins_view.picking and not lab.tactic_sheet.visible and lab.pins_view.title.text.contains("Which pin's modification moves?"), "it asks which modification moves, on the Pins view")
	if lab.pins_view.tile("Pin_8") == null or lab.pins_view.tile("Pin_8").disabled: return
	await _tap(lab.pins_view.tile("Pin_8"))
	await _tap(lab.pins_view.choose_button)
	await process_frame
	_check(lab.pins_view.title.text.contains("Move Brass Cap from pin 8 to which pin?"), "then where to")
	if lab.pins_view.tile("Pin_1") == null or lab.pins_view.tile("Pin_1").disabled: return
	await _tap(lab.pins_view.tile("Pin_1"))
	await _tap(lab.pins_view.choose_button)
	await process_frame
	await process_frame
	_check(lab.run.rack[1].mod == "pin_mod.brass_cap" and lab.run.rack[8].mod == "", "the Brass Cap is now on pin 1")
	lines_seen.clear()
	await _win("Miser Moll")
	_check(lines_seen.any(func(l): return l.contains("Strip and Refit: Brass Cap moved from pin 8 to pin 1.")), "the frame's log names the move")
	_check(lines_seen.any(func(l): return l.begins_with("Pin 1 Brass Cap")) and not lines_seen.any(func(l): return l.begins_with("Pin 8 Brass Cap")), "pin 1 scores it, pin 8 no longer")

func _grease() -> void:
	_check(lab.lane.lane_condition == Lane.GRIT, "Grimewell plays Grit")
	var uid := await _deal("consumable.elbow_grease")
	var button = lab.card_hand.button_for(uid)
	_check(button != null, "Elbow Grease is in the hand")
	if button == null: return
	await _tap(button)
	await process_frame
	_check(lab.armed_tactical == uid and is_equal_approx(float(lab.card_rules().get("mass_scale", 0.0)), 1.5), "armed, the next throw weighs ×1.5")
	await _win("Grimewell")
	_check(not lab.equipment.options().any(func(o): return o.uid == uid) and not lab.run.cards.has(uid), "thrown with the first roll, it is spent")
