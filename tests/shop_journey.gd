extends SceneTree
## J05 shop and economy journey (E08), driven through the real lab with touch,
## mouse and keyboard. Plays a match (Lab Coin income), then checks the settlement
## (interest on the held balance, then the $3 payout) and the Pro Shop:
## - five eligible offers in their slots; buying into a free slot; a sold offer;
## - insufficient funds (disabled offer and reroll, no state change);
## - an escalating reroll that replaces the offers;
## - a pin placed over plain Wood (the reserves stay free), and a workshop
##   modification attached to a chosen host;
## - a full slot: Cancel changes nothing, then an explicit replacement sells the old item;
## - selling (W19-12b retired the removal service);
## - buying then selling never makes money; the balance never goes negative;
## - the shop reflows for landscape (UI-2's three-column shelf).
## The next match then scores with what was bought, checked against an independent
## FrameBuilder/FrameRules resolution.
## Fixture setup (not UI): to reach a full Charm row without many matches, the
## journey grants $30 and seats four reward-only Crown Charms through the inventory
## API, logged as "fixture" in the ledger; for UI-30 it grants $20 more and puts an
## Oak modification on one rack pin. Every decision after that is UI input.
## Run with --fixed-fps 60.
const Contracts = preload("res://src/contracts/contracts.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const FrameBuilder = preload("res://src/rules/frame_builder.gd")
const Economy = preload("res://src/rules/economy.gd")
const Shop = preload("res://src/rules/shop.gd")
const Inventory = preload("res://src/rules/run_inventory.gd")
const ROLL_FRAMES := 1800
const PORTRAIT := Vector2i(450, 800)
const STRIKE := [0.1, 0.0, 0.7]
const LEAVE := [-0.4, 0.0, 0.6]
const CLEANUP := [0.0, 0.0, 0.6]
var failures: Array[String] = []
var artifact_dir := ""
var scene: Control
var lab: Control
var catalogue: Dictionary

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		printerr("FAIL: " + label)

func _wait_for(predicate: Callable, label: String, frames: int = 240) -> bool:
	for i in frames:
		if predicate.call():
			return true
		await process_frame
	if predicate.call():
		return true
	_check(false, "Timeout: " + label)
	return false

func _capture(label: String) -> void:
	var run = lab.run
	print("J05 %s lab=%s match=%d money=%d charms=%d deck=%d" % [label, lab.state, lab.match_number, run.money, run.charms.size(), run.cards.size()])
	_check(run.money >= 0, "balance never negative (%s)" % label)
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)

func _action(action: String, times: int = 1) -> void:
	for i in times:
		for pressed in [true, false]:
			var event := InputEventAction.new()
			event.action = action
			event.pressed = pressed
			Input.parse_input_event(event)
			await process_frame

## UI-5: what a player does first to reach a control that sits behind another:
## open the session menu or the shop's Sell sheet, or close a sheet that is in the way.
func _reach(control: Control) -> void:
	if scene == null: return
	if scene.session_menu.is_ancestor_of(control) and not scene.session_menu.visible:
		scene.menu_button.grab_focus()
		await _action("ui_accept")
	# Play notes (2026-12-18): Throw Settings and Graphics sit on the menu's Game
	# Settings page, as in the Clubhouse; a player taps through to them and back.
	if scene.settings_list.is_ancestor_of(control) and not scene.settings_list.visible:
		scene.settings_entry.grab_focus()
		await _action("ui_accept")
	elif scene.menu_list.is_ancestor_of(control) and scene.settings_list.visible:
		scene.settings_back.grab_focus()
		await _action("ui_accept")
	var shop: Control = scene.lab.shop_panel if scene.lab != null else null
	if shop == null or not shop.is_visible_in_tree(): return
	if shop.sell_sheet.is_ancestor_of(control):
		if not shop.sell_sheet.visible:
			shop.sell_open.grab_focus()
			await _action("ui_accept")
			await process_frame
	elif shop.sell_sheet.visible and not shop.sell_confirm_sheet.is_ancestor_of(control):
		shop.sell_close.grab_focus()
		await _action("ui_accept")
	if shop.offer_sheet.visible and not shop.offer_sheet.is_ancestor_of(control):
		shop.offer_back.grab_focus()
		await _action("ui_accept")

## UI-5b: a tapped offer opens large; a player then presses Buy (or Back when it
## cannot be bought).
func _confirm(control) -> void: # untyped: a pressed row may already be freed
	if scene == null or scene.lab == null or not is_instance_valid(control): return
	var shop: Control = scene.lab.shop_panel
	if shop.offer_sheet.visible and control in shop.offer_buttons:
		(shop.offer_back if shop.buy_button.disabled else shop.buy_button).grab_focus()
		await _action("ui_accept")
	# UI-12: a tap on a placement or Sell tile selects it; its Confirm finishes the tap.
	var pending: Button = shop.pending_confirm(control)
	if pending != null:
		pending.grab_focus()
		await _action("ui_accept")

func _focus_accept(control: Control) -> void:
	await _reach(control)
	control.grab_focus()
	await _action("ui_accept")
	await _confirm(control)

func _window(canvas: Vector2) -> Vector2:
	return root.get_screen_transform() * canvas

func _tap(control: Control, finish := true) -> void:
	# A player scrolls a control into view before tapping it (UI-3's portrait shop
	# scrolls under its pinned actions). A sheet that just opened settles its size a
	# frame later (shop_panel._fit_choices); no finger is that quick.
	await process_frame
	await process_frame
	await _reach(control)
	var scroll: Node = control.get_parent()
	while scroll != null and not (scroll is ScrollContainer): scroll = scroll.get_parent()
	if scroll != null and not (scroll as Control).get_global_rect().encloses(control.get_global_rect()):
		(scroll as ScrollContainer).ensure_control_visible(control)
		await process_frame
		await process_frame
	var at := control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = _window(at)
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	if finish: await _confirm(control)

func _click(control: Control) -> void:
	var at := control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		event.position = _window(at)
		event.global_position = event.position
		Input.parse_input_event(event)
		await process_frame

## Scrolls the shop with the mouse wheel, as a player would, until control is on screen.
func _reveal(control: Control) -> void:
	var screen := Rect2(Vector2.ZERO, lab.size)
	var over: Vector2 = root.get_screen_transform() * lab.shop_panel.get_global_rect().get_center()
	for i in 30:
		if screen.encloses(control.get_global_rect()):
			return
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_WHEEL_DOWN
			event.pressed = pressed
			event.factor = 1.0
			event.position = over
			event.global_position = over
			Input.parse_input_event(event)
			await process_frame
	_check(screen.encloses(control.get_global_rect()), "scrolling reveals " + control.name)

func _slide(slider: HSlider, value: float) -> void:
	slider.grab_focus()
	var steps := roundi((value - slider.value) / slider.step)
	await _action("ui_right" if steps > 0 else "ui_left", absi(steps))

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	catalogue = Contracts.read_json(FrameBuilder.LAB_CATALOGUE)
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
	lab.settings_panel.use_practice()
	await process_frame # E09: targets off; this journey tests its own subsystem
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(lab.run.money == Economy.STARTING_MONEY and lab.status.text.contains("$%d" % Economy.STARTING_MONEY), "the run starts with $6 on show")
	await _first_match()
	await _settlement()
	await _offers_and_purchase()
	await _reroll_and_funds()
	await _placements()
	await _carried_mod()
	await _spread_link()
	await _full_slot()
	await _removal_and_sale()
	await _next_match()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if not failures.is_empty(): await _capture("failure")
	if failures.is_empty(): print("ROGUEWOOD_J05_OK")
	quit(0 if failures.is_empty() else 1)

func _aim() -> void:
	await _wait_for(func(): return (lab.state == "aim" and lab.lane.state == "ready") or (lab.state == "intro" and lab.hud.intro.visible), "aim", ROLL_FRAMES)
	if lab.state == "intro":
		# UI-8: a boss introduction waits for the player, who presses Begin.
		await _focus_accept(lab.hud.intro_button)
		await _wait_for(func(): return lab.state == "aim" and lab.lane.state == "ready", "aim after the introduction", ROLL_FRAMES)

func _throw(shot: Array) -> Dictionary:
	await _aim()
	var panel: Control = lab.assist_panel
	await _slide(panel.position_slider, shot[0])
	await _slide(panel.aim_slider, shot[1])
	await _slide(panel.power_slider, shot[2])
	await _slide(panel.spin_slider, 0.0)
	var count: int = lab.history.size()
	await _focus_accept(panel.throw_button)
	await _wait_for(func(): return lab.history.size() == count + 1, "roll settles", ROLL_FRAMES)
	return lab.history[-1]

func _finish_frame() -> void:
	await _wait_for(func(): return lab.state == "scoring", "scoring starts", ROLL_FRAMES)
	await _focus_accept(lab.score_panel)
	await _wait_for(func(): return lab.state == "frame_done", "scoring finishes", ROLL_FRAMES)

## Arms a Lab Coin card when the hand holds one; returns whether it did.
func _arm_coin() -> bool:
	for option in lab.equipment.options():
		if option.item_id == "ball.lab_coin":
			await _focus_accept(lab.card_hand.button_for(option.uid))
			return lab.armed_ball == option.uid
	return false

func _first_match() -> void:
	var coins := 0
	if await _arm_coin(): coins += 1
	await _throw(STRIKE)
	await _finish_frame()
	_check(lab.run.money == Economy.STARTING_MONEY + coins and int(lab.scored_frames[-1].income) == coins, "Lab Coin income reaches the run wallet ($%d)" % coins)
	await _focus_accept(lab.next_rack)
	await _aim()
	var report := await _throw(LEAVE)
	_check(not report.knockdown_log.standing.is_empty(), "frame 2 leaves pins")
	await _aim()
	if await _arm_coin(): coins += 1
	await _throw(CLEANUP)
	await _finish_frame()
	_check(lab.run.money == Economy.STARTING_MONEY + coins and lab.run.stats(1).gross_income == coins, "item income credited once per Coin roll ($%d)" % coins)

func _settlement() -> void:
	var held: int = lab.run.money
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.state == "shop" and lab.shop_panel.visible, "the Pro Shop opens at match end")
	var summary: Dictionary = lab.settlement
	_check(summary.balance_before == held and summary.interest == Economy.interest(held) and summary.payout == Economy.MATCH_PAYOUT,
		"interest on the $%d held, then the $3 payout" % held)
	_check(lab.run.money == held + summary.interest + summary.payout and lab.shop_panel.money.text == "$%d" % lab.run.money, "the shop shows the settled balance")
	_check(lab.shop_panel.summary.text.contains("Payout $3") and lab.shop_panel.summary.text.contains("Interest $%d" % summary.interest), "settlement is explained")
	# UI-32 (owner, 2026-11-20): Payout & Rack opens a themed slip, not plain text.
	var panel = lab.shop_panel
	if not panel.ledger.visible: await _focus_accept(panel.details_button)
	var slip: Control = panel.ledger
	var total: int = summary.payout + summary.interest + summary.item_income
	_check(slip.visible and not panel.summary.visible and not panel.rack_label.visible and slip.find_child("PayoutTitle", true, false).text == "MATCH 1 PAYOUT"
		and slip.find_child("PayoutTotal", true, false).text == "+$%d" % total, "Payout & Rack opens the slip: match 1, +$%d" % total)
	var amounts: Array = slip.find_child("PayoutRows", true, false).get_children().filter(func(c): return c.name.begins_with("Amount")).map(func(c): return c.text)
	_check(amounts == ["$%d" % summary.payout, "$%d" % summary.interest, "$%d" % summary.item_income], "its rows: payout, interest, item income (%s)" % str(amounts))
	var triangle: Control = slip.find_child("RackTriangle", true, false)
	var pins: Array = triangle.find_children("Pin_*", "TextureRect", true, false)
	_check(pins.size() == 10 and pins.all(func(p): return p.texture != null and p.get_meta("item_id") == lab.run.rack[int(String(p.name).get_slice("_", 1))].item_id)
		and slip.find_child("Reserves", true, false).get_child_count() == 1 + lab.run.reserves.size(), "the rack as a triangle of its pins' art, and the reserve slots")
	var chips: Array = slip.find_child("Counts", true, false).get_children().map(func(c): return c.get_child(0).text)
	_check(chips == ["Charms %d/5" % lab.run.charms.size(), "Deck %d/16" % lab.run.cards.size()], "Charms and Deck counts as chips (%s)" % str(chips))
	for i in 4: await process_frame
	var view: Rect2 = panel._scroll.get_global_rect()
	var top: float = slip.get_global_rect().position.y
	_check(top >= view.position.y - 1.0 and top + 80.0 <= view.end.y and (top < view.position.y + 40.0 or panel._scroll.scroll_vertical >= int(panel._scroll.get_v_scroll_bar().max_value - panel._scroll.size.y) - 2),
		"the opened slip scrolls into view (top %.0f, view %s)" % [top, str(view)])
	await _capture("ledger")
	if panel.details_button.visible: await _focus_accept(panel.details_button)
	_check(scene.session.money == lab.run.money, "the session tracks the run's money")
	await _capture("shop")

func _offer_of(categories: Array) -> int:
	for i in lab.shop.offers.size():
		var offer: Dictionary = lab.shop.offers[i]
		if not offer.sold and not offer.item_id.is_empty() and lab.run.item(offer.item_id).category in categories:
			return i
	return -1

## CHA-CHING (owner, 2026-12-24): when the cash register last rang (-1: never).
func _rang() -> int:
	return int(lab.motion.sound.last_at.get("shop.purchase", -1))

## The register is ringing now: its own sound, on one voice of the effects mixer.
func _ringing() -> int:
	return lab.motion.sound.voices.filter(func(v): return v.playing and v.stream != null and v.stream.resource_path == "res://assets/audio/shop_purchase.wav").size()

func _offers_and_purchase() -> void:
	var shop = lab.shop
	var run = lab.run
	_check(shop.offers.size() == 5, "five offers")
	for i in 5:
		var offer: Dictionary = shop.offers[i]
		if offer.item_id.is_empty():
			continue
		var item: Dictionary = run.item(offer.item_id)
		_check(item.category in Shop.SLOTS[i] and shop.ineligibility(item, run).is_empty() and item.rarity != "legendary" and int(item.earliest_division) <= 1,
			"offer %d (%s) is eligible for its slot" % [i, offer.item_id])
	# Buy the cheapest affordable Charm into a free slot by touch.
	var charm := -1
	for i in [0, 1]:
		if shop.offers[i].price <= run.money and (charm < 0 or shop.offers[i].price < shop.offers[charm].price):
			charm = i
	_check(charm >= 0, "an affordable Charm is on offer")
	if charm < 0: return
	var price: int = shop.offers[charm].price
	var money: int = run.money
	var bought: String = shop.offers[charm].item_id
	# UI-5b: a tap opens the offer large; nothing is bought until Buy, and Back changes nothing.
	var panel: Control = lab.shop_panel
	_check(not panel.preview.visible and not panel.preview_short.text.contains("\n") and panel.preview_short.text.begins_with("Next:"),
		"the shop's preview is one short line (%s)" % panel.preview_short.text)
	# UI-79: the line is styled: NEXT and the match's name in a bar, its target (if any) as a pill.
	var next_box: Control = panel.next_box
	var heading: Label = next_box.find_child("NextHeading", true, false)
	var target_pill: Label = next_box.find_children("Text", "Label", true, false).filter(func(l): return l.text.begins_with("Target "))[0] if not next_box.find_children("Text", "Label", true, false).is_empty() else null
	_check(next_box.visible and not panel.preview_short.visible and heading != null and panel.preview_short.text.contains(heading.text)
		and (target_pill.text.to_lower() in panel.preview_short.text if target_pill != null else not panel.preview_short.text.contains("target")),
		"UI-79: the Next line is a styled bar (%s, %s)" % [heading.text if heading else "?", target_pill.text if target_pill else "?"])
	panel.button_for_offer(charm).grab_focus()
	await _action("ui_accept")
	for i in 3: await process_frame
	_check(panel.offer_sheet.visible and run.money == money and run.charms.is_empty(), "opening an offer buys nothing")
	_check(panel.offer_title.text == run.item(bought).name and panel.buy_button.text == "Buy $%d" % price and panel.buy_button.has_focus()
		and not panel.offer_detail.text.is_empty() and panel.offer_card.item_id == bought and panel.offer_price.text == "$%d" % price and panel.offer_price.get_global_rect().get_center().x > panel.offer_title.get_global_rect().get_center().x,
		"the opened offer shows the card, its text, its price and Buy")
	# UI-60 (owner, 2026-12-03): the effect reads at the title's size, as the effect.
	var effect_label = panel.offer_detail.get_node_or_null("Effect")
	_check(effect_label != null and effect_label.get_theme_font_size("normal_font_size") == panel.offer_title.get_theme_font_size("font_size"),
		"the offer's effect is the title's size (%s)" % str(panel.offer_detail.blocks().map(func(b): return b.kind)))
	await _capture("offer")
	_check(panel.offer_sheet.get_global_rect().end.x <= lab.size.x and panel.offer_sheet.get_global_rect().end.y <= lab.size.y and panel.offer_sheet.position.x >= 0.0,
		"the offer sheet fits the screen (%s in %s)" % [str(panel.offer_sheet.get_global_rect()), str(lab.size)])
	_check(panel.offer_sheet.get_global_rect().position.y >= 0.0, "the offer sheet starts on the screen")
	panel.offer_back.grab_focus()
	await _action("ui_accept")
	_check(not panel.offer_sheet.visible and run.money == money and run.charms.is_empty() and not shop.offers[charm].sold, "Back closes the offer; nothing changed")
	_check(_rang() == -1, "opening an offer and going Back rings no register")
	await _tap(panel.button_for_offer(charm))
	_check(_rang() >= 0 and _ringing() == 1, "CHA-CHING: Buy rings the cash register once (%d, %d voices)" % [_rang(), _ringing()])
	_check(run.money == money - price and run.charms.size() == 1 and run.charms[0].item_id == bought, "touch opens the offer and Buy puts the Charm in a free slot")
	_check(shop.offers[charm].sold and lab.shop_panel.button_for_offer(charm).disabled and lab.shop_panel.button_for_offer(charm).text.contains("SOLD"), "a sold offer is marked and disabled")
	await _capture("bought")

func _reroll_and_funds() -> void:
	var shop = lab.shop
	var run = lab.run
	# Spend down to below the next reroll's price by rerolling with the keyboard.
	var previous: Array = shop.offers.map(func(o): return o.item_id)
	var money: int = run.money
	var rang := _rang()
	if money >= 2:
		await _focus_accept(lab.shop_panel.reroll_button)
		_check(run.money == money - 2 and shop.reroll_cost() == 3 and lab.shop_panel.reroll_button.text == "Reroll $3", "reroll costs $2 and the next costs $3")
		_check(shop.offers.map(func(o): return o.item_id) != previous and not shop.offers.any(func(o): return o.sold), "reroll replaces the offers")
	# Insufficient funds: anything priced above the balance cannot be bought, and a
	# direct request through the shop changes nothing.
	for i in 5:
		var offer: Dictionary = shop.offers[i]
		if not offer.item_id.is_empty() and offer.price > run.money:
			# UI-5b: it still opens to be read; Buy is off and the sheet says why.
			var snapshot: Dictionary = run.to_dict()
			var card: Button = lab.shop_panel.button_for_offer(i)
			_check(not card.disabled and card.text.contains("can't afford"), "offer %d stays readable when unaffordable" % i)
			card.grab_focus()
			await _action("ui_accept")
			_check(lab.shop_panel.offer_sheet.visible and lab.shop_panel.buy_button.disabled and lab.shop_panel.offer_back.has_focus()
				and lab.shop_panel.offer_reason.text.contains("insufficient funds"), "the opened offer has Buy off and names the reason")
			await _action("ui_accept") # Back
			_check(not lab.shop_panel.offer_sheet.visible and run.to_dict() == snapshot, "Back closes the offer and nothing changed")
			lab._on_offer(i)
			_check(run.to_dict() == snapshot and lab.shop_message.contains("insufficient funds") and lab._choice.is_empty(), "an unaffordable purchase is refused without change")
	if run.money < shop.reroll_cost():
		_check(lab.shop_panel.reroll_button.disabled, "an unaffordable reroll is disabled")
		var before: Array = shop.offers.duplicate(true)
		lab._on_reroll()
		_check(shop.offers == before and lab.shop_message.contains("insufficient funds"), "an unaffordable reroll changes nothing")
	_check(_rang() == rang, "a reroll and a refused purchase ring no register")
	await _capture("funds")

## Fixture setup: grant money so placement flows can be exercised in one visit.
func _grant(amount: int) -> void:
	lab.run.credit(amount, "fixture")
	lab._refresh_shop()

func _placements() -> void:
	var shop = lab.shop
	var run = lab.run
	_grant(30)
	# Reroll (mouse) until a pin and a workshop modification are both on offer.
	for attempt in 6:
		if _pin_offer() >= 0 and _offer_of(["pin_mod", "ball_mod"]) >= 0:
			break
		await _click(lab.shop_panel.reroll_button)
	var pin := _pin_offer()
	_check(pin >= 0, "a pin is on offer")
	if pin >= 0:
		var pin_id: String = shop.offers[pin].item_id
		await _focus_accept(lab.shop_panel.button_for_offer(pin))
		_check(lab.shop_panel.choice_sheet.visible and lab.shop_panel.choice_label(0).begins_with("1-Pin · Wood") and not lab.shop_panel.choice_label(0).contains("Reserve"), "a pin purchase asks where to place it (%s)" % lab.shop_panel.choice_label(0))
		# UI-51 (owner, 2026-11-25): each pin tile has its number in the top-left
		# corner and is shorter than it is wide.
		var first: Button = lab.shop_panel.choice_button(0)
		var number: Label = first.get_node_or_null("Number") if first else null
		_check(first != null and number != null and number.text == "1" and first.text.is_empty() and number.position.x < first.size.x * 0.3 and number.position.y < first.size.y * 0.3
			and first.custom_minimum_size.y < first.custom_minimum_size.x, "UI-51: the pin tile's number sits in its top-left corner, and the tile is short")
		await _capture("place_pin")
		var money: int = run.money
		var rang := _rang()
		await _focus_accept(lab.shop_panel.choice_button(0))
		_check(_rang() > rang, "a purchase that asks for a place rings once it is placed")
		_check(run.rack[1].item_id == pin_id and run.reserves == [null, null] and run.money == money - shop.offers[pin].price,
			"the new pin takes rack 1; its plain Wood holds no reserve slot")
	var mod := _offer_of(["pin_mod", "ball_mod"])
	_check(mod >= 0, "a workshop modification is on offer")
	if mod >= 0:
		var mod_id: String = shop.offers[mod].item_id
		var hosts: Array = run.mod_hosts(mod_id)
		await _focus_accept(lab.shop_panel.button_for_offer(mod))
		_check(lab.shop_panel.choice_sheet.visible and lab.shop_panel.choice_count() == hosts.size(), "a modification lists every eligible host")
		await _tap(lab.shop_panel.choice_button(0))
		var host = run.entry_at(hosts[0])
		_check(host.mod == mod_id and hosts[0] not in run.mod_hosts(mod_id), "the modification is attached to the chosen host, one per item")

## UI-30 (owner, 2026-11-20): a new pin bought for a modified pin's place takes
## over the modification; the old pin moves to a reserve without it.
func _carried_mod() -> void:
	var shop = lab.shop
	var run = lab.run
	var place := -1
	for position in range(2, 11):
		if place < 0 and String(run.rack[position].mod).is_empty():
			place = position
	# Fixture setup: an Oak modification on that pin, and money for one more pin.
	run.rack[place].mod = "pin_mod.lab_oak"
	run.rack[place].mod_paid = 3
	run.rack[place].item_id = "pin.lab_lead" # PIN-KEEP: plain Wood would not be kept
	var old_pin: String = run.rack[place].item_id
	_grant(20)
	var other := func() -> int:
		var i := _pin_offer()
		return i if i >= 0 and shop.offers[i].item_id != old_pin and shop.plan(i, run).ok else -1
	for attempt in 12:
		if other.call() >= 0:
			break
		await _click(lab.shop_panel.reroll_button)
	var pin: int = other.call()
	_check(pin >= 0, "a different pin is on offer")
	if pin < 0:
		return
	var pin_id: String = shop.offers[pin].item_id
	var oak: String = run.item("pin_mod.lab_oak").name
	await _focus_accept(lab.shop_panel.button_for_offer(pin))
	var index: int = lab._choice.get("targets", []).find("rack:%d" % place)
	_check(lab.shop_panel.choice_sheet.visible and index >= 0, "the modified pin's place is offered")
	if index < 0:
		return
	_check(lab.shop_panel.choice_label(index).contains("keeping the %s" % oak), "the place says its modification stays (%s)" % lab.shop_panel.choice_label(index))
	# A finger selects the place; its preview is read before Confirm.
	await _tap(lab.shop_panel.choice_button(index), false)
	_check(lab.shop_panel.choice_sheet.visible and lab.shop_panel._choice_selected == index and String(run.rack[place].item_id) == old_pin,
		"a tap selects the place and waits for Confirm")
	var after := "%d-Pin: %s, keeping the %s" % [place, run.item(pin_id).name, oak]
	# UI-51: two lines, each thing said once (the place and the modification).
	var detail: String = lab.shop_panel.choice_detail.text
	_check(detail.split("\n").size() <= 2 and detail.countn("%d-pin" % place) == 1 and detail.count(oak) == 1,
		"UI-51: the swap is two lines and says each thing once (%s)" % detail)
	_check(lab.shop_panel.choice_detail.text.contains(after) and lab.shop_panel.choice_button(index).get_meta("previewing", "") == pin_id
		and lab.shop_panel._choice_visuals[index].get("keeps_mod", "") == "pin_mod.lab_oak", "the picked place previews the new pin with the modification (%s)" % lab.shop_panel.choice_detail.text)
	await _capture("carried_mod")
	var free: int = run.reserves.find(null)
	await _tap(lab.shop_panel.choice_confirm)
	_check(not lab.shop_panel.choice_sheet.visible and run.rack[place].item_id == pin_id and run.rack[place].mod == "pin_mod.lab_oak" and int(run.rack[place].mod_paid) == 3,
		"the new pin carries the modification")
	_check(free >= 0 and run.reserves[free] != null and run.reserves[free].item_id == old_pin and String(run.reserves[free].mod).is_empty(),
		"the old pin moves to a reserve without it")
	_check(run.owned_count("pin_mod.lab_oak") == 1, "the modification is not duplicated")

func _pin_offer() -> int:
	var i := _offer_of(["pin"])
	return i if i >= 0 and lab.run.item(lab.shop.offers[i].item_id).category == "pin" else -1

## PROX-1 / E18-C21 (owner, 2026-11-23): fitting Spread to a rack pin asks, on the
## same rack map, which neighbour it reaches; only that pin's neighbours can be
## picked; the link is saved with the spot and reaches the scoring loadout. The lab
## has no Spread yet (Salvage's batches write it), so a test copy of the lab's Oak
## with `reach` stands in for it, and is taken off again at the end.
func _spread_link() -> void:
	var shop = lab.shop
	var run = lab.run
	var spread: Dictionary = run.item("pin_mod.lab_oak").duplicate(true)
	spread.id = "pin_mod.lab_spread"
	spread.name = "Test Spread"
	spread["reach"] = "chosen_neighbour"
	run._items[spread.id] = spread
	lab._catalogue.items.append(spread)
	lab._names[spread.id] = spread.name
	_grant(20)
	var slot := _offer_of(["pin_mod", "ball_mod", "charm", "pin", "ball", "consumable"])
	if slot < 0: slot = 0
	shop.offers[slot].item_id = spread.id
	shop.offers[slot].sold = false
	shop.offers[slot].price = 4
	var hosts: Array = run.mod_hosts(spread.id)
	var host := "rack:5" if "rack:5" in hosts else String(hosts.filter(func(h): return String(h).begins_with("rack:")).front())
	var position := int(host.get_slice(":", 1))
	await _focus_accept(lab.shop_panel.button_for_offer(slot))
	var index: int = lab._choice.get("targets", []).find(host)
	_check(lab.shop_panel.choice_sheet.visible and index >= 0, "Spread is offered for the %d-pin" % position)
	if index < 0: return
	await _tap(lab.shop_panel.choice_button(index), false)
	await _tap(lab.shop_panel.choice_confirm)
	await process_frame
	var around: Array = load("res://src/rules/frame_rules.gd").NEIGHBOURS[position]
	# PLAY-SPREAD (owner, 2026-12-08): the neighbour is picked before Spread is bought;
	# Cancel there backs up to the pin picker with nothing bought.
	var money: int = run.money
	var price: int = shop.offers[slot].price
	_check(String(run.rack[position].mod).is_empty() and not shop.offers[slot].sold and lab._choice.get("kind", "") == "buy_link",
		"picking the %d-pin buys nothing yet: the neighbour comes first" % position)
	await _tap(lab.shop_panel.cancel_choice)
	await process_frame
	_check(lab.shop_panel.choice_sheet.visible and lab._choice.get("kind", "") == "buy" and lab._choice.get("targets", []).has(host)
		and run.money == money and not shop.offers[slot].sold and String(run.rack[position].mod).is_empty() and lab.shop_message.contains("Nothing bought yet"),
		"Cancel at the neighbour backs up to the pin picker, nothing bought (%s)" % lab.shop_message)
	await _capture("spread_backed_up")
	index = lab._choice.get("targets", []).find(host)
	await _tap(lab.shop_panel.choice_button(index), false)
	await _tap(lab.shop_panel.choice_confirm)
	await process_frame
	_check(lab._choice.get("kind", "") == "buy_link" and lab.shop_panel.choice_sheet.visible and lab.shop_panel.choice_count() == around.size()
		and lab._choice.targets == around.map(func(q): return "rack:%d" % q),
		"the rack map asks for one of the %d-pin's %d neighbours, and only those" % [position, around.size()])
	_check(lab.shop_panel.choice_prompt.text.contains("Pick the neighbour it reaches"), "the prompt says what to pick (%s)" % lab.shop_panel.choice_prompt.text)
	await _capture("spread_link")
	var to: int = around[-1]
	await _tap(lab.shop_panel.choice_button(around.size() - 1), false)
	_check(lab.shop_panel.choice_detail.text.contains("reaches the %d-pin" % to), "the picked neighbour previews the reach (%s)" % lab.shop_panel.choice_detail.text)
	await _tap(lab.shop_panel.choice_confirm)
	_check(not lab.shop_panel.choice_sheet.visible and int(run.mod_links.get(position, 0)) == to and lab.shop_message.contains("%d-pin to the %d-pin" % [position, to])
		and run.rack[position].mod == spread.id and shop.offers[slot].sold and run.money == money - price,
		"Confirm buys Spread for its price, fits it to the %d-pin and links it to the %d-pin (%s)" % [position, to, lab.shop_message])
	_check(run.loadout().get("pin_mod_links", {}) == {position: to}, "the scoring loadout carries the link")
	var restored = load("res://src/rules/run_inventory.gd").from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), {"items": lab._catalogue.items})
	_check(int(restored.mod_links.get(position, 0)) == to, "the link is saved with the run")
	_check(lab.shop_panel.rack_label.text.contains("Test Spread→%d" % to), "the rack line shows the reach (%s)" % lab.shop_panel.rack_label.text)
	# Cancelling the pick leaves it on its own pin, and says the next shop asks again.
	run.mod_links.erase(position)
	_check(lab._unlinked_spread() == position, "an unlinked Spread is found for the next shop")
	lab._ask_link(position)
	await process_frame
	await _tap(lab.shop_panel.cancel_choice)
	_check(not lab.shop_panel.choice_sheet.visible and lab.shop_message.contains("alone for now") and not run.loadout().has("pin_mod_links"), "Cancel leaves Spread on its own pin (%s)" % lab.shop_message)
	# Fixture cleanup: the test Spread leaves the rack before the next match.
	run.rack[position].mod = ""
	run.rack[position].mod_paid = 0
	lab._refresh_shop()

func _full_slot() -> void:
	var shop = lab.shop
	var run = lab.run
	# Fixture setup: fill the Charm row with reward-only Crowns (never offered).
	while run.charms.size() < Inventory.CHARM_SLOTS:
		run.charms.append(Inventory._entry("charm.lab_crown", 0))
	lab._refresh_shop()
	var charm := -1
	for attempt in 6:
		for i in [0, 1]:
			if charm < 0 and not shop.offers[i].sold and not shop.offers[i].item_id.is_empty() and shop.plan(i, run).ok:
				charm = i
		if charm >= 0:
			break
		await _focus_accept(lab.shop_panel.reroll_button)
	_check(charm >= 0, "a Charm is on offer for the full row")
	if charm < 0: return
	var snapshot: Dictionary = run.to_dict()
	var rang := _rang()
	await _focus_accept(lab.shop_panel.button_for_offer(charm))
	_check(lab.shop_panel.choice_sheet.visible and lab.shop_panel.choice_prompt.text.contains("No room for") and lab.shop_panel.choice_count() == 5,
		"a full Charm row offers five replacements or Cancel")
	_check(lab.shop_panel.button_for_offer(charm).disabled and lab.shop_panel.continue_button.disabled, "the shop waits for the choice")
	await _capture("full_slot")
	await _tap(lab.shop_panel.cancel_choice)
	_check(not lab.shop_panel.choice_sheet.visible and run.to_dict() == snapshot and not shop.offers[charm].sold, "Cancel changes nothing")
	_check(_rang() == rang, "a cancelled purchase rings no register")
	var price: int = shop.offers[charm].price
	var sale: int = run.sale_value("charm:2")
	var money: int = run.money
	var bought: String = shop.offers[charm].item_id
	await _focus_accept(lab.shop_panel.button_for_offer(charm))
	# UI-12: a click selects Charm 2 and shows what is there; Confirm replaces it.
	await _click(lab.shop_panel.choice_button(1))
	_check(lab.shop_panel.choice_sheet.visible and run.charms[1].item_id != bought and lab.shop_panel.choice_detail.text.contains("Charm slot 2")
		and lab.shop_panel.choice_confirm.text == "Replace", "a click on a Charm slot shows it, and waits for Confirm (%s)" % lab.shop_panel.choice_detail.text)
	lab.motion.sound.mute_button.button_pressed = true # as Sound & Effects' Mute does
	await _click(lab.shop_panel.choice_confirm)
	_check(_rang() == rang and _ringing() == 0, "Mute silences the register")
	lab.motion.sound.mute_button.button_pressed = false
	_check(run.charms[1].item_id == bought and run.charms.size() == 5 and run.money == money - price + sale, "replacing Charm 2 sells it and seats the new Charm")

func _removal_and_sale() -> void:
	var shop = lab.shop
	var run = lab.run
	# W19-12b (G17): no paid removal; selling is how a card leaves the deck.
	_check(lab.shop_panel._main.find_children("RemoveCard", "Button", true, false).is_empty() and lab.shop_panel.get("remove_button") == null,
		"the shop offers no Remove a Card")
	# Selling: a sold card pays its sale value; a bought-then-sold card never profits.
	var card_ref: String = "card:" + run.cards.keys()[0]
	var value: int = run.sale_value(card_ref)
	var money: int = run.money
	# UI-5b: one Sell control opens a sheet of rows; the shop itself lists no Sell buttons.
	var sellable: int = run.entries().filter(func(e): return run.can_sell(e.ref)).size()
	_check(not lab.shop_panel.sell_sheet.visible and lab.shop_panel.sell_open.text == "Inventory"
		and not lab.shop_panel._main.find_children("Sell_*", "Button", true, false).size() > 0, "one Inventory control (UI-32) opens what can be sold (%s)" % lab.shop_panel.sell_open.text)
	# UI-12: Sell shows the owned items as tiles; a tap opens the item to confirm.
	var panel = lab.shop_panel
	panel.sell_open.grab_focus()
	await _action("ui_accept")
	await process_frame
	var tile: Button = panel.sell_button(card_ref)
	_check(panel.sell_sheet.visible and tile != null and tile.custom_minimum_size.x >= 96.0 and panel.owned_list is HFlowContainer, "Sell shows the owned items as tiles")
	await _capture("sell_tiles")
	var before: int = run.money
	var at := tile.get_global_rect().get_center()
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = _window(at)
		touch.pressed = pressed
		Input.parse_input_event(touch)
		await process_frame
	await process_frame
	await process_frame
	_check(panel.sell_confirm_sheet.visible and run.money == before and panel.sell_confirm.text == "Sell +$%d" % value and panel.sell_confirm_title.text != "",
		"a tap on an item opens it with a Sell confirmation (%s)" % panel.sell_confirm.text)
	# UI-34 (owner, 2026-11-20): the opened item shows its full rules, and no "sells for".
	var rules: String = lab._owned_rules(run.item(run.entry_at(card_ref).item_id), String(run.entry_at(card_ref).mod))
	_check(panel.sell_confirm_rules.visible and panel.sell_confirm_rules.text == rules and not rules.is_empty()
		and not panel.sell_confirm_text.text.to_lower().contains("sells for"), "the opened item shows its full rules, without a sale line (%s)" % panel.sell_confirm_rules.text)
	# UI-35 (owner, 2026-11-20): the item sheet darkens the Inventory behind it, with the
	# game's one scrim, and a tap outside closes only the item.
	var scrim := preload("res://src/presentation/house_ui_theme.gd").SCRIM
	_check(panel._dim.visible and panel._dim.color == scrim and panel.sell_sheet.get_index() < panel._dim.get_index()
		and panel._dim.get_index() < panel.sell_confirm_sheet.get_index(), "the opened item darkens the Inventory behind it")
	await _capture("sell_confirm")
	await _tap(panel.sell_confirm)
	_check(run.money == money + value and run.entry_at(card_ref) == null, "selling pays the sale value")
	_check(panel.sell_sheet.visible and panel._dim.visible and panel._dim.get_index() < panel.sell_sheet.get_index(), "back on the Inventory, the dim sits under it again")
	for i in 4: await process_frame # the sale rebuilds the tiles
	var other: Button = (panel.owned_list.get_children() + panel.charm_row.get_children()).filter(func(c): return c is Button and not c.is_queued_for_deletion())[0]
	var spot := other.get_global_rect().get_center()
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = _window(spot)
		touch.pressed = pressed
		Input.parse_input_event(touch)
		await process_frame
	for i in 3: await process_frame
	_check(panel.sell_confirm_sheet.visible, "another item opens over the Inventory")
	var corner := Vector2(6.0, lab.size.y - 6.0) # outside both sheets, on the dim
	for pressed in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = pressed
		tap.position = _window(corner)
		tap.global_position = tap.position
		Input.parse_input_event(tap)
		await process_frame
	_check(not panel.sell_confirm_sheet.visible and panel.sell_sheet.visible, "a tap outside closes the item, not the Inventory")
	var rows: int = (lab.shop_panel.owned_list.get_children() + lab.shop_panel.charm_row.get_children()).filter(func(c): return c is Button and String(c.name).begins_with("Sell_") and not c.is_queued_for_deletion()).size()
	_check(lab.shop_panel.sell_sheet.visible and rows == sellable - 1, "the sheet stays open for the next sale, one row fewer (rows %d, were %d)" % [rows, sellable])
	var sell_rect: Rect2 = lab.shop_panel.sell_sheet.get_global_rect()
	_check(sell_rect.position.x >= 0.0 and sell_rect.position.y >= 0.0 and sell_rect.end.x <= lab.size.x and sell_rect.end.y <= lab.size.y, "the Sell sheet fits the screen (%s)" % str(sell_rect))
	_check(lab.shop_panel.sell_button("rack:1") == null, "rack pins are not for sale")
	var tactical := _offer_of(["consumable"])
	if tactical >= 0 and shop.plan(tactical, run).ok:
		money = run.money
		var cost: int = shop.offers[tactical].price
		await _focus_accept(lab.shop_panel.button_for_offer(tactical))
		var newest: String = "card:" + run.cards.keys()[-1]
		await _focus_accept(lab.shop_panel.sell_button(newest))
		_check(run.money == money - cost + Economy.sale_value(cost, 0) and run.money < money, "buying then selling loses money ($%d → $%d)" % [money, run.money])
	var stats: Dictionary = run.stats()
	var granted: int = run.ledger.filter(func(r): return r.kind == "fixture").reduce(func(sum, r): return sum + int(r.amount), 0)
	_check(granted == 70 and run.money == int(run.ledger[0].amount) + stats.net + granted, "the wallet equals the ledger (plus the $70 of fixture grants)")

## The shop reflows for landscape: a three-column shelf, every offer on screen (UI-2).
func _landscape() -> void:
	root.size = Vector2i(PORTRAIT.y, PORTRAIT.x)
	for i in 3: await process_frame
	lab._refresh_shop()
	await process_frame
	await process_frame
	var screen := Rect2(Vector2.ZERO, lab.size)
	_check(lab.shop_panel.offers_grid.columns == 3 and lab.shop_panel.offer_buttons.all(func(b): return not b.visible or screen.encloses(b.get_global_rect())), "landscape shelves the offers in three columns, all on screen (UI-2)")
	await _capture("landscape")
	root.size = PORTRAIT
	for i in 3: await process_frame
	lab._refresh_shop()

func _next_match() -> void:
	await _landscape()
	var loadout: Dictionary = lab.run.loadout()
	await _focus_accept(lab.shop_panel.continue_button)
	await _wait_for(func(): return lab.state == "aim" and lab.match_number == 2 and not lab.shop_panel.visible, "match 2 starts", ROLL_FRAMES)
	_check(lab.equipment.cards.size() == lab.run.cards.size(), "the deck follows the run's cards")
	await _throw(STRIKE)
	await _finish_frame()
	var built: Dictionary = FrameBuilder.build(loadout, catalogue, lab.frame_reports, {})
	var expected: Dictionary = Rules.resolve(built.frame) if built.ok else {}
	_check(built.ok and int(lab.scored_frames[-1].result.score) == expected.score, "match 2 scores with the bought Charms and pins (%d)" % expected.get("score", -1))
	var lines: Array = lab.score_panel.log_list.get_children().map(func(c): return c.text)
	_check(lines.any(func(l): return l.contains("Charm 2 " + lab.run.name_of(lab.run.charms[1].item_id))), "the log names the bought Charm")
	await _capture("match2")
	print("J05 match2 score=%d money=%d ledger=%d" % [expected.get("score", -1), lab.run.money, lab.run.ledger.size()])
