extends "res://tests/salvage_c24_journey.gd"
## AV-S4: real match -> Pro Shop, then explicitly logged presentation stock.
## Does not assert random availability/unlocks, purchase outcomes or activation.
const Assets = preload("res://src/presentation/item_assets.gd")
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
	_check(lab.content.id == "salvage_c20", "C20 fixture loaded")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	while true:
		var frame := await _rule_frame([STRIKE, CLEANUP], [0.0, 0.0], "shop opener")
		if frame.match_over: break
		await _focus_accept(lab.next_rack)
	await _to_shop("AV-S4 opener")
	_check(lab.division.outcome != "lost", "real match earns the Shop")
	var before := JSON.stringify(lab.run.to_dict())
	var original: Array = lab.shop.offers.duplicate(true)
	for id in ["pin.patched", "pin_mod.patch", "consumable.quick_fix", "consumable.strip_and_refit", "consumable.elbow_grease", "shop_upgrade.repair_bench", "shop_upgrade.scrap_stall"]:
		var item: Dictionary = lab.run.item(id)
		var slot: int = lab.shop.LICENSE if id.begins_with("shop_upgrade.") else 0 if id.begins_with("charm.") else 4 if "_mod." in id else 2
		var price: int = lab.shop._price(item, lab.run)
		print("JAVS4S presentation fixture: %s slot=%d price=%d (stock only; no purchase)" % [id, slot, price])
		lab.shop.offers = [{"slot": slot, "item_id": id, "price": price, "sold": false}]
		for portrait in [true, false]:
			root.size = PORTRAIT if portrait else Vector2i(1280, 720)
			lab._refresh_shop()
			for i in 6: await process_frame
			# Raw focused input opens the sheet without the parent's auto-buy helper.
			lab.shop_panel.button_for_offer(0).grab_focus()
			await _action("ui_accept")
			for i in 8: await process_frame
			var panel = lab.shop_panel
			_check(panel.offer_sheet.visible and panel.offer_sheet.modulate.a == 1.0, "native sheet visible: " + id)
			_check(panel.offer_card.item_id == id and not panel.offer_card.art_pending and panel.offer_card.art.texture == Assets.slot(id, "card"), "native Shop displays painted identity: " + id)
			_check(panel.offer_title.text == item.name and panel.offer_price.text == "$%d" % price, "native title/price: " + id)
			var bounds: Rect2 = panel.offer_sheet.get_global_rect()
			_check(scene.get_viewport_rect().grow(1).encloses(bounds), "offer fits viewport: %s (%s in %s)" % [id, bounds, scene.get_viewport_rect()])
			await _capture("s4_shop_" + id.replace(".", "_") + ("_portrait" if portrait else "_landscape"))
			await _focus_accept(panel.offer_back)
			_check(not panel.offer_sheet.visible, "Back closes offer: " + id)
			_check(JSON.stringify(lab.run.to_dict()) == before, "preview leaves inventory/wallet unchanged: " + id)
	lab.shop.offers = original
	lab._refresh_shop()
	_check(lab.shop.offers == original and JSON.stringify(lab.run.to_dict()) == before, "stock restored; run unchanged")
	if failures.is_empty(): print("ROGUEWOOD_SALVAGE_S4_SHOP_OK")
	quit(0 if failures.is_empty() else 1)
