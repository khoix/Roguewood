extends "res://tests/slice_journey.gd"
## JTURN (W21-15, gaps G25 to G28): pages that must stay on the screen, in the real game
## (House League), with Larger Text off and on.
##   1 a notice never stands under the Aim Assist panel, from the first frame the panel
##     is back for the second roll (G26);
##   2 turned while it is open, each page is laid out for the new screen and keeps what
##     was picked: the Pins view (read, and asked by a card), a tactical card's sheet, the
##     shop's offer, Inventory, Sell question, placement map and pin manager (G28);
##   3 sideways, every item's offer fits the screen with its buttons (G25).
## The tutorial's last card (G27) is checked where it is played, in JTUT.
const UiTheme = preload("res://src/presentation/house_ui_theme.gd")
const LANDSCAPE := Vector2i(844, 390)
const PHONE := Vector2i(390, 844)
const LONG_NOTICE := "Regular Rack: Every pin stands, and this notice is long enough to need the whole width of the screen when nothing is beside it."

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PHONE
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.screen == "menu" and scene.enter.is_visible_in_tree(), "the Clubhouse")
	await _still()
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	for large in [false, true]:
		if large: await _larger()
		await _pins(large)
		await _tactic(large)
	await _larger()
	await _throw(LEAVE)
	await _notice()
	await _throw(LEAVE)
	await _wait_for(func(): return lab.state in ["scoring", "frame_done"], "the frame review", ROLL_FRAMES)
	if lab.state == "scoring": await _focus_accept(lab.score_panel)
	await _wait_for(func(): return lab.state == "frame_done", "frame done", ROLL_FRAMES)
	if not lab.scored_frames[-1].match_over:
		await _focus_accept(lab.next_rack)
		await _strike_out()
	await _to_shop("first")
	await _still(30)
	for item in ["charm.finisher", "charm.metronome"]:
		_check(lab.run.place(item, 0, "charm:new").is_empty(), "fixture: " + item)
	for large in [false, true]:
		if large: await _larger()
		await _shop(large)
		await _every_offer(large)
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_JTURN_OK")
	quit(0 if failures.is_empty() else 1)

func _still(frames: int = 8) -> void:
	for i in frames: await process_frame

func _larger() -> void:
	var on: bool = UiTheme.large
	await _focus_accept(scene.large_text_entry)
	await _focus_accept(scene.resume)
	await _still()
	_check(UiTheme.large != on, "Larger Text is %s" % ("off" if on else "on"))

func _screen() -> Rect2:
	return scene.get_viewport_rect()

## The page and every button on it that shows are inside the screen.
func _fits(page: Control, buttons: Array, label: String) -> void:
	var view := _screen()
	_check(page.is_visible_in_tree() and view.encloses(page.get_global_rect()), "%s: the page is on the screen (%s in %s)" % [label, page.get_global_rect(), view.size])
	for button in buttons:
		if button.is_visible_in_tree(): _check(view.encloses(button.get_global_rect()), "%s: %s is on the screen (%s in %s)" % [label, button.name, button.get_global_rect(), view.size])

## Opened upright; turned sideways and back with the page open. Its size sideways is what
## a page opened there has.
func _turn(label: String, large: bool, page: Control, buttons: Callable, kept: Callable) -> void:
	var upright := page.get_global_rect()
	_fits(page, buttons.call(), label + (" (Larger Text)" if large else "") + ", as opened")
	for dimensions in [LANDSCAPE, PHONE]:
		root.size = dimensions
		await _still(10)
		var where := "%s%s%s" % [label, "_large" if large else "", "_wide" if dimensions == LANDSCAPE else ""]
		_fits(page, buttons.call(), where)
		_check(kept.call(), where + ": what was picked is still picked")
		if dimensions == LANDSCAPE: _check(not page.get_global_rect().is_equal_approx(upright), where + ": the page is laid out again")
		await _capture("turn_" + where)
	_check(page.get_global_rect().is_equal_approx(upright), "%s: turned back, it is as it was (%s, not %s)" % [label, page.get_global_rect(), upright])

func _pins(large: bool) -> void:
	var view = lab.pins_view
	var buttons := func(): return view._tiles + [view.close_button, view.choose_button, view.move_button, view.sell_button]
	lab.open_pins()
	await _still()
	view.select("Pin_5")
	await _still()
	await _turn("pins", large, view.sheet, buttons, func(): return view._selected == "Pin_5" and view.detail.text == view._texts["Pin_5"] and not view.picking and not view.manage)
	view.close()
	# A question on it, as Tanglevine's second one: the first pin stays marked.
	var rack: Array = lab._rack_entries(true)
	view.make_tile = lab.shop_panel._tile
	view.open_pick(rack, [], "Tie Pin 7 to Which Pin?", ["Pin_3", "Pin_10"], "Tap any standing pin, near or far, then Tie.", "Tie", "Pin_7")
	view.select("Pin_10")
	await _still()
	await _turn("pick", large, view.sheet, buttons, func(): return view.picking and view._selected == "Pin_10" and view._source == "Pin_7" and view.title.text == "Tie Pin 7 to Which Pin?" and view.choose_button.text == "Tie" and view.tile("Pin_1").disabled)
	view.picking = false
	view.hide()
	await _still()

func _tactic(large: bool) -> void:
	var sheet = lab.tactic_sheet
	sheet.open("Hard Hat: On this roll only the ball can knock pins down, +10 Value for each it does.", ["Brace the Pins"])
	await _still()
	await _turn("tactic", large, sheet, func(): return [sheet.button(0), sheet.cancel], func(): return sheet.visible and sheet.button(0).text == "Brace the Pins")
	sheet.hide()
	await _still()

## Every frame of the second roll's aim, from the one that brings the panel back.
func _notice() -> void:
	var seen := 0
	var faults: Array = []
	lab.toasts.show_toast(LONG_NOTICE)
	for i in 400:
		await process_frame
		if lab.state == "aim" and lab.roll_index == 2 and not lab.toasts.texts().has(LONG_NOTICE): lab.toasts.show_toast(LONG_NOTICE)
		if not lab.assist_panel.is_visible_in_tree(): continue
		seen += 1
		for pill in lab.toasts.get_children():
			if pill.is_visible_in_tree() and pill.get_global_rect().intersects(lab.assist_panel.get_global_rect()): faults.append([seen, pill.get_global_rect()])
		if seen > 60: break
	_check(seen > 60, "the Aim Assist panel is back for the second roll (%d frames)" % seen)
	# And the frame in which the panel comes: the notice was as wide as the screen.
	lab.assist_panel.hide()
	lab.toasts.clear_toasts()
	lab.toasts.show_toast(LONG_NOTICE)
	lab.toasts._process(0.0)
	await process_frame
	lab.toasts._process(0.0)
	var pill: Control = lab.toasts._toasts[0].node
	var wide := pill.get_global_rect().size.x
	lab.assist_panel.show()
	lab.toasts._process(0.0)
	var right: float = lab.toasts.get_global_rect().end.x
	_check(right <= lab.assist_panel.get_global_rect().position.x or lab.toasts.global_position.x >= lab.assist_panel.get_global_rect().end.x, "the stack clears the panel in the same frame (ends at %.0f, the panel %s; it was %.0f wide)" % [right, lab.assist_panel.get_global_rect(), wide])
	_check(faults.is_empty(), "no notice stands under the panel: %s" % str(faults.slice(0, 4)))
	await _capture("turn_notice")
	lab.toasts.clear_toasts()
	print("JTURN notice: %d frames with the panel" % seen)

func _shop(large: bool) -> void:
	var shop = lab.shop_panel
	lab._refresh_shop()
	await _still(12)
	shop.open_offer(0)
	await _still()
	await _turn("offer", large, shop.offer_sheet, func(): return [shop.buy_button, shop.offer_back, shop.keep_button], func(): return shop.offer_sheet.visible and shop._offer_index == 0 and shop.offer_sheet.modulate.a == 1.0)
	shop.close_offer()
	await _still()
	await _focus_accept(shop.sell_open)
	await _still()
	await _turn("inventory", large, shop.sell_sheet, func(): return [shop.sell_close], func(): return shop.sell_sheet.visible)
	shop.open_sell_confirm("charm:1")
	await _still()
	await _turn("sell", large, shop.sell_confirm_sheet, func(): return [shop.sell_confirm, shop.sell_back], func(): return shop.sell_confirm_sheet.visible and shop._sell_pending == "charm:1")
	shop.close_sell_confirm()
	shop.close_sell()
	await _still()
	var rack: Array = []
	var visuals: Array = []
	for position in range(1, 11):
		rack.append({"item_id": "pin.wood", "mod": ""})
		visuals.append({"target": "rack:%d" % position, "item_id": "pin.wood", "mod": "", "hint": "Tap a pin to see it.", "verb": "Place", "detail": "Pin %d, Wood Pin." % position})
	shop.show_choices("Place the Gold Pin", visuals.map(func(v): return v.detail), visuals, rack)
	await _still()
	shop.select_choice(6)
	await _still()
	await _turn("place", large, shop.choice_sheet, func(): return [shop.choice_confirm, shop.cancel_choice], func(): return shop.choice_sheet.visible and shop._choice_selected == 6 and not shop.choice_confirm.disabled)
	shop.hide_choices()
	await _still()
	lab.open_shop_pins()
	await _still()
	var view = lab.pins_view
	view.select("Pin_5")
	view._toggle_move()
	await _still()
	await _turn("manage", large, view.sheet, func(): return view._tiles + [view.close_button, view.move_button, view.sell_button], func(): return view.manage and view._moving == "Pin_5" and view.detail.text.begins_with("Move "))
	view._toggle_move()
	view.close()
	await _still()

## Each item the shop can sell, in the first slot, sideways.
func _every_offer(large: bool) -> void:
	var shop = lab.shop_panel
	root.size = LANDSCAPE
	await _still(12)
	var tallest := 0.0
	var beside := 0
	var count := 0
	for item in lab.content.catalogue.items:
		if int(item.get("price", item.get("cost", 0))) <= 0 and not String(item.id).get_slice(".", 0) in ["pin", "ball", "charm", "pin_mod", "consumable", "shop_upgrade"]: continue
		lab.shop.offers[0].item_id = item.id
		lab.shop.offers[0].sold = false
		lab._refresh_shop()
		shop.open_offer(0)
		await _still(7)
		if not shop.offer_sheet.visible: continue
		count += 1
		tallest = maxf(tallest, shop.offer_sheet.size.y)
		if not shop._offer_middle.vertical: beside += 1
		var rect: Rect2 = shop.offer_sheet.get_global_rect()
		_check(_screen().encloses(rect) and _screen().encloses(shop.buy_button.get_global_rect()) and _screen().encloses(shop.offer_back.get_global_rect()), "%s: its offer fits sideways (%s in %s)" % [item.id, rect, _screen().size])
		shop.close_offer()
	print("JTURN offers%s: %d, %d with the words beside the card, the tallest %.0f of %.0f" % [" (Larger Text)" if large else "", count, beside, tallest, _screen().size.y])
	_check(count > 200, "the catalogue's items were read (%d)" % count)
	_check(large or (beside > 0 and beside < count / 3), "only the longest rules go beside the card (%d of %d)" % [beside, count])
	root.size = PHONE
	await _still(12)
