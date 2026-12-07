extends "res://tests/salvage_c27_journey.gd"
## W17-1 (AV-S4): the Repair Bench's mend and the Scrap Stall's sale on C27's native
## first shop. One cue each, from the action (buying either is quiet); sound follows
## mute, the still cue follows reduced motion and flash, effects off hides it; the
## mended spot is marked on the next rack map; a restored shop replays nothing.
const BENCH = "shop_upgrade.repair_bench"
const STALL = "shop_upgrade.scrap_stall"
var mode := "normal"

func _run() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--upgrades-mode="): mode = arg.trim_prefix("--upgrades-mode=")
	print("JAVS4U mode: " + mode)
	await super._run()

func _set_mode() -> void:
	root.size = Vector2i(1280, 720) if mode == "reduced" else PORTRAIT
	for i in 8: await process_frame
	await _focus_accept(scene.sound_entry)
	if lab.motion.sound.muted != (mode == "muted"): await _focus_accept(lab.motion.sound.mute_button)
	if lab.motion.sound.enabled != (mode != "effects_off"): await _focus_accept(lab.motion.sound.effects_button)
	await _focus_accept(lab.motion.sound.back_button); await _focus_accept(scene.resume)
	await _focus_accept(scene.options)
	if lab.settings.reduced_motion != (mode == "reduced"): await _focus_accept(lab.settings_panel.reduced_motion)
	if lab.settings.reduced_flash != (mode == "flash"): await _focus_accept(lab.settings_panel.reduced_flash)
	await _focus_accept(lab.settings_panel.close); await _focus_accept(scene.resume)
	for i in 4: await process_frame

func _cue_shown(art, id: String, label: String) -> void:
	for i in 6: await process_frame
	var last: Dictionary = art.history[-1] if not art.history.is_empty() else {}
	_check(last.get("id", "") == id and last.get("audio", false) == (mode != "muted"), "%s: one cue, its sound follows mute (%s)" % [label, str(art.history)])
	_check(art.row.visible == (mode != "effects_off") and art.glyph.enabled == (mode != "effects_off"), "%s: the cue shows unless effects are off" % label)
	_check(art.glyph.still == (mode in ["reduced", "flash"]), "%s: still under reduced motion or flash" % label)

func _first_shop() -> void:
	await _set_mode()
	var run = lab.run
	var art = lab.motion.abilities.salvage_s4_shop
	_check(art.history.is_empty() and not art.row.visible, "no upgrade cue on entering the shop")
	run.credit(30, "fixture: journey budget")
	run.item(BENCH).pool_weight = 1
	run.item(STALL).pool_weight = 1
	var license: int = lab.shop.offers.find(lab.shop.offers.filter(func(o): return o.slot == lab.shop.LICENSE).front()) if lab.shop.offers.any(func(o): return o.slot == lab.shop.LICENSE) else -1
	_check(license >= 0, "the shop has a License offer")
	if license < 0: return
	lab.shop.offers[license].item_id = BENCH
	lab.shop.offers[license].sold = false
	lab.shop.offers[license].price = 6
	lab.shop.offers[0].item_id = STALL
	lab.shop.offers[0].sold = false
	lab.shop.offers[0].price = 4
	lab.shop.offers[1].item_id = "pin_mod.brass_cap"
	lab.shop.offers[1].sold = false
	lab.shop.offers[1].price = 3
	lab._refresh_shop()
	print("JAVS4U fixture: Repair Bench ($6), Scrap Stall ($4), a Brass Cap ($3), $30 granted")
	# The Repair Bench: buying it is quiet; picking its spot is the cue.
	await _tap(lab.shop_panel.button_for_offer(license))
	await process_frame
	_check(Upgrades.owned(run, "mend_spot") and lab._choice.get("kind", "") == "mend" and art.history.is_empty(), "the bench is bought quietly and asks for its spot")
	var three: int = lab._choice.get("targets", []).find("rack:3")
	if three < 0: return
	await _confirm_choice(three)
	_check(run.mended_spot == 3, "the bench mends the 3-pin's spot")
	await _cue_shown(art, BENCH, "Repair Bench")
	_check(art.history.size() == 1 and int(art.history[0].details.position) == 3 and art.caption.text.contains("3-pin"), "the bench's cue names the 3-pin")
	await _capture("bench_mend")
	# The Scrap Stall: buying it is quiet; selling a modification on its own is the cue.
	await _tap(lab.shop_panel.button_for_offer(0))
	await process_frame
	_check(Upgrades.owned(run, "sell_mods") and art.history.size() == 1, "the stall is bought quietly")
	var ref := "mod-rack:7"
	var tile: Button = lab.shop_panel.sell_button(ref)
	_check(tile != null, "the Sell sheet offers the Keystone on its own")
	if tile == null: return
	var value: int = run.sale_value(ref)
	await _tap(tile)
	await process_frame
	await _tap(lab.shop_panel.sell_confirm)
	await process_frame
	_check(run.rack[7].mod == "", "the Keystone is sold off the 7-pin")
	await _cue_shown(art, STALL, "Scrap Stall")
	_check(art.history.size() == 2 and int(art.history[1].details.amount) == value and art.caption.text.contains("Keystone") and art.caption.text.ends_with("for $%d" % value),
		"the stall's cue names the Keystone and its $%d" % value)
	await _capture("stall_sale")
	# The next rack map marks the mended spot, and only that one.
	var money: int = run.money
	await _tap(lab.shop_panel.button_for_offer(1))
	await process_frame
	for i in 4: await process_frame
	var marks: Array = lab.shop_panel.choice_map.find_children("MendMark", "", true, false)
	_check(lab.shop_panel.choice_sheet.visible and marks.size() == 1 and String(marks[0].get_parent().get_meta("caption", "")) == "3",
		"the Brass Cap's rack map marks the mended 3-pin (%d marks)" % marks.size())
	await _capture("bench_map")
	await _tap(lab.shop_panel.cancel_choice)
	await process_frame
	_check(run.money == money and art.history.size() == 2, "cancelling the placement is quiet and spends nothing")
	if mode != "normal": return
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu", "saved Clubhouse")
	await _focus_accept(scene.continue_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "shop", "Continue to the shop")
	lab = scene.lab
	for i in 8: await process_frame
	var again = lab.motion.abilities.salvage_s4_shop
	_check(again.history.is_empty() and not again.row.visible and lab.run.mended_spot == 3, "a restored shop keeps the mend and replays no cue")
	await _capture("upgrades_restored")
