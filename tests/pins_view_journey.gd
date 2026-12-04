extends "res://tests/slice_journey.gd"
## JUI53 (UI-53, owner 2026-12-01): the hand's Pins view and pulling a card up to read
## it, in the real game (House League, the default content). A logged fixture step
## puts a Brass Cap on the 1-pin, a Ruby Pin in reserve 1 and Chalk Grip on a ball card.
## Then real input:
##   the hand's button reads Pins; a tap opens the rack in the shop's triangle (ten
##   tiles, the 1-pin badged) and the reserves; tapping the 1-pin and the reserve shows
##   their descriptions; Close closes it, and the match is still at aim;
##   a hand card pressed and dragged up slides out and grows, its peek strip naming
##   Chalk Grip; let go, it springs back and nothing was played; a plain tap still arms;
##   landscape: the Pins sheet fits the screen.
const HoldPress = preload("res://tests/hold_press.gd")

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
	var run = lab.run
	run.rack[1].mod = "pin_mod.brass_cap"
	run.reserves[0] = {"item_id": "pin.ruby", "paid": 5, "mod": "", "mod_paid": 0, "growth": 0}
	var ball_uid := ""
	for uid in run.cards:
		if lab.run.item(run.cards[uid].item_id).category == "ball":
			ball_uid = uid
			break
	_check(run.place("ball_mod.chalk_grip", 0, "card:" + ball_uid).is_empty(), "Chalk Grip goes on a ball card")
	lab.equipment.hand.erase(ball_uid)
	lab.equipment.hand.push_front(ball_uid) # the modified card is in the hand
	lab._refresh_hand()
	print("JUI53 fixture: Brass Cap on the 1-pin, a Ruby Pin in reserve 1, Chalk Grip on %s (in the hand)" % ball_uid)
	await process_frame
	await _pins()
	await _pull(ball_uid)
	await _landscape()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_UI53_OK")
	quit(0 if failures.is_empty() else 1)

func _pins() -> void:
	var button: Button = lab.card_hand.pins_button
	_check(button.text == "Pins" and button.visible and not button.disabled, "the hand's button reads Pins")
	await _tap(button)
	await process_frame
	var view = lab.pins_view
	_check(view.visible and view.rack_map.get_child_count() == 4 and range(1, 11).all(func(p): return view.tile("Pin_%d" % p) != null), "Pins opens the rack in the shop's triangle")
	_check(view.tile("Pin_1").get_node_or_null("ModificationBadge") != null and view.tile("Pin_1").get_node("ModificationBadge").visible, "the 1-pin carries its modification's badge")
	_check(view.tile("Reserve_1") != null and view.tile("Reserve_2") != null, "and the reserves beside it")
	# UI-70: the reserves read as a bench: a plain thin sea-glass outline, not the rack's frame.
	var reserve: Button = view.tile("Reserve_2")
	var rack_style: StyleBox = view.tile("Pin_7").get_theme_stylebox("normal")
	var bench := reserve.get_theme_stylebox("normal") as StyleBoxFlat
	_check(bench != null and bench.border_width_top == 1 and bench.border_color.is_equal_approx(view.BENCH_LINE) and not (rack_style is StyleBoxFlat and (rack_style as StyleBoxFlat).border_color.is_equal_approx(view.BENCH_LINE))
		and reserve.get_node("Number").get_theme_color("font_color").is_equal_approx(view.UiTheme.SEA_GLASS) and not view.tile("Pin_7").get_node("Number").get_theme_color("font_color").is_equal_approx(view.UiTheme.SEA_GLASS),
		"UI-70: the reserves are framed and numbered unlike the rack")
	var hint: Control = view.detail.get_child(0) if view.detail.get_child_count() > 0 else null
	_check(view.detail.centered and hint is RichTextLabel and (hint as RichTextLabel).text.begins_with("[center]"), "UI-69: the caption is centred")
	await _tap(view.tile("Pin_1"))
	await process_frame
	_check(view.detail.text.contains("The 1-pin: Wood Pin") and view.detail.text.contains("Brass Cap"), "tapping the 1-pin describes it and its Brass Cap: " + view.detail.text)
	# UI-57: the description reads as parts; the Brass Cap is a box of its own.
	for i in 3: await process_frame
	_check(view.detail.blocks().map(func(b): return b.kind).slice(0, 2) == ["heading", "effect"] and view.detail.find_child("Modification", false, false) != null
		and view.sheet.get_global_rect().size.y <= view.get_viewport_rect().size.y, "UI-57: the 1-pin's heading, effect and Brass Cap box, within the screen")
	await _capture("ui57_pin_mod")
	await _tap(view.tile("Reserve_1"))
	await process_frame
	_check(view.detail.text.contains("Reserve 1: Ruby Pin"), "tapping the reserve describes its Ruby Pin")
	var portrait_sheet: Rect2 = view.sheet.get_global_rect()
	_check(view.get_viewport_rect().encloses(portrait_sheet), "portrait: the Pins sheet fits the screen (%s)" % str(portrait_sheet))
	await _capture("ui53_pins")
	_check(lab.state == "aim" and lab.history.is_empty(), "nothing was thrown under the sheet")
	await _tap(view.close_button)
	await process_frame
	_check(not view.visible and lab.state == "aim", "Close closes it; the match waits at aim")

func _pull(uid: String) -> void:
	var card: Control = lab.card_hand.button_for(uid)
	var before: Dictionary = lab.equipment.counts().duplicate(true)
	var armed: String = lab.armed_ball
	var at: Vector2 = await HoldPress.pull(self, card, card.size.y * 0.6, 6, true)
	_check(card.pull > card.size.y * 0.4 and card._face.scale.x > 1.1, "pulled up, the card slides out and grows (%.0f px, ×%.2f)" % [card.pull, card._face.scale.x])
	var peek: Label = card.get_node_or_null("Face/Peek")
	_check(peek != null and peek.visible and peek.text.contains("Chalk Grip"), "its peek strip names Chalk Grip: %s" % (peek.text if peek else "none"))
	if peek != null:
		var strip: Rect2 = peek.get_global_rect()
		_check(strip.position.x >= 0.0 and strip.end.x <= card.get_viewport_rect().size.x, "the peek strip stays on the screen (%s)" % str(strip))
	await _capture("ui53_pull")
	await HoldPress.release(self, at)
	for i in 12: await process_frame
	_check(card.pull == 0.0 and lab.armed_ball == armed and lab.equipment.counts() == before and lab.state == "aim" and not lab.inspector.visible,
		"let go, it springs back and nothing was played or inspected")
	await _tap(card)
	await process_frame
	_check(lab.armed_ball == uid, "a plain tap still arms the card")

func _landscape() -> void:
	root.size = Vector2i(844, 390)
	for i in 6: await process_frame
	var pins: Button = lab.card_hand.pins_button
	_check(view_rect().encloses(pins.get_global_rect()), "landscape: the hand's Pins button is on screen (%s)" % str(pins.get_global_rect()))
	await _tap(pins)
	for i in 3: await process_frame
	var view = lab.pins_view
	var sheet: Rect2 = view.sheet.get_global_rect()
	_check(view.visible and view.get_viewport_rect().encloses(sheet) and view.body.vertical == false, "landscape: the Pins sheet fits the screen (%s)" % str(sheet))
	await _capture("ui53_pins_landscape")
	await _tap(view.close_button)

func view_rect() -> Rect2:
	return lab.get_viewport_rect()
