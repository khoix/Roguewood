extends "res://tests/shop_notes_journey.gd"
## JUI94 (UI-94, owner's play notes 2026-12-07), in the real game (House League): the
## Inventory's Charm tiles show the Charm's name only, no sale price (that is on the
## tap-to-sell sheet), and the name fits its tile: it breaks only between words, a word
## too long for the tile shrinks the text instead ("Patient Investo / r" before), and the
## lines fit below the icon. Checked in portrait, on a narrow phone and in landscape.
## A logged fixture step gives the run five Charms with the longest names.
const LONG := ["charm.patient_investor", "charm.consolation_prize", "charm.split_specialist", "charm.straight_money", "charm.corner_pockets"]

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
	lab.run.charms = LONG.map(func(id): return {"item_id": id, "paid": 6, "mod": "", "mod_paid": 0, "growth": 0})
	print("JUI94 fixture: Charms %s" % str(LONG))
	await _header()
	await _tap(lab.shop_panel.sell_open)
	await _wait_for(func(): return lab.shop_panel.sell_sheet.visible, "the Inventory sheet")
	for size in [Vector2i(PORTRAIT), Vector2i(390, 844), Vector2i(844, 390)]:
		root.size = size
		for i in 6: await process_frame
		lab._refresh_shop()
		for i in 6: await process_frame
		_tiles("%dx%d" % [size.x, size.y])
		await _capture("ui94_%dx%d" % [size.x, size.y])
	await _tap(lab.shop_panel.sell_close)
	await _wait_for(func(): return not lab.shop_panel.sell_sheet.visible, "the Inventory closes")
	for i in 10: await process_frame # deferred focus restores run before quit
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_UI94_OK")
	quit(0 if failures.is_empty() else 1)

func _tiles(label: String) -> void:
	var shop = lab.shop_panel
	var tiles: Array = shop.charm_row.get_children().filter(func(c): return c is Button and String(c.name).begins_with("Sell_charm") and not c.is_queued_for_deletion())
	_check(tiles.size() == LONG.size(), "%s: five Charm tiles (%d)" % [label, tiles.size()])
	for tile in tiles:
		var owned: Dictionary = shop._sellables.get(String(tile.get_meta("ref", "")), {})
		var name := String(owned.get("name", ""))
		_check(tile.text == name and not tile.text.contains("$"), "%s: %s shows its name only (%s)" % [label, name, tile.text.c_escape()])
		_check(tile.autowrap_mode == TextServer.AUTOWRAP_WORD, "%s: %s breaks only between words" % [label, name])
		var font: Font = tile.get_theme_font("font")
		var size: int = tile.get_theme_font_size("font_size")
		var normal: StyleBox = tile.get_theme_stylebox("normal")
		var room: float = tile.size.x - normal.get_minimum_size().x
		var widest := 0.0
		for word in name.split(" ", false): widest = maxf(widest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
		_check(widest <= room, "%s: every word of %s fits the tile (%.0f of %.0f at %dpx)" % [label, name, widest, room, size])
		var lines: float = font.get_multiline_string_size(name, HORIZONTAL_ALIGNMENT_CENTER, room, size, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND).y
		var icon: float = minf(float(tile.get_theme_constant("icon_max_width")), room)
		_check(tile.size.is_equal_approx(tile.custom_minimum_size), "%s: %s keeps its tile size (%s)" % [label, name, str(tile.size)])
		_check(icon + lines <= tile.size.y - normal.get_minimum_size().y + 2.0, "%s: %s fits below its icon (%.0f + %.0f in %.0f)" % [label, name, icon, lines, tile.size.y])
