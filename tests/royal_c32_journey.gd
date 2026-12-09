extends "res://tests/royal_c29_journey.gd"
## J03C32 (E18-C32, DC-R3): the rest of Royal's initial items in the real game, on the
## C29 fixture League (--content=royal_c29, whose catalogue keeps Royal's pending
## items). They are not offered yet (shop weight 0 until E22-L04), so logged fixture
## steps put them in the run, as if bought:
##   before Division 1: a Ruby Pin at 7 and a Gold Pin at 10, Rear Guard, Sentries and
##            Rank and File in the Charm row, a Royal Warrant and a Treasury;
##   for single frames: a Royal Decree or a Second Audience card dealt into the hand;
##   before Lord Tally's match: $0 held (so the Treasury's count shows in the interest).
## Then real input:
##   every shop (opener, feature, boss): with the Royal Warrant the first offer is a
##            positional item, and after a tapped reroll too;
##   Lord Tally (Mult Cap): Royal Decree, tapped and its pin chosen on the tactic sheet,
##            doubles the Ruby Pin's Value; a strike pays Rear Guard (+60), Sentries
##            (+70) and Rank and File (+2 Mult a row cleared);
##   the shop after him: the Treasury counts the two non-Wood pins as $6 held, so the
##            interest is more than the money alone pays, and the payout says so;
##   the Herald (Court Order): Second Audience is refused (no One and Done);
##   the champion (One and Done and Court Order): Second Audience, tapped and confirmed,
##            gives a roll that leaves pins its second roll; the frame closes on two.
## Every bank equals an independent resolution (the rules in force after the tactic,
## the frame's context with its decree). Run with --fixed-fps 60.
const Tactics = preload("res://src/rules/tactics.gd")
const Upgrades = preload("res://src/rules/upgrades.gd")
const POOL := ["charm.rear_guard", "charm.sentries", "charm.rank_and_file", "consumable.second_audience", "consumable.royal_decree",
	"shop_upgrade.royal_warrant", "shop_upgrade.treasury"]
var lines_seen: Array = []
var warrant_checked := 0 # first offers judged under the Warrant
var decreed := false
var second_roll := false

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
	_check(lab.content.id == "royal_c29", "the C29 fixture League is loaded")
	var ids: Array = lab.content.catalogue.items.map(func(i): return i.id)
	_check(POOL.all(func(id): return id in ids), "the fixture's catalogue keeps the seven")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_fixture_run()
	await _tally()
	await _herald()
	await _champion()
	_check(warrant_checked >= 7, "the Warrant's first offer was judged %d times (every shop, and a reroll)" % warrant_checked)
	_check(decreed and second_roll, "Royal Decree and Second Audience were both played by tap")
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C32_OK")
	quit(0 if failures.is_empty() else 1)

func _fixture_run() -> void:
	var run = lab.run
	run.rack[7] = {"item_id": "pin.ruby", "paid": 5, "mod": "", "mod_paid": 0, "growth": 0}
	run.rack[10] = {"item_id": "pin.gold", "paid": 5, "mod": "", "mod_paid": 0, "growth": 0}
	run.charms = [Inventory._entry("charm.rear_guard", 4), Inventory._entry("charm.sentries", 5), Inventory._entry("charm.rank_and_file", 6)]
	run.upgrades.append(Inventory._entry("shop_upgrade.royal_warrant", 6))
	run.upgrades.append(Inventory._entry("shop_upgrade.treasury", 5))
	print("J03C32 fixture: Ruby Pin at 7, Gold Pin at 10, Rear Guard, Sentries and Rank and File, a Royal Warrant and a Treasury")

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
	print("J03C32 fixture: a %s card (%s) dealt into the hand" % [item_id, uid])
	await process_frame
	return uid

## Taps the card in the hand; true when its tactic sheet opened.
func _tap_card(uid: String) -> bool:
	var button = lab.card_hand.button_for(uid)
	_check(button != null, "the card %s is in the hand" % uid)
	if button == null:
		return false
	await _tap(button)
	await process_frame
	return lab.state == "tactic" and (lab.tactic_sheet.visible or lab.pins_view.visible)

func _tally() -> void:
	await _to_boss("Division 1")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "Lord Tally's match ready")
	_check(lab.division.rules() == ["boss_rule.mult_cap"], "Lord Tally plays Mult Cap")
	lab.run.money = 0
	print("J03C32 fixture: $0 held for Lord Tally's match")
	await _aim()
	var uid := await _deal("consumable.royal_decree")
	_check(await _tap_card(uid) and lab.pins_view.picking and lab.pins_view.title.text.contains("Royal Decree: Which pin's Value counts double this frame?"), "tapping Royal Decree asks which pin, on the Pins view")
	# PIN-PICK (owner, 2026-12-09): never the list of pin buttons.
	_check(not lab.tactic_sheet.visible and lab.pins_view._tiles.filter(func(t): return String(t.name).begins_with("Pin_") and not t.disabled).size() == 10, "the rack map offers the ten standing pins")
	await _tap(lab.pins_view.tile("Pin_7"))
	_check(lab.pins_view.detail.text.begins_with("The 7-pin: Ruby Pin") and not lab.pins_view.choose_button.disabled and lab.pins_view.choose_button.text == "Double", "tapping pin 7 reads it and readies Double")
	await _capture("c32_decree_pick")
	await _tap(lab.pins_view.choose_button)
	await process_frame
	await process_frame
	_check(lab.state == "aim" and Tactics.decree(lab.frame_actions) == 7 and lab.frame_context().get("decree", 0) == 7, "pin 7 is decreed for the frame")
	_check(not lab.equipment.options().any(func(o): return o.uid == uid), "the card is spent")
	decreed = true
	lines_seen.clear()
	var frame := await _royal_frame([STRIKE], "Lord Tally, Royal Decree on the Ruby Pin")
	await _capture("c32_lord_tally")
	var ruby_down: bool = frame.reports.any(func(r): return 7 in r.roll_result.fallen_positions)
	_check(ruby_down == frame.lines.any(func(l): return l.begins_with("Pin 7 Ruby Pin +20 Value (Royal Decree: twice 10)")), "the decreed Ruby Pin adds 20 exactly when it falls (fell: %s)" % str(ruby_down))
	_check(frame.lines.any(func(l): return l.contains("Royal Decree: pin 7 (Ruby Pin) counted double this frame.")), "the log names the decree")
	_check_charms(frame)
	await _royal_win("Lord Tally", STRIKE, frame)
	_check(lab.state == "aim" or lab.state == "intro", "on to Division 2")

## Rear Guard, Sentries and Rank and File against the frame's fallen pins.
func _check_charms(frame: Dictionary) -> void:
	var down: Array = []
	for r in frame.reports: down.append_array(r.roll_result.fallen_positions)
	var back := [7, 8, 9, 10].all(func(p): return p in down)
	var corners := [7, 10].all(func(p): return p in down)
	var rows := [[1], [2, 3], [4, 5, 6], [7, 8, 9, 10]].filter(func(row): return row.all(func(p): return p in down)).size()
	_check(back == frame.lines.any(func(l): return l.contains("Rear Guard +60 Value (7, 8, 9 and 10 down)")), "Rear Guard pays exactly when the back row is down (%s)" % str(back))
	_check(corners == frame.lines.any(func(l): return l.contains("Sentries +70 Value (7 and 10 down)")), "Sentries pays exactly when both corners are down (%s)" % str(corners))
	_check((rows > 0) == frame.lines.any(func(l): return l.contains("Rank and File +%d Mult" % (2 * rows))), "Rank and File: +%d Mult for %d rows cleared" % [2 * rows, rows])

func _herald() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Herald's match ready")
	_check(lab.division.rules() == ["boss_rule.court_order"], "the Herald plays Court Order")
	await _aim()
	var uid := await _deal("consumable.second_audience")
	var bag: int = lab.equipment.options().size()
	_check(not await _tap_card(uid) and lab.status.text.contains("Second Audience is played in a match with One and Done.") and lab.equipment.options().size() == bag,
		"Second Audience is refused without One and Done, and kept: %s" % lab.status.text.get_slice("\n", 0))
	var frame := await _royal_frame([CROWN_STRIKE], "the Herald")
	await _royal_win("the Herald", CROWN_STRIKE, frame)

func _champion() -> void:
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the champion's match ready")
	_check(lab.division.rules() == ["boss_rule.one_and_done", "boss_rule.court_order"], "the champion plays One and Done and Court Order")
	await _aim()
	var option: Dictionary = {}
	for o in lab.equipment.options():
		if o.item_id == "consumable.second_audience": option = o
	var uid: String = option.get("uid", "")
	if uid.is_empty() or lab.card_hand.button_for(uid) == null:
		uid = await _deal("consumable.second_audience")
	_check(await _tap_card(uid) and lab.tactic_sheet.prompt.text.contains("Second Audience: One and Done is lifted for this frame"), "tapping Second Audience asks to confirm")
	await _tap(lab.tactic_sheet.button(0))
	await process_frame
	await process_frame
	_check(lab.state == "aim" and lab.active_rules() == ["boss_rule.court_order"], "One and Done is lifted for the frame; Court Order stays (%s)" % str(lab.active_rules()))
	_check(lab.hud.badge.text.contains("One and Done lifted this frame") and lab.hud.badge.text.contains("Court Order"), "the badge says so: " + lab.hud.badge.text)
	second_roll = true
	lines_seen.clear()
	var frame := await _royal_frame([LEAVE], "the champion, Second Audience")
	await _capture("c32_champion")
	var left: bool = not frame.reports[0].knockdown_log.standing.is_empty()
	_check(not left or frame.reports.size() == 2, "a roll that leaves pins gets its second roll (%d rolls)" % frame.reports.size())
	_check(frame.lines.any(func(l): return l.contains("Second Audience: One and Done lifted, so this frame had its second roll.")), "the log names Second Audience")
	_check(not frame.lines.any(func(l): return l.begins_with("One and Done: The frame ended")), "and not One and Done")
	if not bool(frame.match_over):
		await _focus_accept(lab.next_rack)
		await _aim()
		_check(lab.active_rules() == ["boss_rule.one_and_done", "boss_rule.court_order"], "the next frame is under One and Done again (%s)" % str(lab.active_rules()))
		_check(not lab.hud.badge.text.contains("lifted"), "and the badge drops the note: " + lab.hud.badge.text)
		frame = await _royal_frame([CROWN_STRIKE], "the champion strike")
	await _royal_win("the champion", CROWN_STRIKE, frame)

## The Royal Warrant at every shop: the first offer is positional, and after a reroll.
func _leave_shop() -> void:
	_check_warrant("shop visit %d" % lab.shop.visit)
	if lab.shop.visit == 3:
		_check_treasury()
		var cost: int = lab.shop.reroll_cost(lab.run)
		if lab.run.money < cost:
			lab.run.money = cost
			lab._refresh_shop()
			print("J03C32 fixture: $%d held for a reroll" % cost)
		await _tap(lab.shop_panel.reroll_button)
		await process_frame
		_check(lab.shop.rerolls == 1, "the reroll was tapped")
		_check_warrant("shop visit 3, rerolled")
		await _capture("c32_shop")
	await super._leave_shop()

func _check_warrant(label: String) -> void:
	var first: Array = lab.shop.offers.filter(func(o): return o.slot == 0)
	var id: String = first[0].item_id if not first.is_empty() else ""
	var item: Dictionary = lab.run.item(id) if not id.is_empty() else {}
	warrant_checked += 1
	print("J03C32 %s: first offer %s (%s)" % [label, id, item.get("category", "")])
	_check(Upgrades.POSITIONAL in item.get("synergy_tags", []) and lab.shop.selection_log.filter(func(e): return e.slot == 0)[-1].get("warrant", false),
		"%s: the Warrant's first offer is positional (%s)" % [label, id])

## The shop after Lord Tally: interest counts the two non-Wood pins as $6 held.
func _check_treasury() -> void:
	var s: Dictionary = lab.settlement
	var pins: int = range(1, 11).filter(func(p): return lab.run.rack[p].item_id != "pin.wood").size()
	var counted: int = maxi(int(s.balance_before), 0) + 3 * pins
	var expected: int = mini(counted / Economy.INTEREST_STEP, Economy.INTEREST_CAP)
	print("J03C32 Treasury: held $%d, %d non-Wood pins, interest $%d (expected $%d; without it $%d)" % [s.balance_before, pins, s.interest, expected, Economy.interest(s.balance_before)])
	_check(pins == 2 and int(s.interest) == expected, "the Treasury counts the Ruby and Gold Pins as $6 held: interest $%d" % s.interest)
	_check(int(s.interest) > Economy.interest(int(s.balance_before)), "it pays more than the money alone ($%d held)" % s.balance_before)
	_check(lab.shop_panel.summary.text.contains("Treasury: Rack pins count as $6 held"), "the payout says so: " + lab.shop_panel.summary.text)

## Every frame of the run goes through here (the wins too): the bank against an
## independent resolution with the rules in force after any tactic, and the decree.
func _royal_frame(shots: Array, label: String) -> Dictionary:
	var rules: Array = lab.active_rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var before: int = lab.history.size()
	await _throw(shots[0])
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		_check(not RivalRules.single_roll(rules), "%s: a second roll only without One and Done in force" % label)
		await _aim()
		await _throw(CLEANUP)
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var extras := {}
	for roll in lab.frame_tactics:
		extras[int(roll)] = lab.frame_tactics[roll]
	var built := Builder.build(loadout, lab.content.catalogue, reports, extras, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(s): return String(s.text))
	lines_seen.append_array(lines)
	print("J03C32 %s lines: %s" % [label, str(lines.filter(func(l): return ["Rear Guard", "Sentries", "Rank and File", "Royal Decree", "Second Audience", "Ruby"].any(func(n): return l.contains(n))))])
	print("J03C32 %s: category=%s banked=%d expected=%d value=%s mult=%s rolls=%d decree=%d rules=%s" % [label, scored.result.category, scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), reports.size(), int(context.get("decree", 0)), str(rules)])
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines}

func _capture(label: String) -> void:
	print("J03C32 %s lab=%s rules=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
