extends "res://tests/spectral_c37_journey.gd"
## J03C38 (E18-C38, DC-SP3): the rest of Spectral's initial items in the real game, on
## the C34 fixture League (--content=spectral_c34, whose catalogue keeps Spectral's
## pending items). The six are not offered yet (shop weight 0 until E22-L05), so logged
## fixture steps seat Flat Bonus and Reflection, a Séance Table and an Echo Stall, and
## deal each tactical card into the hand before the match that plays it. Real input:
##   opener: Ghost Step, armed by a tap: the strike's ball passes through the head pin
##            (the knockdown log reports it; the ball never knocks it down itself);
##   every shop: the Séance Table's first offer is a retrigger or phase item; the Echo
##            Stall offers a copy of a Charm the run owns, and the first visit buys it
##            by a tap though the run owns that Charm already;
##   feature: Echo Call, armed: the throw's last pin down scores again, the line naming it;
##   the Hush (Silence, the Mirror Line): Still Air, armed: the throw plays on House Oil,
##            so the Mirror Line never turns the ball;
##   the Winter Widow (Charm Freeze): Changeling, tapped and answered on its sheet, puts
##            Reflection first for the frame: Reflection is frozen and Flat Bonus pays;
##            later frames have the run's own order.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const Tactics = preload("res://src/rules/tactics.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const Shop = preload("res://src/rules/shop.gd")
const BATCH := ["consumable.ghost_step", "consumable.echo_call", "consumable.changeling", "consumable.still_air", "shop_upgrade.seance_table", "shop_upgrade.echo_stall"]
var seance_checked := 0
var copy_bought := ""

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
	_check(lab.content.id == "spectral_c34", "the C34 fixture League is loaded")
	var items: Array = lab.content.catalogue.items.filter(func(i): return i.id in BATCH)
	_check(items.size() == BATCH.size() and items.all(func(i): return float(i.pool_weight) == 0.0), "the fixture's catalogue keeps Spectral's six last initial items, not offered yet")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	lab.run.charms = [Inventory._entry("charm.flat_bonus", 0), Inventory._entry("charm.reflection", 6)]
	lab.run.upgrades.append(Inventory._entry("shop_upgrade.seance_table", 6))
	lab.run.upgrades.append(Inventory._entry("shop_upgrade.echo_stall", 8))
	print("J03C38 fixture: Flat Bonus and Reflection; a Séance Table and an Echo Stall")
	await _ghost_step()
	await _echo_call()
	await _still_air()
	await _changeling()
	_check(seance_checked >= 4, "the Séance Table's first offer was judged at %d shops" % seance_checked)
	_check(not copy_bought.is_empty(), "an Echo Stall copy was bought")
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	for i in 60: await process_frame
	if failures.is_empty(): print("ROGUEWOOD_J03C38_OK")
	quit(0 if failures.is_empty() else 1)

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
	print("J03C38 fixture: a %s card (%s) dealt into the hand" % [item_id, uid])
	await process_frame
	return uid

## Arms a card thrown with the next roll; true when it is the armed tactical card.
func _arm_thrown(uid: String) -> bool:
	var button = lab.card_hand.button_for(uid)
	if button == null: return false
	await _tap(button)
	await process_frame
	return lab.armed_tactical == uid

func _ghost_step() -> void:
	await _wait_for(func(): return lab.state == "aim", "the opener ready")
	await _aim()
	var uid := await _deal("consumable.ghost_step")
	_check(await _arm_thrown(uid) and lab.card_rules().get("phase_first", false), "Ghost Step arms: the next throw phases")
	var before: int = lab.history.size()
	await _throw(STRIKE)
	var frame := await _bank_with("opener, a Ghost Step throw", before, {1: ["consumable.ghost_step"]})
	var first: Dictionary = frame.reports[0]
	var passed := int(first.knockdown_log.get("phased", 0))
	_check(passed in range(1, 11), "the ball passed through a pin (%d)" % passed)
	_check(not first.knockdown_log.knockdowns.any(func(k): return int(k.position) == passed and k.cause == "ball"), "the ball never knocked the pin it passed (%d) down itself" % passed)
	await _capture("c38_ghost_step")
	await _finish_match("the opener", frame)
	_check(not lab.run.cards.has(uid) and not lab.equipment.options().any(func(o): return o.uid == uid), "thrown with the opener's first roll, the card is spent")

func _echo_call() -> void:
	await _wait_for(func(): return lab.state == "aim", "the feature ready")
	await _aim()
	var uid := await _deal("consumable.echo_call")
	_check(await _arm_thrown(uid), "Echo Call arms")
	var before: int = lab.history.size()
	await _throw(STRIKE)
	var frame := await _bank_with("feature, an Echo Call throw", before, {1: ["consumable.echo_call"]})
	var first: Dictionary = frame.reports[0]
	var order := Builder.knockdown_order(first.knockdown_log, first.roll_result.fallen_positions)
	var repeats: Array = frame.result.events.filter(func(e): return int(e.get("repeat", 0)) > 0)
	_check(not order.is_empty() and _sorted(repeats) == [int(order[-1])] and frame.lines.filter(func(l): return l.contains("Echo Call)")).size() == 1,
		"Echo Call repeats the throw's last pin down (%s of %s), the line naming it" % [str(_sorted(repeats)), str(order)])
	await _capture("c38_echo_call")
	await _finish_match("the feature", frame)

func _still_air() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "the Hush's introduction")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Hush's match ready")
	_check(lab.division.rules() == ["boss_rule.silence"] and lab.lane.lane_condition == Lane.MIRROR, "the Hush: Silence on the Mirror Line")
	await _aim()
	var uid := await _deal("consumable.still_air")
	_check(await _arm_thrown(uid) and lab.card_rules().get("oil_hold", false), "Still Air arms: the next throw plays on House Oil")
	var before: int = lab.history.size()
	crossed = false
	_watch_mirror(lab.lane)
	await _throw(STRIKE)
	var frame := await _bank_with("the Hush, a Still Air throw", before, {1: ["consumable.still_air"]})
	_check(not crossed, "the Mirror Line never turned the ball")
	await _spectral_win("the Hush", {"match_over": frame.match_over})

func _changeling() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Widow's match ready")
	_check(lab.division.rules() == ["boss_rule.charm_freeze"], "the Winter Widow plays Charm Freeze")
	var row: Array = lab.run.charms.map(func(c): return c.item_id)
	_check(row.size() >= 2 and row[0] == "charm.flat_bonus" and row[1] == "charm.reflection", "the row starts Flat Bonus, Reflection (%s)" % str(row))
	await _aim()
	var uid := await _deal("consumable.changeling")
	_check(await _tap_card(uid) and lab.tactic_sheet.prompt.text.begins_with("Changeling: Which Charm"), "tapping Changeling asks which Charm moves")
	await _tap(lab.tactic_sheet.button(0)) # Charm 1: Flat Bonus
	await process_frame
	_check(lab.tactic_sheet.prompt.text.contains("Charm 1: Flat Bonus changes places with which"), "then which it swaps with: %s" % lab.tactic_sheet.prompt.text)
	await _tap(lab.tactic_sheet.button(0)) # Charm 2: Reflection
	await process_frame
	_check(lab.state == "aim" and lab.frame_actions.any(func(a): return a.kind == "swap_charms" and a.slots == [1, 2]), "Changeling is played: Charms 1 and 2 change places this frame")
	_check(lab.run.charms.map(func(c): return c.item_id) == row, "the run's own row is unchanged")
	var before: int = lab.history.size()
	await _throw(STRIKE)
	var frame := await _bank_with("the Widow, after Changeling", before, {})
	_check(frame.lines.has("Charm Freeze: Reflection, the leftmost Charm, did nothing") and frame.lines.has("Changeling: Flat Bonus and Reflection changed places this frame."),
		"Reflection, moved first, is the frozen one, and the log names the swap")
	_check(frame.lines.any(func(l): return l.begins_with("Charm 2 Flat Bonus +4 Mult")), "Flat Bonus pays from the second slot")
	await _capture("c38_changeling")
	await _spectral_win("the Winter Widow", {"match_over": frame.match_over})
	await _wait_for(func(): return lab.state in ["aim", "intro"], "Division 3 under way", ROLL_FRAMES)
	_check(not lab.frame_actions.any(func(a): return a.kind == "swap_charms") and lab.run.charms.map(func(c): return c.item_id).slice(0, 2) == ["charm.flat_bonus", "charm.reflection"],
		"the swap lasted its frame: the next frame has no swap, and the run's row keeps its own order")

## Every shop: the Séance Table's first offer, and the Echo Stall's copy (bought once).
func _leave_shop() -> void:
	var shop = lab.shop
	var first: Array = shop.offers.filter(func(o): return o.slot == 0)
	var id: String = first[0].item_id if not first.is_empty() else ""
	var tags: Array = lab.run.item(id).get("synergy_tags", []) if not id.is_empty() else []
	seance_checked += 1
	print("J03C38 shop visit %d: first offer %s %s" % [shop.visit, id, str(tags)])
	_check(tags.any(func(t): return t in Upgrades.SEANCE_TAGS) and shop.selection_log.filter(func(e): return e.slot == 0)[-1].get("seance", false),
		"shop visit %d: the Séance Table's first offer is a retrigger or phase item (%s)" % [shop.visit, id])
	var echo: Array = shop.offers.filter(func(o): return o.slot == Shop.ECHO)
	var owned: Array = lab.run.charms.map(func(c): return c.item_id)
	_check(echo.size() == 1 and echo[0].item_id in owned, "shop visit %d: the Echo Stall copies a Charm the run owns (%s of %s)" % [shop.visit, str(echo), str(owned)])
	if copy_bought.is_empty() and echo.size() == 1:
		var index: int = shop.offers.find(echo[0])
		var copied: String = echo[0].item_id
		if lab.run.money < int(echo[0].price):
			lab.run.credit(int(echo[0].price) - lab.run.money, "fixture: the Echo Stall copy")
			lab._refresh_shop()
			print("J03C38 fixture: money for the Echo Stall copy")
		await _tap(lab.shop_panel.button_for_offer(index))
		await process_frame
		_check(shop.offers[index].sold and lab.run.charms.filter(func(c): return c.item_id == copied).size() == 2,
			"the Echo Stall copy of %s is bought by a tap, though the run owned one: two side by side" % copied)
		copy_bought = copied
		await _capture("c38_echo_stall")
	await super._leave_shop()

## The bank of the frame begun at history index `before`, against an independent
## resolution: the rules in force after any tactic, Changeling's swap and the cards
## thrown (`extras`, by roll).
func _bank_with(label: String, before: int, extras: Dictionary) -> Dictionary:
	var rules: Array = lab.active_rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = Tactics.swap_charms(RivalRules.frame_loadout(rules, lab.run.loadout()), lab.frame_actions)
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		await _throw(CLEANUP)
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var built := Builder.build(loadout, lab.content.catalogue, reports, extras, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(s): return String(s.text))
	print("J03C38 %s: category=%s banked=%d expected=%d value=%s mult=%s fallen=%s phased=%s" % [label, scored.result.category, scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), str(reports.map(func(r): return r.roll_result.fallen_positions)),
		str(reports.map(func(r): return int(r.knockdown_log.get("phased", 0))))])
	for l in lines: print("J03C38   " + l)
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines}

func _tap_card(uid: String) -> bool:
	var button = lab.card_hand.button_for(uid)
	_check(button != null, "the card %s is in the hand" % uid)
	if button == null:
		return false
	await _tap(button)
	await process_frame
	return lab.state == "tactic" and lab.tactic_sheet.visible

func _capture(label: String) -> void:
	print("J03C38 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
