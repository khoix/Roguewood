extends "res://tests/nature_c53_journey.gd"
## J03C54 (E18-C54, W21-13, DC-NA4): Nature's mastery goals and the four items they unlock
## in the real game, on the C54 fixture League (--content=nature_c54), whose registry binds
## the three goals. A logged fixture step racks a Cicada Pin at 9 and an Evergreen Orchard
## Pin at 1 beside the kit's Mushroom (6) and Honeycomb (10), seats the Queen Bee and
## Compost, puts the Career close to Beekeeper and Second Growth, and makes the opener six
## frames. Then real input and throws:
##   before it: with Four Seasons followed, a League without seasons shows the season too;
##   frame 1, Spring: the Honeycomb honeys the leave; the Mushroom grows back and falls
##            again, which completes Second Growth and feeds Compost. The Queen Bee keeps
##            the honey on the pins still up, and the Pins view says so, with the Cicada
##            Pin's count (saved and read back);
##   frame 2, Summer: that honey holds its pins from the first roll and pays 10 more, and
##            completes Beekeeper; Compost pays what it gathered;
##   frames 3 to 6: a strike in each season, the last in Summer, completes Four Seasons;
##            the Cicada Pin pays on its fourth fall and the Orchard its Autumn all year;
##   the shop: the goals' gates are open and saved, and nothing new is offered for them yet.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const CareerProfile = preload("res://src/persistence/career_profile.gd")
const BEEKEEPER := "mastery.beekeeper"
const GROWTH := "mastery.second_growth"
const SEASONS := "mastery.four_seasons"
const CICADA_SPOT := 9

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
	_check(lab.content.id == "nature_c54", "the C54 fixture League is loaded")
	_check([BEEKEEPER, GROWTH, SEASONS].all(func(id): return _goal(id).get("league", "") == "league.nature"), "its registry has the three goals, the Nature League's (E22-L07)")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	journey = "J03C54"
	_follow()
	await _mastery_fixture()
	await _spring_honey()
	await _summer_kept()
	await _four_strikes()
	await _goals_met()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C54_OK")
	quit(0 if failures.is_empty() else 1)

func _goal(id: String) -> Dictionary:
	var found: Array = lab.career_graph.get("objectives", []).filter(func(o): return o.id == id)
	return found[0] if found.size() == 1 else {}

func _progress(id: String) -> int:
	return CareerProfile.progress(lab.career, _goal(id), lab.career_attempt)

func _met(id: String) -> bool:
	return lab.career.mastery.has(id) and _goal(id).gates[0] in lab.career.unlocked

## The season's place on the match bar: always in Nature; elsewhere while an owned item
## reads it or a followed goal counts it. The fixture League stands in for another here.
func _follow() -> void:
	lab.content.id = "house"
	_check(not lab.season_shown(), "a League without seasons, and no item that reads them, shows none")
	_check(CareerProfile.toggle_tracked(lab.career, SEASONS, lab.career_graph.objectives).is_empty() and lab.season_shown(), "following Four Seasons shows the season there too")
	lab.content.id = "nature_c54"

func _mastery_fixture() -> void:
	var run = lab.run
	for uid in run.cards.keys(): run.cards.erase(uid)
	for i in 3: _check(run.place("ball.house", 0, "card:new").is_empty(), "a House Ball joins the deck")
	run.rack[CICADA_SPOT] = Inventory._entry("pin.cicada", 0)
	run.rack[1] = Inventory._entry("pin.orchard", 0)
	run.rack[1].mod = "pin_mod.evergreen"
	run.charms = ["charm.queen_bee", "charm.compost"].map(func(id): return Inventory._entry(id, 0))
	lab.career.totals["honeyed_pins"] = 35
	lab.career.totals["regrown_pins"] = 24
	_set_target(0, TARGET, 6)
	_deal()
	lab._new_roll()
	lab._refresh_hand()
	for i in 3: await process_frame
	print("J03C54 fixture: a Cicada Pin at 9, an Orchard Pin at 1 with Evergreen, the Queen Bee and Compost; 35 honeyed and 24 regrown pins already in the Career; a six-frame opener")

func _cicada_falls() -> int:
	return int(lab.run.rack[CICADA_SPOT].get("growth", 0))

## A pin's page on the Pins view, opened from the hand.
func _pin_said(position: int) -> String:
	if not lab.pins_view.visible:
		await _press(lab.card_hand.pins_button)
		for i in 2: await process_frame
	await _press(lab.pins_view.tile("Pin_%d" % position))
	for i in 2: await process_frame
	return lab.pins_view.detail.text

func _close_pins() -> void:
	await _press(lab.pins_view.close_button)
	for i in 2: await process_frame

func _spring_honey() -> void:
	await _open_frame()
	_check(lab.season() == "spring", "the opener begins in Spring")
	var said := await _pin_said(CICADA_SPOT)
	_check(said.contains("Down 0 of 4 times: It pays in 4 more."), "a new Cicada Pin has counted nothing: %s" % said)
	await _close_pins()
	var first := await _bowl(EDGE_SHOT, 0.0)
	var left: Array = _sorted(first.knockdown_log.standing)
	_check(_sorted(first.roll_result.fallen_positions) == [6, 9, 10] and lab.frame_leave == {"honey": _honey(left), "regrown": [6]}, "the Honeycomb honeys the leave, and the Mushroom grows back (%s)" % str(lab.frame_leave))
	said = await _pin_said(3)
	_check(said.contains("Honeyed: +25 Value when it falls.") and not (await _pin_said(6)).contains("Honeyed"), "a honeyed pin's page says what its honey pays, and the pin that grew back has none: %s" % said)
	await _close_pins()
	_check(_progress(GROWTH) == 24 and not _met(GROWTH), "Second Growth is one pin short")
	var second := await _bowl(EDGE_SHOT, 0.0)
	_check(_sorted(second.roll_result.fallen_positions) == [6], "the Mushroom falls again")
	await _banked("frame 1, Spring", {"season": "spring", "honey": _honey(left), "regrown": [6]})
	_check(_progress(GROWTH) == 25 and _met(GROWTH) and _progress(BEEKEEPER) == 35, "one regrown pin down again completes Second Growth (%d of 25)" % _progress(GROWTH))
	_check(int(lab.run.charms[1].growth) == 2 and _cicada_falls() == 1, "Compost has gathered 2, and the Cicada counted a fall")
	var kept := {}
	for p in left: kept[p] = 35
	_check(lab.run.kept_honey() == kept, "the Queen Bee keeps the honey, worth 10 more (%s)" % str(lab.run.kept_honey()))
	await _focus_accept(lab.next_rack)

func _summer_kept() -> void:
	await _open_frame()
	await _reread()
	_deal_all()
	var kept: Dictionary = lab.run.kept_honey()
	_check(lab.season() == "summer" and kept.size() == 7 and _sorted(lab.lane.rules.get("sticky", [])) == _sorted(kept.keys()), "read back from the save, the honey holds its pins from the first roll (%s)" % str(lab.lane.rules.get("sticky")))
	_check(_met(GROWTH) and _cicada_falls() == 1, "and the goal and the Cicada's count are saved")
	await _capture("c54_held")
	var said := await _pin_said(4)
	_check(said.contains("Honeyed: +35 Value when it falls."), "a kept pin's page says so: %s" % said)
	said = await _pin_said(CICADA_SPOT)
	_check(said.contains("Down 1 of 4 times: It pays in 3 more."), "the Cicada's page counts its fall: %s" % said)
	await _pin_said(4)
	await _turned("c54_kept_honey", _close_pins, func(): await _pin_said(4))
	_check(_fits([lab.pins_view.close_button], lab.pins_view.sheet), "its page fits")
	await _close_pins()
	await _bowl(LEFT_LINE, 0.0)
	# A pin that fell this frame and stands again: its fall counts, and its honey is gone.
	_check(4 in _sorted(lab.frame_reports[0].roll_result.fallen_positions) and lab._kept_said({"growth": 2, "honey": 35}, lab.run.item("pin.cicada"), 4) == ["Down 3 of 4 times: The next fall pays."], "a pin that grew back counts this frame's fall, and has no honey")
	_check(lab.frame_leave == {"honey": kept, "kept": kept}, "no Honeycomb fell, so no new honey (%s)" % str(lab.frame_leave))
	_check(_progress(BEEKEEPER) == 35 and not _met(BEEKEEPER), "Beekeeper is five short")
	await _bowl(HONEY_SHOT, HOOK_SPIN)
	var frame := await _banked("frame 2, Summer", {"season": "summer", "honey": kept})
	var down: Array = _sorted(frame.reports[0].roll_result.fallen_positions + frame.reports[1].roll_result.fallen_positions)
	var freed: Array = down.filter(func(p): return kept.has(p))
	_check(freed == [1, 2, 4, 5, 7] and freed.all(func(p): return _paid(frame.result, p) == (80.0 if p == 1 else 45.0)), "each freed pin pays its own Value and its honey's 35 (%s)" % str(freed.map(func(p): return _paid(frame.result, p))))
	_check(_progress(BEEKEEPER) == 40 and _met(BEEKEEPER), "the fortieth honeyed pin completes Beekeeper (%d)" % _progress(BEEKEEPER))
	_check(_says("Compost +2 Value"), "Compost pays what it gathered")
	_check(lab.run.kept_honey() == {3: 45, 8: 45}, "the two still up are worth 10 more again (%s)" % str(lab.run.kept_honey()))
	await _capture("c54_kept_log")
	await _focus_accept(lab.next_rack)

func _four_strikes() -> void:
	# Fixture (logged): the Queen Bee sold, so the strikes can come.
	lab.run.charms = lab.run.charms.filter(func(e): return e.item_id != "charm.queen_bee")
	print("J03C54 fixture: the Queen Bee put away")
	var struck := 0
	for season in ["autumn", "winter", "spring", "summer"]:
		if season == "autumn":
			lab.run.settle_pins([], lab.run.kept_honey(), 0)
			lab._new_roll()
		await _open_frame()
		_check(lab.season() == season and await _bar_says(season) and _progress(SEASONS) == struck and not _met(SEASONS), "%s: %d of 4 seasons struck" % [season, struck])
		if season == "spring":
			var said := await _pin_said(CICADA_SPOT)
			_check(said.contains("Down 3 of 4 times: The next fall pays."), "the Cicada Pin is about to pay: %s" % said)
			await _turned("c54_cicada", _close_pins, func(): await _pin_said(CICADA_SPOT))
			await _close_pins()
		if season == "summer":
			_set_target(0, lab.division.match_score + 1)
			print("J03C54 fixture: the opener's target lowered to %d" % (lab.division.match_score + 1))
		var falls := _cicada_falls()
		await _bowl(HOOK, HOOK_SPIN)
		var frame := await _banked("a strike in " + season.capitalize(), {"season": season})
		struck += 1
		_check(frame.result.category == "strike" and _progress(SEASONS) == struck, "%s is struck (%d of 4)" % [season.capitalize(), _progress(SEASONS)])
		_check(_cicada_falls() == falls + 1 and _paid(frame.result, CICADA_SPOT) == (120.0 if falls % 4 == 3 else 0.0), "the Cicada Pin's fall %d pays %s" % [falls + 1, str(_paid(frame.result, CICADA_SPOT))])
		_check(_paid(frame.result, 1) == 45.0 and (season == "autumn" or _says("Evergreen: Always its best season")), "the Evergreen Orchard pays its Autumn's 45 (%s)" % str(_paid(frame.result, 1)))
		if season != "summer": await _focus_accept(lab.next_rack)
	_check(_met(SEASONS) and lab.career.tally.seasons == ["autumn", "winter", "spring", "summer"], "a strike in all four completes Four Seasons")
	await _capture("c54_four_seasons_log")

## The goals' gates are the Career's and saved; what they open joins the next run's shop.
func _goals_met() -> void:
	await _to_shop("the opener")
	if lab.save_store != null:
		var saved: Dictionary = lab.save_store.read("career").payload
		_check([BEEKEEPER, GROWTH, SEASONS].all(func(id): return saved.mastery.has(id) and _goal(id).gates[0] in saved.unlocked), "the three goals and their gates are saved")
	_check(not lab.shop.offers.any(func(o): return o.item_id in ["pin.cicada", "pin_mod.evergreen", "charm.queen_bee", "charm.compost"]), "the shop does not sell the four in this run")

func _capture(label: String) -> void:
	print("J03C54 %s lab=%s season=%s lane=%s score=%d" % [label, lab.state, lab.season(), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
