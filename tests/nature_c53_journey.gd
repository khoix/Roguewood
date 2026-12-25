extends "res://tests/nature_c52_journey.gd"
## J03C53 (E18-C53, W21-12, DC-NA3): Nature's four tactical cards and the Greenhouse in the
## real game, on the C53 fixture League (--content=nature_c53): a Mushroom Pin at 6 and a
## Honeycomb Pin at 10 among Wood Pins. Logged fixture steps deal the cards (and three House
## Balls), make the opener three frames, and later give the Greenhouse, as if bought. Then
## real input, card taps, picks on the Pins view and throws:
##   frame 1: the Smoker cannot be armed, for no pin is honeyed; Leap Year, confirmed on its
##            sheet, turns Spring to Summer, and no second card goes with that roll. The
##            Honeycomb honeys the leave, and now the Smoker arms: honeyed pins fall to other
##            pins too, and still pay;
##   frame 2: Tanglevine ties the 7 to the 10 on the Pins view (saved and read back): the 10
##            falls to the ball and the 7 across the lane falls with it. Replant stands the 10
##            back up (saved and read back), and it falls and pays again;
##   frame 3: before roll 2 Tanglevine ties the Mushroom Pin that grew back to the 7;
##   the shop: with a Greenhouse an offer's page can keep it: it stays through a reroll, one
##            at a time, and the next visit sells it $1 cheaper;
##   Queenie (Honeytrap): the Smoker frees the pins her trap holds.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const SMOKER := "consumable.smoker"
const LEAP := "consumable.leap_year"
const REPLANT := "consumable.replant"
const VINE := "consumable.tanglevine"
const ALL_SPOTS := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

var inputs := {}
var journey := "J03C53" # the name in its log lines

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
	_check(lab.content.id == "nature_c53", "the C53 fixture League is loaded")
	_check(lab.run.rack[6].item_id == "pin.mushroom" and lab.run.rack[10].item_id == "pin.honeycomb", "the kit racks a Mushroom Pin at 6 and a Honeycomb Pin at 10")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_cards_fixture()
	await _leap_and_smoke()
	await _tie_and_replant()
	await _tie_the_regrown()
	await _greenhouse()
	await _smoke_the_trap()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C53_OK")
	quit(0 if failures.is_empty() else 1)

func _cards_fixture() -> void:
	var run = lab.run
	for uid in run.cards.keys(): run.cards.erase(uid)
	for i in 3: _check(run.place("ball.house", 0, "card:new").is_empty(), "a House Ball joins the deck")
	_set_target(0, TARGET, 3)
	print("J03C53 fixture: a deck of three House Balls, a three-frame opener")

## Every card not yet played this match, in hand.
func _deal() -> void:
	super()
	lab.equipment.hand = lab.equipment.hand.filter(func(uid): return uid not in lab.equipment.exhausted)

## Deals one card of the item into this hand (a logged fixture step).
func _dealt(item_id: String) -> String:
	var known: Array = lab.run.cards.keys()
	_check(lab.run.place(item_id, 0, "card:new").is_empty(), "a %s card joins the deck" % item_id)
	_deal_all()
	for i in 2: await process_frame
	print("%s fixture: %s dealt" % [journey, item_id])
	return lab.run.cards.keys().filter(func(uid): return uid not in known)[0]

## A tap, and nothing after it: what it opens is answered by the next one.
func _press(control: Control) -> void:
	only_pick = true
	await _tap(control)
	only_pick = false

## The pairs the next roll's lane will tie.
func _ties() -> Array:
	return lab.Tactics.vines(lab.frame_actions, lab.frame_reports)

func _spent(uid: String) -> bool:
	return not lab.equipment.options().any(func(o): return o.uid == uid)

func _tap_card(uid: String) -> void:
	await _press(lab.card_hand.button_for(uid))
	for i in 2: await process_frame

## The frame's inputs before its first roll; `_banked` adds what came between.
func _open_frame() -> void:
	_deal_all()
	await _aim()
	var rules: Array = lab.division.rules()
	inputs = {"rules": rules, "loadout": RivalRules.frame_loadout(rules, lab.run.loadout()), "context": RivalRules.frame_context(rules, lab.frame_context())}

func _bowl(shot: Array, spin: float) -> Dictionary:
	var armed: bool = await _arm_card("ball.house", "")
	_check(armed, "a House Ball arms (%s, armed %s, %s)" % [str(lab.equipment.options().map(func(o): return [o.uid, o.item_id])), lab.armed_ball, lab.status.text])
	var report: Dictionary = await _throw(shot, spin)
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), "next roll or scoring", ROLL_FRAMES)
	return report

func _banked(label: String, between: Dictionary, extras: Dictionary = {}) -> Dictionary:
	var scored := await _scored()
	var reports: Array = lab.frame_reports.duplicate()
	var built := Builder.build(inputs.loadout, lab.content.catalogue, reports, extras, inputs.context.merged(between, true))
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(inputs.rules, expected).score if built.ok else -1
	print("%s %s: category=%s banked=%d expected=%d fallen=%s" % [journey, label, scored.result.category, scored.banked, banked, str(reports.map(func(r): return _sorted(r.roll_result.fallen_positions)))])
	for text in _log_texts(): print(journey + "   " + text)
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over)}

func _honey(left: Array) -> Dictionary:
	var out := {}
	for p in left: out[p] = 25
	return out

## The same page in both layouts: closed, the screen turned, and opened again.
func _turned(label: String, close: Callable = Callable(), open: Callable = Callable()) -> void:
	await _capture(label)
	for size in [LANDSCAPE, PORTRAIT]:
		if close.is_valid(): await close.call()
		root.size = size
		for i in 10: await process_frame
		if open.is_valid(): await open.call()
		for i in 4: await process_frame
		if size == LANDSCAPE: await _capture(label + "_landscape")

## The save read back into the game, in the middle of a frame.
func _reread() -> void:
	if lab.save_store == null: return
	var read: Dictionary = lab.save_store.read("attempt")
	lab.frame_actions = []
	lab.frame_leave = {}
	lab._restore(read.payload)
	await _aim()

func _open_tiles() -> Array:
	var open: Array = lab.pins_view._tiles.filter(func(t): return not t.disabled).map(func(t): return int(String(t.name).get_slice("_", 1)))
	open.sort()
	return open

func _choose(position: int) -> void:
	await _press(lab.pins_view.tile("Pin_%d" % position))
	await _press(lab.pins_view.choose_button)
	for i in 3: await process_frame

## Each control's text fits inside it, the control is inside its page, and the page on the screen.
func _fits(controls: Array, page: Control) -> bool:
	return root.get_visible_rect().encloses(page.get_global_rect()) and controls.all(func(c): return c.is_visible_in_tree() and c.get_combined_minimum_size().x <= c.size.x + 0.5 and page.get_global_rect().encloses(c.get_global_rect()))

func _marker() -> String:
	return lab.motion.tacticals.marker.text

func _leap_and_smoke() -> void:
	await _open_frame()
	var smoker := await _dealt(SMOKER)
	await _tap_card(smoker)
	_check(lab.armed_tactical.is_empty() and lab.status.text.contains("Smoker is played while honey holds a standing pin."), "with no honey the Smoker stays in the hand, and the game says why: %s" % lab.status.text)
	var leap := await _dealt(LEAP)
	_check(lab.season() == "spring", "the opener begins in Spring")
	await _tap_card(leap)
	_check(lab.state == "tactic" and lab.tactic_sheet.visible and lab.tactic_sheet.prompt.text == "Leap Year: Turn Spring to Summer? The year stays a season ahead." and lab.tactic_sheet.button(0).text == "Turn to Summer", "Leap Year asks to confirm, naming both seasons: %s" % lab.tactic_sheet.prompt.text)
	await _turned("c53_leap_year", func(): await _press(lab.tactic_sheet.cancel), func(): await _tap_card(leap))
	await _press(lab.tactic_sheet.button(0))
	for i in 3: await process_frame
	_check(lab.state == "aim" and lab.season() == "summer" and await _bar_says("summer") and lab.run.season_shift == 1 and _spent(leap), "it is Summer, on the match bar too, and the card is spent")
	_check(_marker().contains("Leap Year · Now Summer · A SEASON AHEAD"), "the hand's marker says so: %s" % _marker())
	var vine := await _dealt(VINE)
	await _tap_card(vine)
	_check(lab.state == "aim" and lab.status.text.contains("One tactical card per roll."), "a second card waits for the next roll")
	lab.run.cards.erase(vine)
	var first := await _bowl(EDGE_SHOT, 0.0)
	var left: Array = _sorted(first.knockdown_log.standing)
	_check(_sorted(first.roll_result.fallen_positions) == [6, 9, 10] and lab.frame_leave == {"honey": _honey(left), "regrown": [6]}, "the Honeycomb honeys the leave, and the Mushroom grows back (%s)" % str(lab.frame_leave))
	await _tap_card(smoker)
	_check(lab.armed_tactical == smoker, "now the Smoker arms")
	await _capture("c53_smoker")
	var second := await _bowl(HOOK, HOOK_SPIN)
	var freed: Array = second.knockdown_log.knockdowns.filter(func(k): return int(k.position) in left)
	_check(bool(lab.lane.rules.get("honey_off", false)) and freed.any(func(k): return k.cause == "pin"), "smoked, honeyed pins fall to other pins too (%s)" % str(freed.map(func(k): return [k.position, k.cause])))
	var frame := await _banked("frame 1, Leap Year and the Smoker", {"season": "summer", "honey": _honey(left), "regrown": [6]}, {2: [SMOKER]})
	_check(freed.size() > 1 and freed.all(func(k): return _paid(frame.result, int(k.position)) == 35.0), "and each still pays its 10 and its honey's 25")
	_check(_says("Leap Year: The season moved on to Summer, and stays one ahead for the rest of the run."), "the log says what Leap Year did")
	_check(_spent(smoker), "the Smoker is spent")
	await _capture("c53_smoker_log")
	await _focus_accept(lab.next_rack)

func _tie_and_replant() -> void:
	await _open_frame()
	_check(lab.season() == "autumn", "frame 2 is a season ahead too: Autumn")
	var vine := await _dealt(VINE)
	await _tap_card(vine)
	_check(lab.pins_view.picking and lab.pins_view.title.text == "Tanglevine: Which standing pin do you tie?" and _open_tiles() == ALL_SPOTS, "Tanglevine asks for a pin on the Pins view: %s" % lab.pins_view.title.text)
	await _choose(7)
	_check(lab.pins_view.picking and lab.pins_view.title.text == "Tanglevine: Tie pin 7 to which pin?" and _open_tiles() == ALL_SPOTS.filter(func(p): return p != 7) and lab.pins_view.choose_button.text == "Tie" and lab.run.cards.has(vine), "then for the other, any of the rest, and nothing is spent yet: %s" % lab.pins_view.title.text)
	await _press(lab.pins_view.tile("Pin_10"))
	await _turned("c53_tanglevine_pick", func():
		await _press(lab.pins_view.close_button)
		_check(lab.state == "aim" and not _spent(vine), "Cancel puts the Tanglevine back"), func():
		await _tap_card(vine)
		await _choose(7)
		await _press(lab.pins_view.tile("Pin_10")))
	_check(_fits([lab.pins_view.choose_button, lab.pins_view.close_button], lab.pins_view.sheet), "the pick's buttons fit")
	await _choose(10)
	_check(lab.state == "aim" and _ties() == [[7, 10]] and _spent(vine), "the 7 and the 10 are tied (%s)" % str(_ties()))
	_check(_marker().contains("Tanglevine · Pins 7 and 10 tied · THIS FRAME ONLY"), "the hand's marker says so: %s" % _marker())
	await _reread()
	_check(_ties() == [[7, 10]] and _spent(vine), "the tie comes back from the save, and the card does not")
	_deal_all()
	await _capture("c53_tied")
	var first := await _bowl(EDGE_SHOT, 0.0)
	var pull: Array = first.knockdown_log.knockdowns.filter(func(k): return int(k.position) == 7)
	_check(pull.size() == 1 and pull[0].cause == "vine" and int(pull[0].source_position) == 10, "the 10 falls to the ball, and the 7 across the lane falls with it (%s)" % str(pull))
	var left: Array = _sorted(first.knockdown_log.standing)
	var fell: Array = _sorted(first.roll_result.fallen_positions)
	var replant := await _dealt(REPLANT)
	await _tap_card(replant)
	_check(lab.pins_view.picking and lab.pins_view.title.text == "Replant: Which fallen pin stands up?" and _open_tiles() == fell.filter(func(p): return p != 6) and lab.pins_view.choose_button.text == "Replant", "Replant offers the fallen pins, but not the Mushroom that stands again (%s)" % str(_open_tiles()))
	await _press(lab.pins_view.tile("Pin_10"))
	_check(lab.pins_view.detail.text.contains("Honeycomb Pin"), "a fallen pin can be read before it is chosen: %s" % lab.pins_view.detail.text)
	await _turned("c53_replant_pick", func(): await _press(lab.pins_view.close_button), func():
		await _tap_card(replant)
		await _press(lab.pins_view.tile("Pin_10")))
	await _choose(10)
	await _aim()
	_check(lab.frame_leave == {"honey": _honey(left), "regrown": [6, 10]} and _standing() == _sorted(left + [6, 10]) and lab.lane.pins.has(10), "the 10 stands on the lane again (%s)" % str(_standing()))
	_check(_marker().contains("Replant · Pin 10 stands again · THIS FRAME ONLY"), "the hand's marker says so: %s" % _marker())
	await _reread()
	_check(lab.frame_leave == {"honey": _honey(left), "regrown": [6, 10]} and _standing() == _sorted(left + [6, 10]) and _spent(replant), "it comes back from the save, and the card does not")
	_check(_ties().is_empty(), "the vine is spent")
	_deal_all()
	await _capture("c53_replanted")
	var second := await _bowl(EDGE_SHOT, 0.0)
	_check(10 in _sorted(second.roll_result.fallen_positions), "the 10 falls again")
	var frame := await _banked("frame 2, Tanglevine and Replant", {"season": "autumn", "honey": _honey(left), "regrown": [6, 10]})
	_check(_paid(frame.result, 10) == 20.0, "and pays again (%s)" % str(_paid(frame.result, 10)))
	_check(_says("Tanglevine: Pins 7 and 10 were tied together this frame.") and _says("Replant: Pin 10 was stood back up before roll 2."), "the log says what both cards did")
	await _capture("c53_replant_log")
	await _focus_accept(lab.next_rack)

func _tie_the_regrown() -> void:
	await _open_frame()
	_set_target(0, lab.division.match_score + 1)
	print("J03C53 fixture: the opener's target lowered to %d" % (lab.division.match_score + 1))
	var first := await _bowl(EDGE_SHOT, 0.0)
	var left: Array = _sorted(first.knockdown_log.standing)
	await _tap_card(await _dealt(VINE))
	_check(_open_tiles() == _sorted(left + [6]), "before roll 2 only the pins standing now can be tied (%s)" % str(_open_tiles()))
	await _choose(6)
	await _choose(7)
	_check(_ties() == [[6, 7]], "the Mushroom that grew back is tied to the 7 (%s)" % str(_ties()))
	var second := await _bowl(EDGE_SHOT, 0.0)
	var pull: Array = second.knockdown_log.knockdowns.filter(func(k): return int(k.position) == 7)
	_check(pull.size() == 1 and pull[0].cause == "vine", "and pulls it down, honey and all (%s)" % str(pull))
	var frame := await _banked("frame 3, a regrown pin tied", {"season": "winter", "honey": _honey(left), "regrown": [6]})
	_check(_paid(frame.result, 7) == 35.0 and bool(frame.match_over), "the 7 pays its honey, and the match is won")

func _open_offer(index: int) -> void:
	await _press(lab.shop_panel.offer_buttons[index])
	for i in 4: await process_frame

func _keep(index: int) -> void:
	await _open_offer(index)
	await _press(lab.shop_panel.keep_button)
	for i in 3: await process_frame

## The offers the save holds as kept: each choice is saved as it is made.
func _saved_kept(slots: Array, label: String) -> void:
	if lab.save_store == null: return
	var saved: Array = lab.save_store.read("attempt").payload.shop.offers
	_check(range(saved.size()).filter(func(i): return saved[i].has("kept")) == slots, "the save has what was %s" % label)

func _greenhouse() -> void:
	await _to_shop("the opener")
	var run = lab.run
	var panel = lab.shop_panel
	await _open_offer(0)
	_check(panel.offer_sheet.visible and not panel.keep_button.visible, "without a Greenhouse no offer can be kept")
	await _press(panel.offer_back)
	run.money = 60
	_check(run.place("shop_upgrade.greenhouse", 0, "upgrade:new").is_empty(), "the Greenhouse is the run's")
	lab._refresh_shop()
	print("J03C53 fixture: the Greenhouse given, $60 held")
	var id: String = lab.shop.offers[0].item_id
	var other: String = lab.shop.offers[1].item_id
	var full: int = lab.shop.offers[0].price
	await _keep(1)
	_check(lab.shop.offers[1].has("kept") and lab.shop_message == "Greenhouse: %s waits for your next visit, $1 cheaper." % run.name_of(other), "an offer is kept from its own page: %s" % lab.shop_message)
	_saved_kept([1], "kept")
	await _open_offer(0)
	_check(panel.keep_button.visible and panel.keep_button.text == "Keep" and _fits([panel.offer_back, panel.keep_button, panel.buy_button], panel.offer_sheet), "the page's three buttons fit")
	await _turned("c53_keep", func(): await _press(panel.offer_back), func(): await _open_offer(0))
	await _press(panel.keep_button)
	for i in 3: await process_frame
	_check(lab.shop.offers[0].has("kept") and not lab.shop.offers[1].has("kept") and lab.shop_message == "Greenhouse: %s waits for your next visit, $1 cheaper. %s let go." % [run.name_of(id), run.name_of(other)], "keeping another lets it go: %s" % lab.shop_message)
	_check(panel.offer_buttons[0].tag_text == "KEPT" and panel.offer_buttons[1].tag_text != "KEPT", "the kept offer wears its tab")
	await _press(panel.reroll_button)
	for i in 3: await process_frame
	_check(lab.shop.offers[0].item_id == id and lab.shop.offers[0].price == full and lab.shop.offers[1].item_id != other, "a reroll leaves it")
	await _open_offer(0)
	_check(panel.keep_button.text == "Let Go" and panel.offer_kind.text.ends_with(" · Kept"), "its page can let it go: %s" % panel.offer_kind.text)
	await _press(panel.keep_button)
	for i in 3: await process_frame
	_check(not lab.shop.offers[0].has("kept") and lab.shop_message == "Greenhouse: %s let go." % run.name_of(id), "and does: %s" % lab.shop_message)
	_saved_kept([], "let go")
	await _keep(0)
	for i in 20: await process_frame
	await _turned("c53_kept")
	_saved_kept([0], "kept again")
	await _leave_shop()
	await _aim()
	_check(lab.season() == "winter", "the second match opens in Autumn, a season ahead: Winter (%s)" % lab.season())
	_set_target(1, 1)
	await _open_frame()
	await _bowl(HOOK, HOOK_SPIN)
	if lab.state != "scoring": await _bowl(CLEANUP, 0.0)
	var frame := await _scored()
	_check(bool(frame.match_over), "the feature is won")
	await _to_shop("the feature")
	_check(lab.shop.offers[0].item_id == id and lab.shop.offers[0].price == full - 1, "the next visit still has it, $1 cheaper (%s)" % str(lab.shop.offers[0]))
	await _open_offer(0)
	_check(panel.buy_button.text == "Buy $%d" % (full - 1), "and its page says so: %s" % panel.buy_button.text)
	var money: int = run.money
	var charms: int = run.charms.size()
	await _press(panel.buy_button)
	for i in 3: await process_frame
	_check(run.charms.size() == charms + 1 and run.charms[-1].item_id == id and run.money == money - (full - 1), "it is bought at that price")
	_check(panel.offer_buttons[0].tag_text == "SOLD", "and its tab says Sold (%s)" % panel.offer_buttons[0].tag_text)
	await _leave_shop()

func _smoke_the_trap() -> void:
	await _boss("Queenie", ["boss_rule.honeytrap"], ["Honeytrap"], Lane.MOSS)
	lab.run.rack[10] = Inventory._entry("pin.wood", 0)
	lab.run.charms.clear()
	lab._new_roll()
	print("J03C53 fixture: a Wood Pin in the Honeycomb's place, so only the trap holds; the bought Charm put away")
	_set_target(2, 1)
	await _open_frame()
	var season: String = lab.season()
	var first := await _bowl(EDGE_SHOT, 0.0)
	var left: Array = _sorted(first.knockdown_log.standing)
	var trap := {}
	for p in left: trap[p] = 0
	_check(lab.frame_leave == {"honey": trap, "regrown": [6]}, "Queenie's trap holds the leave for nothing (%s)" % str(lab.frame_leave))
	var smoker := await _dealt(SMOKER)
	await _tap_card(smoker)
	_check(lab.armed_tactical == smoker, "the Smoker arms against it")
	var second := await _bowl(HOOK, HOOK_SPIN)
	_check(second.knockdown_log.knockdowns.any(func(k): return int(k.position) in left and k.cause == "pin"), "and its pins fall to other pins")
	await _banked("Queenie, smoked", {"season": season, "honey": trap, "regrown": [6]}, {2: [SMOKER]})

func _capture(label: String) -> void:
	print("J03C53 %s lab=%s season=%s lane=%s score=%d" % [label, lab.state, lab.season(), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
