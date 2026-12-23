extends "res://tests/slice_journey.gd"
## JUI86 (UI-86, owner's play notes 2026-12-06), in the real game (House League):
##   the frame review's header is one joined pill: the dark FRAME N half and the mark's
##   half filled in the mark's colour with dark lettering, sharing a border;
##   the shop's notices are brief toasts over the shop (a cancelled choice), gone after
##   a few seconds; the hidden message keeps the words;
##   Reroll and Next Match span their row, in portrait and landscape (W19-12b retired
##   Remove a Card);
##   the rack's pins show only on the Payout & Rack slip (no row under Inventory), its
##   line naming positions in parentheses, "(1) Grower Pin";
##   a tap on the slip's pins opens the Pins view to manage them, the pin tapped
##   selected: Move swaps it with the next place tapped (rack or reserve, a
##   modification goes with its pin), a refused move says why in an alert toast, and
##   Sell opens the pin's sale;
##   PIN-KEEP (owner, 2026-12-22): plain Wood never holds a reserve slot or an Inventory
##   tile; with both reserves full, a pin bought over the rack's Grower Pin asks which
##   pin to sell before anything is paid. Cancel goes back to the pin picker; selling
##   a reserve's pin puts the Grower in its slot, and it is there after a reload.
## A logged fixture step puts a Grower Pin on the 1-pin (its Wood makes way)
## and a Brass Cap on the 3-pin; another sets a Ruby Pin in the first offer, whose
## placement sheet the toast's Cancel closes (Remove a Card's sheet until W19-12b).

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
	_check(lab.run.place("pin.grower", 0, "rack:1").is_empty() and lab.run.place("pin_mod.brass_cap", 0, "rack:3").is_empty(), "fixture placements")
	print("JUI86 fixture: a Grower Pin on the 1-pin (its Wood makes way), a Brass Cap on the 3-pin")
	await _header()
	await _shop()
	await _manage()
	await _landscape()
	await _keep()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_UI86_OK")
	quit(0 if failures.is_empty() else 1)

## The first frame's review: FRAME 1 and the mark as one pill.
func _header() -> void:
	await _throw(STRIKE)
	await _wait_for(func(): return lab.state == "scoring", "scoring", ROLL_FRAMES)
	for i in 3: await process_frame
	var box: Control = lab.score_panel._title_box
	var plaque: PanelContainer = box.find_child("FramePlaque", false, false)
	var pill: PanelContainer = box.find_child("MarkPill", false, false)
	_check(plaque != null and pill != null and box.get_theme_constant("separation") == 0, "the header is the FRAME plaque and the mark's pill, side by side")
	if plaque != null and pill != null:
		var left := plaque.get_theme_stylebox("panel") as StyleBoxFlat
		var right := pill.get_theme_stylebox("panel") as StyleBoxFlat
		var mark: Label = pill.get_node("Mark")
		var ink: Color = {"STRIKE": Color(1.0, 0.85, 0.35), "SPARE": lab.score_panel.VALUE_INK}.get(mark.text, lab.score_panel.IVORY)
		_check(left.corner_radius_top_left > 0 and left.corner_radius_top_right == 0 and right.corner_radius_top_left == 0 and right.corner_radius_top_right > 0
			and right.border_width_left == 0 and left.border_width_right > 0, "joined: outer corners rounded, one shared border")
		_check(right.bg_color.is_equal_approx(ink) and mark.get_theme_color("font_color").get_luminance() < 0.2 and left.bg_color.get_luminance() < 0.2,
			"inverted: the mark's pill is filled in its colour (%s) with dark lettering" % mark.text)
		_check(absf(plaque.get_global_rect().end.x - pill.get_global_rect().position.x) <= 1.0 and absf(plaque.get_global_rect().size.y - pill.get_global_rect().size.y) <= 1.0,
			"the two halves meet and stand the same height")
	await _capture("ui86_header")
	await _focus_accept(lab.score_panel)
	await _wait_for(func(): return lab.state == "frame_done", "frame done", ROLL_FRAMES)
	var scored: Dictionary = lab.scored_frames[-1]
	if not scored.match_over:
		await _focus_accept(lab.next_rack)
		scored = await _strike_out()
	await _to_shop("first")

func _spans(label: String) -> void:
	var row: Control = lab.shop_panel._actions
	var parent: Control = row.get_parent()
	var used := 0.0
	for button in [lab.shop_panel.reroll_button, lab.shop_panel.continue_button]:
		used += (button as Control).size.x
	used += row.get_theme_constant("separation")
	_check(absf(used - row.size.x) <= 2.0 and row.size.x >= parent.size.x - 2.0, "%s: Reroll and Next Match span their row (%.0f of %.0f, parent %.0f)" % [label, used, row.size.x, parent.size.x])

func _shop() -> void:
	var shop = lab.shop_panel
	for i in 4: await process_frame
	await _spans("portrait")
	_check(shop._main.find_child("ModifiedRackArt", true, false) == null, "no rack row under Inventory")
	_check(not shop.message.visible, "the shop's message line is not shown")
	# A cancelled choice is a toast that goes.
	lab.run.credit(20, "fixture: a Ruby Pin's placement")
	lab.shop.offers[0] = {"slot": lab.shop.offers[0].slot, "item_id": "pin.ruby", "price": 5, "sold": false}
	lab._refresh_shop()
	print("JUI86 fixture: $20 and a Ruby Pin in the first offer")
	await _tap(shop.offer_buttons[0])
	await _wait_for(func(): return shop.choice_sheet.visible, "the Ruby Pin's placement sheet")
	for i in 4: await process_frame # the sheet settles in place before a player taps it
	await _tap(shop.cancel_choice)
	await _wait_for(func(): return shop.toasts.texts().has("Cancelled — nothing changed."), "the Cancel toast")
	_check(shop.message.text == "Cancelled — nothing changed." and shop.toasts.get_global_rect().end.y <= shop._actions.get_global_rect().position.y + 1.0,
		"the toast stands just above the actions")
	await _capture("ui86_toast")
	await _wait_for(func(): return shop.toasts.texts().is_empty(), "the toast leaves", 600)
	# The slip.
	if not shop.ledger.visible: await _tap(shop.details_button)
	for i in 3: await process_frame
	var line: Label = shop.ledger.find_child("RackLine", true, false)
	_check(line != null and line.text.begins_with("(1) Grower Pin, (3) Wood Pin + Brass Cap, the other 8 Wood Pin"), "the slip names positions in parentheses: " + (line.text if line else "none"))
	_check(shop.rack_label.text.begins_with("Rack: 1 Grower Pin, 3 Wood Pin+Brass Cap"), "the hidden rack text keeps its form")
	await _capture("ui86_slip")

func _manage() -> void:
	var shop = lab.shop_panel
	var view = lab.pins_view
	var run = lab.run
	await _tap(shop.ledger.find_child("Pin_1", true, false))
	for i in 2: await process_frame
	_check(view.visible and view.manage and view.move_button.visible and view.sell_button.visible and view.title.text == "Manage Your Pins", "a tap on the slip's pins opens the Pins view to manage them")
	_check(view.get_viewport_rect().encloses(view.sheet.get_global_rect()), "the managing sheet fits the screen (%s)" % str(view.sheet.get_global_rect()))
	_check(view.tile("Pin_1").get_node("Selected").visible and view.detail.text.contains("The 1-pin: Grower Pin"), "the pin tapped is selected")
	# Move the Grower Pin to the 5-pin: the two swap.
	await _tap_view(view.move_button)
	_check(view.move_button.text == "Cancel Move" and view.detail.text.begins_with("Move Grower Pin"), "Move asks where it goes")
	var untouched: Button = view.tile("Pin_2")
	var target: Button = view.tile("Pin_5")
	await _tap_view(view.tile("Pin_5"))
	for i in 2: await process_frame
	_check(run.rack[5].item_id == "pin.grower" and run.rack[1].item_id == "pin.wood" and lab.shop_message.begins_with("Swapped Grower Pin and Wood Pin"), "Move swaps the two pins: " + lab.shop_message)
	_check(view.visible and view.tile("Pin_5").get_node("Selected").visible and shop.toasts.texts().has(lab.shop_message), "the view stays open on the moved pin, and a toast says what happened")
	# PERF-8: only the two places that changed are built again; the slip under the
	# view waits for it to close.
	_check(view.tile("Pin_2") == untouched and view.tile("Pin_5") != target and view.tile("Pin_5").get_index() == 1 and view.tile("Pin_5").get_meta("own_item", "") == "pin.grower",
		"a Move rebuilds only the two tiles that changed, in their places")
	_check(lab._shop_stale and not shop.rack_label.text.contains("5 Grower Pin"), "the shop waits for the view to close before it rebuilds")
	await _capture("ui86_manage")
	# The capped Wood on the 3-pin to the empty Reserve 1: it goes with its cap, and a
	# plain Wood fills the spot (PIN-KEEP).
	await _tap_view(view.tile("Pin_3"))
	await _tap_view(view.move_button)
	await _tap_view(view.tile("Reserve_1"))
	for i in 2: await process_frame
	_check(run.rack[3].item_id == "pin.wood" and String(run.rack[3].mod).is_empty() and run.reserves[0].mod == "pin_mod.brass_cap", "a pin moves to an empty reserve with its modification; Wood fills its spot")
	_check(lab.shop_message == "Moved Wood Pin to Reserve 1.", "and the toast says so: " + lab.shop_message)
	# Plain Wood holds no reserve slot.
	await _tap_view(view.tile("Pin_7"))
	await _tap_view(view.move_button)
	await _tap_view(view.tile("Reserve_2"))
	for i in 2: await process_frame
	_check(run.rack[7] != null and run.reserves[1] == null and lab.shop_message == "Can't move that: A Wood Pin needs no reserve slot." and shop.toasts.texts().front() == lab.shop_message, "a refused move changes nothing and says why first (%s; %s; %s)" % [lab.shop_message, str(shop.toasts.texts()), str(run.reserves)])
	# Sell the reserve's pin from the view.
	await _tap_view(view.tile("Reserve_1"))
	_check(not view.sell_button.disabled and view.sell_button.text.begins_with("Sell +$"), "Sell names the pin's price")
	var money: int = run.money
	var value: int = run.sale_value("reserve:1")
	await _tap_view(view.sell_button)
	for i in 2: await process_frame
	_check(not view.visible and shop.sell_confirm_sheet.visible and shop._sell_pending == "reserve:1", "Sell opens the pin's sale")
	_check(not lab._shop_stale and shop.rack_label.text.contains("5 Grower Pin"), "closing the view brings the shop up to date: " + shop.rack_label.text)
	await _tap(shop.sell_confirm)
	for i in 3: await process_frame
	_check(run.reserves[0] == null and run.money == money + value, "sold for $%d" % value)

## The Pins sheet re-centres when a selection changes its text: a player taps
## what has settled on the screen.
func _tap_view(control: Control) -> void:
	await _tap(control)
	for i in 3: await process_frame

func _landscape() -> void:
	root.size = Vector2i(844, 390)
	for i in 6: await process_frame
	lab._refresh_shop()
	for i in 4: await process_frame
	await _spans("landscape")
	await _capture("ui86_landscape")

## PIN-KEEP: the reserves are full, so the player picks which pin is sold.
func _keep() -> void:
	var shop = lab.shop_panel
	var run = lab.run
	# A run saved before PIN-KEEP holds plain Wood; the shop clears it when it opens.
	run.reserves = [run._entry("pin.wood", 0), run._entry("pin.wood", 0)]
	lab._checkpoint("shop")
	await _reload()
	shop = lab.shop_panel
	run = lab.run
	_check(run.reserves == [null, null] and shop.sell_button("reserve:1") == null and shop.sell_button("reserve:2") == null, "plain Wood holds no reserve slot and no Inventory tile")
	run.reserves = [run._entry("pin.iron", 5), run._entry("pin.oak", 5)]
	run.rack[4] = run._entry("pin.grower", 5)
	run.credit(20, "fixture: a Ruby Pin over a Grower Pin")
	lab.shop.offers[0] = {"slot": lab.shop.offers[0].slot, "item_id": "pin.ruby", "price": 5, "sold": false}
	lab._refresh_shop()
	print("JUI86 fixture: $20, an Iron and an Oak Pin in reserve, a Grower Pin on the 4-pin and a Ruby Pin in the first offer")
	var money: int = run.money
	for dimensions in [Vector2i(844, 390), PORTRAIT]:
		root.size = dimensions
		for i in 6: await process_frame
		await _wait_for(func(): return shop.toasts.texts().is_empty(), "the earlier toasts leave", 900)
		await _focus_accept(shop.offer_buttons[0])
		await _sheet("the pin picker")
		_check(shop.choice_label(0) == "1-Pin · Wood Pin" and shop.choice_label(3) == "4-Pin · Grower Pin, pick a pin to sell", "the picker's places: %s; %s" % [shop.choice_label(0), shop.choice_label(3)])
		await _select(3)
		_check(shop.choice_detail.text.ends_with("Reserves are full: Pick a pin to sell"), "the picker says the reserves are full: " + shop.choice_detail.text)
		await _whole("the picker")
		await _focus_accept(shop.choice_confirm)
		await _sheet("which pin to sell")
		_check(lab._choice.get("kind", "") == "give_up" and shop.choice_count() == 3 and run.money == money and not lab.shop.offers[0].sold, "both reserves or the replaced pin can be sold; nothing is paid yet")
		await _select(0)
		_check(shop.choice_detail.text == "Sell the Iron Pin for $2\nGrower Pin goes to Reserve 1" and shop.choice_confirm.text == "Sell", "what a sale does: " + shop.choice_detail.text)
		await _whole("the sale")
		await _capture("ui86_give_up" if dimensions == PORTRAIT else "ui86_give_up_landscape")
		if dimensions == PORTRAIT: break
		await _focus_accept(shop.cancel_choice)
		await _sheet("the picker again")
		_check(lab._choice.get("kind", "") == "buy" and run.money == money and run.reserves[0].item_id == "pin.iron", "Cancel goes back to the pin picker; nothing changed")
		await _focus_accept(shop.cancel_choice)
	await _focus_accept(shop.choice_confirm)
	for i in 3: await process_frame
	_check(run.rack[4].item_id == "pin.ruby" and run.reserves[0].item_id == "pin.grower" and run.reserves[1].item_id == "pin.oak" and run.money == money - 5 + 2, "the Iron Pin is sold and the Grower Pin takes Reserve 1")
	_check(lab.shop_message == "Bought Ruby Pin. Sold Iron Pin for $2. Grower Pin goes to Reserve 1.", "the toast says so: " + lab.shop_message)
	await _wait_for(func(): return shop.toasts.texts().has(lab.shop_message), "the purchase's toast", 900)
	await _capture("ui86_kept")
	await _reload()
	_check(lab.run.reserves[0] != null and lab.run.reserves[0].item_id == "pin.grower", "the kept pin is still there after a reload")

func _sheet(label: String) -> void:
	await _wait_for(func(): return lab.shop_panel.choice_sheet.visible, label)
	for i in 4: await process_frame

func _select(index: int) -> void:
	lab.shop_panel.choice_button(index).grab_focus()
	lab.shop_panel.select_choice(index)
	for i in 4: await process_frame

## The sheet holds its actions and the screen holds the sheet.
func _whole(label: String) -> void:
	var sheet: Rect2 = lab.shop_panel.choice_sheet.get_global_rect()
	_check(sheet.encloses(lab.shop_panel.choice_confirm.get_global_rect()) and root.get_visible_rect().encloses(sheet), "%s: the actions stay whole (%s in %s)" % [label, str(lab.shop_panel.choice_confirm.get_global_rect()), str(sheet)])

func _reload() -> void:
	scene.exit_to_clubhouse()
	await process_frame
	await _focus_accept(scene.continue_button if scene.continue_button.visible else scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "shop", "the shop again")
	lab = scene.lab
