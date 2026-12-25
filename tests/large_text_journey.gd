extends "res://tests/slice_journey.gd"
## JLARGE (W21-4, TEXT-2; owner, 2026-12-24: "Make the new lettering and larger text part
## of an accessibility game setting you can toggle."): the Larger Text switch, in the
## real game (House League).
##   1 it is off on a new device; the Clubhouse menu's Game Settings turns it on, and it
##     changes what is on the screen at once;
##   2 with it on, no text a player can see is under the floor (about 13 points on an
##     iPhone) or cut short, in both orientations: the Clubhouse's pages, the menus, the
##     aim, the hold view, the pins, the frame review, the second roll, the shop, its
##     Inventory and an offer. Card faces are measured as they are drawn;
##   3 upright, the panel naming the boss opens the rules (the bar has no badge);
##   4 the menu of a run turns it off and on again; off, every size and place is what it
##     was before;
##   5 it is still on after a restart, and off again it leaves the Clubhouse as it began.
## Text drawn as part of a picture (signs, the trophies' plates, the effects' glyphs) is
## not a control and is not measured.
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const LANDSCAPE := Vector2i(844, 390)
const PHONE := Vector2i(390, 844)
const MIN_POINTS := 12.8

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PHONE
	await _open_game()
	_check(not UiTheme.large and scene.throw_settings.get("large_text", false) == false, "a new device has Larger Text off")
	var club := _snapshot()
	var club_sizes := _sizes()
	await _club_switch(true)
	_check(UiTheme.large and scene.throw_settings.large_text and scene.club_large_text.button_pressed and scene.large_text_entry.button_pressed, "the Clubhouse's switch turns it on, and both menus show it")
	await _both("club_settings")
	scene.close_club_menu()
	_check(_snapshot() != club, "the Clubhouse changes at once")
	await _club_pages()
	await _match()
	await _shop()
	await _restart(club_sizes)
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_JLARGE_OK")
	quit(0 if failures.is_empty() else 1)

func _open_game() -> void:
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.screen == "menu" and scene.enter.is_visible_in_tree(), "the Clubhouse")
	await _still()

func _still(frames: int = 8) -> void:
	for i in frames: await process_frame

func _club_switch(on: bool) -> void:
	await _tap(scene.club_menu_button)
	await _wait_for(func(): return scene.club_menu.visible, "the Clubhouse menu")
	await _focus_accept(scene.club_menu_list.get_node("ClubGameSettings"))
	await _wait_for(func(): return scene.club_settings_list.visible, "its Game Settings")
	if UiTheme.large != on: await _focus_accept(scene.club_large_text)
	await _still()

func _club_pages() -> void:
	for tab in scene.clubhouse.tab_buttons:
		await _focus_accept(scene.clubhouse.tab_buttons[tab])
		await _still(20)
		await _both("club_%s" % String(tab).to_lower())
	await _focus_accept(scene.clubhouse.tab_buttons.values()[0])

func _match() -> void:
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close)
	await _both("menu_settings")
	# Off and on again from the run's own menu: everything goes back where it was.
	await _focus_accept(scene.large_text_entry)
	await _focus_accept(scene.resume)
	await _still()
	_check(not UiTheme.large and not scene.throw_settings.large_text, "the run's menu turns it off")
	var plain := _snapshot()
	await _toggle_in_run()
	_check(UiTheme.large and _snapshot() != plain, "and on again, in the middle of a match")
	await _toggle_in_run()
	_same(plain, _snapshot(), "in a match")
	await _toggle_in_run()
	await _both("aim")
	root.size = PHONE
	await _still()
	_check(not lab.hud.badge.is_visible_in_tree() and not lab.hud.rule_panel.visible, "upright the bar has no rule badge")
	await _tap(lab.panels.rival)
	await _still()
	_check(lab.hud.rule_panel.visible, "a tap on the boss's panel opens the rules")
	await _measure("rules")
	await _tap(lab.hud.rule_panel)
	await _still()
	_check(not lab.hud.rule_panel.visible, "and a tap on them closes them")
	await _throw(LEAVE)
	await _aim()
	await _both("second_roll")
	await _throw(LEAVE)
	await _wait_for(func(): return lab.state in ["scoring", "frame_done"], "the frame review", ROLL_FRAMES)
	if lab.state == "scoring": await _focus_accept(lab.score_panel)
	await _wait_for(func(): return lab.state == "frame_done", "frame done", ROLL_FRAMES)
	await _still()
	await _both("review")
	if not lab.scored_frames[-1].match_over:
		await _focus_accept(lab.next_rack)
		await _strike_out()

func _toggle_in_run() -> void:
	await _focus_accept(scene.large_text_entry)
	await _focus_accept(scene.resume)
	await _still()

func _shop() -> void:
	await _to_shop("first")
	await _still()
	var shop = lab.shop_panel
	await _both("shop")
	for dimensions in [LANDSCAPE, PHONE]: # opened in each, as a player turning the phone would
		root.size = dimensions
		await _still(12)
		shop.button_for_offer(0).grab_focus()
		await _action("ui_accept")
		await _still()
		_check(shop.offer_sheet.visible and scene.get_viewport_rect().encloses(shop.offer_sheet.get_global_rect()), "the offer fits the screen (%s)" % shop.offer_sheet.get_global_rect())
		await _measure("offer" + ("_wide" if dimensions == LANDSCAPE else ""))
		await _focus_accept(shop.offer_back)
	# Five Charms with long names, by a logged fixture: none is broken mid-word.
	for item in ["charm.coronation", "charm.metronome", "charm.afterimage", "charm.finisher", "charm.lone_survivor"]:
		if lab.run.charms.size() < 5: _check(lab.run.place(item, 0, "charm:new").is_empty(), "fixture: " + item)
	print("JLARGE fixture: five Charms")
	lab._refresh_shop()
	await _focus_accept(shop.sell_open)
	await _still()
	await _both("inventory")
	await _focus_accept(shop.sell_close)

func _restart(club: Dictionary) -> void:
	scene.exit_to_clubhouse()
	await _still()
	scene.save_settings()
	scene.queue_free()
	await _still()
	await _open_game()
	_check(UiTheme.large and scene.club_large_text.button_pressed, "it is still on after a restart")
	await _measure("restarted")
	await _club_switch(false)
	_check(not UiTheme.large, "and the switch turns it off")
	scene.close_club_menu()
	await _still()
	# The run just played adds its Continue and its records; every text the two share is as it was.
	var after := _sizes()
	var shared: Array = after.keys().filter(func(words): return club.has(words))
	_check(shared.size() > 20, "the Clubhouse has the texts it began with (%d)" % shared.size())
	for words in shared: _check(after[words] == club[words], "off, \"%s\" is %s px again, not %s" % [words.left(40), club[words], after[words]])

## The sizes each text is shown at, by its words.
func _sizes() -> Dictionary:
	var out := {}
	for control in _texts(scene):
		if control is RichTextLabel or control.text.is_empty(): continue
		var sizes: Array = out.get_or_add(control.text, [])
		var px: int = control.get_theme_font_size("font_size")
		if not px in sizes: sizes.append(px)
		sizes.sort()
	return out

## Every text control in the tree: its font size and its rectangle.
func _snapshot() -> Dictionary:
	var out := {}
	for control in _texts(scene):
		out[String(scene.get_path_to(control))] = [control.get_theme_font_size(_key(control)), control.get_global_rect(), control.get_theme_font("font" if not control is RichTextLabel else "normal_font").get_string_size("B7").x]
	return out

func _same(before: Dictionary, after: Dictionary, where: String) -> void:
	var moved: Array = before.keys().filter(func(path): return not after.has(path) or before[path] != after[path])
	_check(moved.is_empty() and after.size() == before.size(), "off again %s, every size and place is what it was (%d of %d differ: %s)" % [where, moved.size(), before.size(),
		str(moved.slice(0, 5).map(func(path): return [path, before[path], after.get(path)]))])

func _key(control: Control) -> String:
	return "normal_font_size" if control is RichTextLabel else "font_size"

func _texts(from: Node) -> Array:
	var found: Array = []
	if from is SubViewport: return found
	if from is Label or from is Button or from is LineEdit or from is RichTextLabel: found.append(from)
	for child in from.get_children(true): found += _texts(child)
	return found

func _both(label: String) -> void:
	for dimensions in [LANDSCAPE, PHONE]:
		root.size = dimensions
		await _still(12)
		await _measure(label + ("_wide" if dimensions == LANDSCAPE else ""))

## Fails on text a player can see that is too small or cut short. A window here is an
## iPhone's screen in points, so what a control's text takes on it is its size in points.
func _measure(label: String) -> void:
	await process_frame
	var view := scene.get_viewport_rect()
	var points := root.get_final_transform().get_scale().y
	var least := INF
	var count := 0
	for control in _texts(scene):
		var words: String = control.text if not control is RichTextLabel else control.get_parsed_text()
		if words.strip_edges().is_empty() or not control.is_visible_in_tree() or not view.intersects(control.get_global_rect()): continue
		if _alpha(control) < 0.05: continue
		var px: int = control.get_theme_font_size(_key(control))
		if control is Button and px <= 1: continue # a card's own words, for a screen reader: its face is measured
		var size: float = px * control.get_global_transform().get_scale().y * points
		count += 1
		least = minf(least, size)
		_check(size >= MIN_POINTS, "%s: \"%s\" shows at %.1f points (%s)" % [label, words.left(40), size, scene.get_path_to(control)])
		if control is Label:
			var cut: bool = control.get_visible_line_count() < control.get_line_count()
			if control.autowrap_mode == TextServer.AUTOWRAP_OFF and (control.clip_text or control.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING):
				cut = cut or control.get_theme_font("font").get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, control.get_theme_font_size("font_size")).x > control.size.x + 1.0
			_check(not cut, "%s: \"%s\" is cut short (%s)" % [label, words.left(60), scene.get_path_to(control)])
	print("JLARGE %s: %d texts, the smallest %.1f points" % [label, count, least])
	await _picture("large_" + label)

func _picture(label: String) -> void:
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK: _check(false, "Cannot capture " + label)

func _alpha(control: CanvasItem) -> float:
	var alpha := control.self_modulate.a
	var at: Node = control
	while at is CanvasItem:
		alpha *= at.modulate.a
		at = at.get_parent()
	return alpha
