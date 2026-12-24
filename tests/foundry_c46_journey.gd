extends "res://tests/foundry_c41_journey.gd"
## J03C46 (E18-C46, W20-9, DC-FO3): the rest of Foundry's initial items in the real
## game, on the C46 fixture League (--content=foundry_c46). Its kit racks Wood Pins with
## a Ruby Pin at 6 and a Glass Pin at 10 (it can break into Wood) and deals two Hook and
## two Hammer Balls. One logged fixture step gives the Smelter, the Pattern Shop and two
## common Charms (Flat Bonus, House Favorite), as if bought; each tactical card is dealt
## into the hand (a logged step) just before it is played. Then real input, card taps
## and throws:
##   the opener, frame 1: Quench, confirmed on its sheet; a strike fells the Glass Pin,
##            which draws nothing and stays Glass;
##   the opener, frame 2: the Powder Keg primes the Ruby Pin at 6 on the Pins view; a
##            throw down the right edge fells it, it bursts as it falls, and it adds no
##            Value; before roll 2 the Hard Hat braces the pins: every pin roll 2 knocks
##            down is the ball's own, and each pays +10 Value;
##   the feature: a new match, so Quench is spent;
##   the feature's shop: the Smelter melts the first Charm into an uncommon one in its slot
##            (picked, then confirmed, on the placement sheet); the Pattern Shop casts
##            another Ruby Pin onto the 1-spot for $1 less than its price;
##   Gauge (Pressure Gauge): Blowdown, $2 paid as it is played, lifts the needle for a
##            small frame, which banks in full; the next frame is under the needle again.
## Every bank equals an independent resolution with the rules in force after each
## tactic, the frame's context and each roll's tactical card. Run with --fixed-fps 60.
const LANDSCAPE := Vector2i(800, 450)
const Tactics = preload("res://src/rules/tactics.gd")
const Shop = preload("res://src/rules/shop.gd")
const CHARMS := ["charm.flat_bonus", "charm.house_favorite"]
const KEG_SPOT := 6
const GLASS_SPOT := 10

var played := {}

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
	_check(lab.content.id == "foundry_c46", "the C46 fixture League is loaded")
	_check(lab.run.rack[KEG_SPOT].item_id == "pin.ruby" and lab.run.rack[GLASS_SPOT].item_id == "pin.glass", "the kit racks a Ruby Pin at 6 and a Glass Pin at 10")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_fixture()
	await _opener()
	await _feature()
	await _workshop()
	await _gauge()
	_check(["quench", "keg", "brace", "blowdown", "smelt", "cast"].all(func(k): return played.has(k)), "all four cards and both upgrades were used by tap (%s)" % str(played.keys()))
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C46_OK")
	quit(0 if failures.is_empty() else 1)

## The logged fixture step: both upgrades and two common Charms, as if bought.
func _fixture() -> void:
	var run = lab.run
	for id in ["shop_upgrade.smelter", "shop_upgrade.pattern_shop"]:
		_check(run.place(id, 0, "upgrade:new").is_empty(), "the %s is the run's" % id)
	for id in CHARMS:
		_check(run.place(id, 0, "charm:new").is_empty(), "%s joins the Charms" % id)
	print("J03C46 fixture: the Smelter, the Pattern Shop, %s" % str(CHARMS))

## Deals a new card of the item into the hand (a logged fixture step); its uid.
func _deal(item_id: String) -> String:
	var run = lab.run
	var before: Array = run.cards.keys()
	_check(run.place(item_id, 0, "card:new").is_empty(), "a %s card joins the deck" % item_id)
	var uid := ""
	for key in run.cards:
		if key not in before: uid = key
	lab.equipment.sync(run.deck_cards())
	if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)
	lab._refresh_hand()
	print("J03C46 fixture: a %s card (%s) dealt into the hand" % [item_id, uid])
	await process_frame
	return uid

## Taps the card in the hand; true when its sheet or the Pins view opened.
func _tap_card(uid: String) -> bool:
	var button = lab.card_hand.button_for(uid)
	_check(button != null, "the card %s is in the hand" % uid)
	if button == null:
		return false
	await _tap(button)
	await process_frame
	return lab.state == "tactic" and (lab.tactic_sheet.visible or lab.pins_view.visible)

func _landscape(label: String) -> void:
	root.size = LANDSCAPE
	for i in 4: await process_frame
	var panel = lab.shop_panel
	if panel.is_visible_in_tree() and panel.choice_sheet.visible:
		_check(panel._dim.get_global_rect().encloses(root.get_visible_rect()), "%s: the whole screen stays dimmed behind the sheet when it turns (%s)" % [label, panel._dim.size])
	await _capture(label)
	root.size = PORTRAIT
	for i in 4: await process_frame

## A tactic confirmed on its sheet: the sheet's words, then its one button.
func _confirm_tactic(uid: String, words: String, button: String, capture: String = "") -> void:
	_check(await _tap_card(uid) and lab.tactic_sheet.visible and lab.tactic_sheet.prompt.text.contains(words), "tapping the card asks to confirm: %s" % lab.tactic_sheet.prompt.text)
	_check(lab.tactic_sheet.button(0) != null and lab.tactic_sheet.button(0).text == button, "the sheet's button reads %s" % button)
	if not capture.is_empty():
		await _capture(capture)
		await _landscape(capture + "_landscape")
	await _tap(lab.tactic_sheet.button(0))
	await process_frame
	await process_frame

func _opener() -> void:
	await _aim()
	# Frame 1: Quench, then a strike that fells the Glass Pin.
	var quench := await _deal("consumable.quench")
	await _confirm_tactic(quench, "Quench: No pin cracks for the rest of this match.", "Quench the Rack")
	_check(lab.state == "aim" and lab.match_quenched and not lab.equipment.options().any(func(o): return o.uid == quench), "Quench is played and spent; the match is quenched")
	played["quench"] = true
	var glass_state: int = lab.run.effects_state
	var first := await _c46_frame([STRIKE], "the opener, quenched")
	_check(GLASS_SPOT in first.fallen, "the strike fells the Glass Pin (%s)" % str(first.fallen))
	_check(lab.run.rack[GLASS_SPOT].item_id == "pin.glass" and int(lab.run.effects_state) == glass_state and lab.run.transformed.is_empty(), "quenched, the Glass Pin draws nothing and stays Glass")
	_check(first.lines.has("Quench: No pin cracks for the rest of this match."), "the log names Quench")
	_check(not bool(first.match_over), "the opener goes on to a second frame")
	await _focus_accept(lab.next_rack)
	# Frame 2: the Powder Keg on the Ruby Pin, then the Hard Hat before roll 2.
	await _aim()
	var keg := await _deal("consumable.powder_keg")
	_check(await _tap_card(keg) and lab.pins_view.picking and lab.pins_view.title.text.contains("Powder Keg: Which pin bursts when it falls this frame?"), "tapping the Powder Keg asks which pin, on the Pins view")
	_check(not lab.tactic_sheet.visible and lab.pins_view._tiles.filter(func(t): return String(t.name).begins_with("Pin_") and not t.disabled).size() == 10, "the rack map offers the ten standing pins")
	await _tap(lab.pins_view.tile("Pin_%d" % KEG_SPOT))
	_check(lab.pins_view.detail.text.begins_with("The %d-pin: Ruby Pin" % KEG_SPOT) and not lab.pins_view.choose_button.disabled and lab.pins_view.choose_button.text == "Prime",
		"tapping pin 6 reads it and readies Prime: %s" % lab.pins_view.detail.text)
	await _capture("c46_keg_pick")
	await _landscape("c46_keg_pick_landscape")
	await _tap(lab.pins_view.choose_button)
	await process_frame
	await process_frame
	_check(lab.state == "aim" and Tactics.keg(lab.frame_actions) == KEG_SPOT and int(lab.frame_context().get("keg", 0)) == KEG_SPOT, "pin 6 is primed for the frame")
	_check(lab.motion.tacticals.marker.text.contains("Powder Keg · Pin 6 bursts as it falls · THIS FRAME ONLY") and lab.motion.tacticals.marker.text.contains("Quench · No pin cracks · THIS MATCH"),
		"the hand's marker names the keg and the quench: %s" % lab.motion.tacticals.marker.text)
	played["keg"] = true
	var second := await _c46_frame([RIGHT_EDGE, CLEANUP], "the opener, the Powder Keg and the Hard Hat", _brace)
	var roll1: Dictionary = second.reports[0]
	_check(KEG_SPOT in roll1.roll_result.fallen_positions, "the right-edge throw fells the Ruby Pin (%s)" % str(roll1.roll_result.fallen_positions))
	var bursts: Array = roll1.knockdown_log.get("blasts", []).filter(func(b): return String(b.kind) == "fall" and int(b.source_position) == KEG_SPOT)
	_check(bursts.size() == 1, "it bursts as it falls (%s)" % str(roll1.knockdown_log.get("blasts", [])))
	var ruby: Array = _events(second.result, "pin:%d" % KEG_SPOT).filter(func(e): return e.op == "add_value")
	_check(not ruby.is_empty() and ruby.all(func(e): return float(e.amount) == 0.0 and e.has("keg_from")) and second.lines.any(func(l): return l.begins_with("Pin 6 Ruby Pin +0 Value (Powder Keg: ") and l.ends_with(" lost in the burst)")),
		"the Ruby Pin adds no Value, and the log says what the burst cost: %s" % str(second.lines.filter(func(l): return l.begins_with("Pin 6"))))
	_check(second.lines.has("Powder Keg: Pin 6 (Ruby Pin) was primed to burst as it fell, and added no Value this frame."), "the log names the keg")
	# Roll 2, braced.
	_check(second.reports.size() == 2, "the frame has its second roll")
	if second.reports.size() == 2:
		var braced: Dictionary = second.reports[1].knockdown_log
		var own: Array = braced.knockdowns.map(func(k): return int(k.position))
		_check(braced.get("braced") == true and not own.is_empty() and braced.knockdowns.all(func(k): return k.cause == "ball"), "under the Hard Hat only the ball knocks pins down on roll 2 (%s)" % str(braced.knockdowns.map(func(k): return [k.position, k.cause])))
		var per: Array = _events(second.result, "roll:2").filter(func(e): return e.get("per", "") == "direct")
		_check(per.size() == 1 and int(per[0].count) == own.size() and float(per[0].amount) == 10.0 * own.size(), "each of its %d pins pays +10 Value (%s)" % [own.size(), str(per)])
		_check(second.lines.has("Hard Hat: Only the ball could knock pins down on roll 2, +10 Value for each."), "the log names the Hard Hat")
	_check(lab.run.rack[GLASS_SPOT].item_id == "pin.glass", "still quenched: the Glass Pin stays Glass")
	await _capture("c46_keg")
	var last := second
	while not bool(last.match_over):
		await _focus_accept(lab.next_rack)
		last = await _c46_frame([STRIKE], "the opener frame")
	_check(lab.division.outcome != "lost", "the opener is won")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.state == "shop", "the opener's shop")
	await _leave_shop()

## Before roll 2: the Hard Hat, confirmed on its sheet.
func _brace() -> void:
	var hat := await _deal("consumable.hard_hat")
	await _confirm_tactic(hat, "Hard Hat: On this roll only the ball can knock pins down", "Brace the Pins", "c46_hard_hat")
	_check(lab.state == "aim" and Tactics.braced(lab.frame_actions, 2), "the pins are braced for roll 2")
	played["brace"] = true

## The feature's shop: the Smelter, then the Pattern Shop, with real taps.
func _workshop() -> void:
	var run = lab.run
	var panel = lab.shop_panel
	_check(panel.workshop_row.visible and panel.smelt_button.text == "Smelter · Melt One" and not panel.smelt_button.disabled and panel.cast_button.text == "Pattern Shop · Copy" and not panel.cast_button.disabled,
		"the shop shows both workshop buttons, ready: %s / %s" % [panel.smelt_button.text, panel.cast_button.text])
	_check(_fits([panel.smelt_button, panel.cast_button, panel.continue_button]), "the workshop row fits the screen; the shop is no wider for it")
	_check(_whole(panel.smelt_button) and _whole(panel.cast_button), "both workshop labels are shown whole")
	var shown: String = panel.smelt_button.text
	panel.smelt_button.text = "Smelter · " + "Melt an item into a random rarer one ".repeat(3)
	for i in 2: await process_frame
	_check(_fits([panel.smelt_button, panel.cast_button, panel.continue_button]), "a label of any length is cut short: the row never widens the shop")
	panel.smelt_button.text = shown
	for i in 2: await process_frame
	await _capture("c46_workshop")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	_check(_fits([panel.smelt_button, panel.cast_button, panel.continue_button]) and _whole(panel.smelt_button) and _whole(panel.cast_button), "and in landscape")
	await _capture("c46_workshop_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame
	# The Smelter: the first Charm, into a rarer one in its slot.
	await _tap(panel.smelt_button)
	await process_frame
	var refs: Array = lab._choice.get("targets", [])
	_check(lab._choice.get("kind", "") == "smelt" and panel.choice_prompt.text == "Smelter: Pick an item to melt" and "charm:1" in refs and "charm:2" in refs,
		"the Smelter asks for one item (%s): %s" % [str(refs), panel.choice_prompt.text])
	var money: int = run.money
	for ref in ["charm:2", "charm:1"]: # the sheet's first focus is not a pick; moving to a tile is
		panel.choice_button(refs.find(ref)).grab_focus()
		await process_frame
	_check(panel.choice_confirm.text == "Melt" and run.charms[0].item_id == CHARMS[0], "nothing melts before the confirm (%s)" % panel.choice_confirm.text)
	_check(panel.choice_detail.text.contains("Melts into a random Uncommon Charm"), "the sheet says what it becomes: " + panel.choice_detail.text)
	await _capture("c46_smelt_pick")
	await _landscape("c46_smelt_pick_landscape")
	await _pick(refs.find("charm:1"))
	var poured: String = run.charms[0].item_id if run.charms.size() == 2 else ""
	_check(run.charms.size() == 2 and run.charms[1].item_id == CHARMS[1] and run.item(poured).rarity == "uncommon" and run.item(poured).category == "charm" and run.money == money and lab.shop.smelted == lab.shop.visit,
		"the first melts into an uncommon Charm, %s, for nothing; the second stays" % poured)
	_check(lab.shop_message == "Smelter: The Flat Bonus melted down into the %s." % run.name_of(poured), "the shop says so: " + lab.shop_message)
	_check(panel.smelt_button.text == "Smelter · Used" and panel.smelt_button.disabled and _whole(panel.smelt_button), "the Smelter is done for this visit")
	played["smelt"] = true
	await _capture("c46_smelted")
	# The Pattern Shop: another Ruby Pin, onto the 1-spot.
	var price: int = lab.shop.cast_price("pin.ruby", run)
	_check(price == 4, "a copy of the $5 Ruby Pin costs $%d" % price)
	if run.money < price:
		run.credit(price - run.money, "fixture: journey shop budget")
		lab._refresh_shop()
		print("J03C46 fixture: $%d held for the cast" % run.money)
	await _tap(panel.cast_button)
	await process_frame
	var ids: Array = lab._choice.get("targets", [])
	_check(lab._choice.get("kind", "") == "cast" and panel.choice_prompt.text == "Pattern Shop: Pick an item to copy" and "cast:pin.ruby" in ids and not ids.any(func(t): return t.begins_with("cast:charm.")) and "cast:pin.wood" not in ids,
		"the Pattern Shop offers the run's own items to copy, never Wood or a Charm (%s)" % str(ids))
	await _pick(ids.find("cast:pin.ruby"))
	var spots: Array = lab._choice.get("targets", [])
	_check(lab._choice.get("kind", "") == "cast_place" and panel.choice_prompt.text == "Cast the Ruby Pin · $%d: Set it" % price and "rack:1" in spots, "then where it goes: %s" % panel.choice_prompt.text)
	await _capture("c46_cast_place")
	await _landscape("c46_cast_place_landscape")
	money = run.money
	var wood: int = run.sale_value("rack:1")
	var rang: int = lab.motion.sound.last_at.get("shop.purchase", -1)
	await _pick(spots.find("rack:1"))
	_check(int(lab.motion.sound.last_at.get("shop.purchase", -1)) > rang, "CHA-CHING: paying for a cast rings the cash register")
	_check(run.rack[1].item_id == "pin.ruby" and int(run.rack[1].paid) == price and run.money == money - price + wood and lab.shop.cast_visit == lab.shop.visit, "another Ruby Pin stands at 1, for $%d" % price)
	_check(lab.shop_message == "Pattern Shop: Cast another Ruby Pin for $%d." % price, "the shop says so: " + lab.shop_message)
	_check(panel.cast_button.text == "Pattern Shop · Used" and panel.cast_button.disabled and _whole(panel.cast_button), "the Pattern Shop is done for this visit")
	played["cast"] = true
	await _leave_shop()

## Taps a choice tile, then confirms when the sheet asks to.
func _pick(index: int) -> void:
	_check(index >= 0, "the choice is on the sheet")
	if index < 0: return
	await _tap(lab.shop_panel.choice_button(index))
	await process_frame
	if lab.shop_panel.choice_sheet.visible and lab.shop_panel.choice_confirm.visible:
		await _tap(lab.shop_panel.choice_confirm)
		await process_frame

func _feature() -> void:
	await _aim()
	await process_frame
	_check(not lab.match_quenched and not lab.motion.tacticals.marker.text.contains("Quench"), "a new match: Quench is spent (%s; %s)" % [str(lab.match_quenched), lab.motion.tacticals.marker.text])
	var last := await _c46_frame([STRIKE], "the feature")
	while not bool(last.match_over):
		await _focus_accept(lab.next_rack)
		last = await _c46_frame([STRIKE], "the feature frame")
	_check(lab.division.outcome != "lost", "the feature is won")
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.state == "shop", "the feature's shop")

func _gauge() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Gauge's introduction", ROLL_FRAMES)
	_check(lab.hud.intro_body.text.contains("Pressure Gauge"), "Gauge's introduction names Pressure Gauge")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim" and lab.status.text.contains("Pressure Gauge"), "Gauge's match ready, its status written")
	var rules: Array = lab.division.rules()
	var needle := RivalRules.needle(rules, lab.division.target())
	_check(rules == ["boss_rule.pressure_gauge"] and needle > 0, "Gauge plays Pressure Gauge, the needle at %d" % needle)
	if lab.run.money < Tactics.BLOWDOWN_COST:
		lab.run.credit(Tactics.BLOWDOWN_COST - lab.run.money, "fixture: journey shop budget")
		print("J03C46 fixture: $%d held for Blowdown" % lab.run.money)
	var blow := await _deal("consumable.blowdown")
	var money: int = lab.run.money
	await _confirm_tactic(blow, "Blowdown: Pressure Gauge is lifted for this frame, so it banks in full.", "Blow Down · $2")
	_check(lab.state == "aim" and lab.run.money == money - 2 and lab.run.ledger[-1].kind == "tactic" and lab.active_rules().is_empty(), "Blowdown is paid for and lifts the needle ($%d to $%d)" % [money, lab.run.money])
	_check(lab.hud.badge.text.contains("Pressure Gauge lifted this frame"), "the badge says so: " + lab.hud.badge.text)
	_check(lab.motion.tacticals.marker.text.contains("Blowdown · Pressure Gauge lifted · THIS FRAME ONLY"), "and the hand's marker: " + lab.motion.tacticals.marker.text)
	played["blowdown"] = true
	await _capture("c46_blowdown")
	await _landscape("c46_blowdown_landscape")
	var small := await _c46_frame([RIGHT_EDGE, GUTTER], "Gauge, a small frame blown down")
	_check(int(small.result.score) > 0 and int(small.result.score) < needle and small.banked == int(small.result.score), "under the needle (%d of %d), it banks in full: %d" % [int(small.result.score), needle, small.banked])
	_check(small.lines.has("Blowdown: Pressure Gauge was lifted for this frame ($2 paid).") and not small.lines.any(func(l): return l.begins_with("Pressure Gauge:")), "the log names Blowdown, and Pressure Gauge judges nothing")
	await _capture("c46_blown")
	if not bool(small.match_over):
		await _focus_accept(lab.next_rack)
		await _aim()
		_check(lab.active_rules() == ["boss_rule.pressure_gauge"] and not lab.hud.badge.text.contains("lifted"), "the next frame is under the needle again: " + lab.hud.badge.text)

## One frame: the given throws in order (CLEANUP for a second roll none is given for;
## `before_roll_2` runs before it), then the bank checked against an independent
## resolution with the rules in force, the frame's context and each roll's tactical card.
func _c46_frame(shots: Array, label: String, before_roll_2 := Callable()) -> Dictionary:
	var rules: Array = lab.active_rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var before: int = lab.history.size()
	await _throw(shots[0])
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		await _aim()
		if before_roll_2.is_valid():
			await before_roll_2.call()
		await _throw(shots[1] if shots.size() > 1 else CLEANUP)
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var extras := {}
	for roll in lab.frame_tactics:
		extras[int(roll)] = lab.frame_tactics[roll]
	rules = lab.active_rules() # a tactic played during the frame (Blowdown) lifts its rule for the bank
	var built := Builder.build(loadout, lab.content.catalogue, reports, extras, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(st): return String(st.text))
	var fallen: Array = []
	for r in reports: fallen.append_array(r.roll_result.fallen_positions)
	print("J03C46 %s: category=%s score=%d banked=%d expected=%d value=%s mult=%s extras=%s keg=%d fallen=%s rules=%s" % [label, scored.result.category, int(scored.result.score), scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), str(extras), int(context.get("keg", 0)), str(reports.map(func(r): return r.roll_result.fallen_positions)), str(rules)])
	for l in lines: print("J03C46   " + l)
	_check(built.ok and scored.banked == banked and int(scored.result.score) == int(expected.score), "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines, "fallen": fallen}

## Each control lies wholly on the screen.
## True when a button's label is shown whole, not cut short with an ellipsis.
func _whole(button: Button) -> bool:
	var font: Font = button.get_theme_font("font")
	var room: float = button.size.x - button.get_theme_stylebox("normal").get_minimum_size().x
	var need: float = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size")).x
	if need > room:
		print("J03C46 cut short: %s needs %d of %d" % [button.text, int(need), int(room)])
	return need <= room

func _fits(controls: Array) -> bool:
	var screen := Rect2(Vector2.ZERO, Vector2(root.size))
	for control in controls:
		var rect: Rect2 = root.get_screen_transform() * control.get_global_rect()
		if not screen.grow(1.0).encloses(rect):
			print("J03C46 off screen: %s %s in %s" % [control.name, str(rect), str(screen)])
			return false
	return true

static func _events(result: Dictionary, source: String) -> Array:
	return result.get("events", []).filter(func(e): return String(e.get("source", "")) == source)

func _capture(label: String) -> void:
	print("J03C46 %s lab=%s rules=%s score=%d money=%d" % [label, lab.state, str(lab.active_rules()), lab.division.match_score, lab.run.money])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
