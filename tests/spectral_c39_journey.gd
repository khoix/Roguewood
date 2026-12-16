extends "res://tests/spectral_c37_journey.gd"
## J03C39 (E18-C39, DC-SP4): Spectral's mastery items and its three goals' metrics in the
## real game, on the C34 fixture League (--content=spectral_c34, whose catalogue keeps
## Spectral's pending items). The nine are offered only from E22-L05 (shop weight 0 before it),
## and the goals are bound then, so logged fixture steps put the items in the run, as if
## bought: an Echo Pin at 3; Choir, Bell Tower, Vow of Silence, Stillness and Ember in the
## Charm row; a deck of two Wraith Balls wearing Second Echo and a Ghost Ball. Then real
## input through three Divisions:
##   opener (House Oil): a Wraith strike: Second Echo repeats its last pin down twice,
##            Choir pays +20 and Bell Tower $1 for each retrigger (at most $3), Vow of
##            Silence +60 and Stillness ×1.5 for a straight strike;
##   feature (House Oil): the Ghost Ball, armed by a tap, phases through the first pin it
##            meets on roll 1 (the Phase Coat never could); a second roll pays Ember for
##            its pins on a spare;
##   the Hush (Silence): a Wraith strike repeats nothing, and Vow of Silence pays +120;
##   the Winter Widow (Charm Freeze): the leftmost Choir pays nothing;
##   the Wisp (Fading): before its match a logged step puts Wick in Stillness's slot; a
##            spare earns Wick's ×2.25 and Ember's +3 a pin of roll 2;
##   every frame: the Career's tally counts retriggers, silence_strikes and fading_spares
##            exactly as the frame's facts say, and the Echo Pin echoes the pin before it.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const MASTERY := ["pin.echo", "charm.choir", "charm.bell_tower", "ball_mod.second_echo", "charm.vow_of_silence", "charm.stillness", "ball.ghost", "charm.ember", "charm.wick"]
const METRICS := ["retriggers", "silence_strikes", "fading_spares"]
var ghost := "" # the Ghost Ball card
var counted := {"retriggers": 0, "silence_strikes": 0, "fading_spares": 0} # the frames' facts, summed
var paid := {} # item names whose line appeared in a checked frame

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	print("J03C39 fixture: four Fading spares in earlier runs")
	scene.career.totals["fading_spares"] = 4
	scene._save_career()
	scene._load_career()
	await _action("ui_accept")
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	_check(lab.content.id == "spectral_c34", "the C34 fixture League is loaded")
	var items: Array = lab.content.catalogue.items.filter(func(i): return i.id in MASTERY)
	_check(items.size() == MASTERY.size() and items.all(func(i): return float(i.pool_weight) == 1.0), "the fixture's catalogue has Spectral's nine mastery items, offered since E22-L05")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(not lab.division.practice, "a counted run (not practice)")
	_mastery_fixture()
	await _echo_opener()
	await _ghost_feature()
	await _hushed_vow()
	await _frozen_choir()
	await _fading_wick()
	_check(counted.retriggers > 0 and counted.silence_strikes > 0 and counted.fading_spares > 0, "every metric counted at least once: %s" % str(counted))
	for name in ["Echo Pin", "Choir", "Bell Tower", "Vow of Silence", "Stillness", "Ember", "Wick"]:
		_check(paid.has(name), "%s paid in a checked frame" % name)
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	for i in 60: await process_frame # the last shop's toasts settle before the game closes
	if failures.is_empty(): print("ROGUEWOOD_J03C39_OK")
	quit(0 if failures.is_empty() else 1)

func _mastery_fixture() -> void:
	var run = lab.run
	run.rack[3] = {"item_id": "pin.echo", "paid": 8, "mod": "", "mod_paid": 0, "growth": 0}
	run.charms = [Inventory._entry("charm.choir", 8), Inventory._entry("charm.bell_tower", 6), Inventory._entry("charm.vow_of_silence", 9),
		Inventory._entry("charm.stillness", 7), Inventory._entry("charm.ember", 8)]
	for key in run.cards.keys(): run.cards.erase(key)
	for i in 2:
		_check(run.place("ball.wraith", 6, "card:new").is_empty(), "a Wraith Ball card joins the deck")
	var wraiths: Array = run.cards.keys()
	coated = wraiths[0]
	plain = wraiths[1]
	for uid in wraiths:
		_check(run.place("ball_mod.second_echo", 9, "card:" + uid).is_empty() and run.cards[uid].mod == "ball_mod.second_echo", "Second Echo goes on a Wraith Ball")
	_check(run.place("ball.ghost", 8, "card:new").is_empty(), "a Ghost Ball card joins the deck")
	ghost = run.cards.keys().filter(func(uid): return uid not in wraiths).front()
	lab.equipment.sync(run.deck_cards())
	for uid in run.cards: # dealt into this frame's hand, as the next frame would
		if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)
	lab._refresh_hand()
	print("J03C39 fixture: an Echo Pin at 3; Choir, Bell Tower, Vow of Silence, Stillness and Ember; two Wraith Balls wearing Second Echo and a Ghost Ball")

func _wick_fixture() -> void:
	lab.run.charms[3] = Inventory._entry("charm.wick", 6)
	print("J03C39 fixture: Wick takes Stillness's slot (4) for the Wisp's match")

func _echo_opener() -> void:
	await _wait_for(func(): return lab.state == "aim", "the opener ready")
	var before: int = lab.history.size()
	await _aim()
	_check(not (await _arm_any_wraith()).is_empty(), "opener: a Wraith Ball wearing Second Echo arms from the hand")
	await _throw(STRIKE)
	var frame := await _checked("opener, a Wraith strike", before)
	var first: Dictionary = frame.reports[0]
	var order := Builder.knockdown_order(first.knockdown_log, first.roll_result.fallen_positions)
	var repeats: Array = frame.result.events.filter(func(e): return int(e.get("repeat", 0)) > 0 and e.get("cause", "") == "roll:1")
	_check(not order.is_empty() and repeats.size() == 3 and _sorted(repeats) == [int(order[-1]), int(order[-1]), int(order[-1])],
		"Second Echo: the Wraith Ball repeats roll 1's last pin down (%s) three times (twice, W19-12b, and once more): %s" % [str(order.back() if not order.is_empty() else 0), str(_sorted(repeats))])
	await _capture("c39_echo")
	await _finish_match("the opener", frame)

func _ghost_feature() -> void:
	await _wait_for(func(): return lab.state == "aim", "the feature ready")
	var before: int = lab.history.size()
	await _aim()
	await _tap(lab.card_hand.button_for(ghost))
	_check(lab.armed_ball_id() == "ball.ghost", "feature: the Ghost Ball arms from the hand")
	await _throw(LEAVE_136)
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), "the feature roll 2", ROLL_FRAMES)
	if lab.state != "scoring":
		await _aim()
		await _throw(CURVED_CLEANUP, 0.25)
	var frame := await _checked("feature, the Ghost Ball on roll 1", before)
	var first: Dictionary = frame.reports[0]
	var passed := int(first.knockdown_log.get("phased", 0))
	_check(first.roll_result.ball_id == "ball.ghost" and passed in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10], "on roll 1 the Ghost Ball passed through a pin (%d)" % passed)
	_check(not first.knockdown_log.knockdowns.any(func(k): return int(k.position) == passed and k.cause == "ball"), "the ball never knocked the pin it passed (%d) down itself" % passed)
	await _capture("c39_ghost")
	await _finish_match("the feature", frame)

func _hushed_vow() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "the Hush's introduction")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Hush's match ready")
	_check(lab.division.rules() == ["boss_rule.silence"], "the Hush plays Silence")
	var strikes := await _play_match("the Hush", true, "strike", "c39_vow")
	_check(strikes > 0, "the Hush: at least one strike under Silence (%d)" % strikes)

func _frozen_choir() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Widow's match ready")
	_check(lab.division.rules() == ["boss_rule.charm_freeze"], "the Winter Widow plays Charm Freeze")
	await _play_match("the Widow", true, "strike", "")

func _fading_wick() -> void:
	await _to_boss("Division 3")
	_wick_fixture()
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Wisp's match ready")
	_check(lab.division.rules() == ["boss_rule.fading"], "the Wisp plays Fading")
	_check(not lab.career.mastery.has("mastery.last_light"), "four Fading spares leave Last Light open")
	var spares := await _play_match("the Wisp", false, "spare", "c39_wick")
	_check(spares > 0, "the Wisp: at least one spare under Fading (%d)" % spares)
	var saved: Dictionary = scene.store.read("career").payload
	_check(saved.mastery.get("mastery.last_light", {}).get("career_attempt", -1) == lab.career_attempt
		and saved.unlocked.count("gate.mastery_last_light") == 1 and "gate.mastery_last_light" not in lab.shop.unlocked,
		"Wisp's spare banks Last Light for this run while its shop pool stays fixed")

## Plays the rival's match out, every frame checked: a Wraith Ball armed (`wraith`) for a
## strike, or a House Ball leave and its cleanup for a spare. Returns how many frames
## ended in `category`, the first of them captured as `capture`.
func _play_match(label: String, wraith: bool, category: String, capture: String) -> int:
	var last := {}
	var count := 0
	while not bool(last.get("match_over", false)):
		if not last.is_empty():
			await _focus_accept(lab.next_rack)
		var before: int = lab.history.size()
		await _aim()
		if wraith:
			await _arm_any_wraith()
			await _throw(STRIKE)
		else:
			await _throw(LEAVE_136)
			await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " roll 2", ROLL_FRAMES)
			if lab.state != "scoring":
				await _aim()
				await _throw(CURVED_CLEANUP, 0.25)
		last = await _checked(label + " frame", before)
		if "boss_rule.silence" in lab.division.rules():
			_check(not last.result.events.any(func(e): return int(e.get("repeat", 0)) > 0), "%s: under Silence nothing repeats" % label)
		if last.result.category == category:
			count += 1
			if count == 1 and not capture.is_empty(): await _capture(capture)
	_check(lab.division.outcome != "lost", "%s is beaten" % label)
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.state in ["shop", "intro", "aim", "results"] or lab.division.outcome == "won", label + " after the match", ROLL_FRAMES)
	if lab.state == "shop":
		await _leave_shop()
	return count

## The frame begun at history index `before`: its bank against an independent
## resolution, each mastery item against the frame's facts, and the Career's tally.
func _checked(label: String, before: int) -> Dictionary:
	var rules: Array = lab.active_rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var tally_before: Dictionary = lab.career.get("tally", {}).get("counts", {}).duplicate()
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		await _throw(CLEANUP)
	var extras := {}
	var scored := await _scored()
	for roll in [1, 2]:
		var mod := String(lab.frame_mods.get(roll, ""))
		if not mod.is_empty(): extras[roll] = [mod]
	var reports: Array = lab.history.slice(before)
	var built := Builder.build(loadout, lab.content.catalogue, reports, extras, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(s): return String(s.text))
	var result: Dictionary = scored.result
	var category := String(result.category)
	var retriggers := int(result.get("retriggers", 0))
	var silence: bool = "boss_rule.silence" in rules
	var fading: bool = "boss_rule.fading" in rules
	var curved: bool = built.ok and built.frame.rolls.any(func(r): return bool(r.get("curved", false)))
	var second: int = reports[1].roll_result.fallen_positions.size() if reports.size() > 1 else 0
	var charms: Array = lab.run.charms.map(func(c): return String(c.item_id))
	print("J03C39 %s: category=%s banked=%d expected=%d value=%s mult=%s retriggers=%d curved=%s balls=%s mods=%s fallen=%s" % [label, category, scored.banked, banked,
		str(result.get("pin_value")), str(result.get("mult")), retriggers, str(curved), str(reports.map(func(r): return r.roll_result.ball_id)), str(extras),
		str(reports.map(func(r): return r.roll_result.fallen_positions))])
	for l in lines: print("J03C39   " + l)
	for l in lines:
		for name in ["Echo Pin", "Choir", "Bell Tower", "Vow of Silence", "Stillness", "Ember", "Wick"]:
			if l.contains(name + " "): paid[name] = true
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	# The items against the frame's facts.
	var frozen: bool = "boss_rule.charm_freeze" in rules
	_check(_charm_sum(result, 1, "add_value") == (0.0 if frozen else 20.0 * retriggers), "%s: Choir +20 for each of %d retriggers%s" % [label, retriggers, " (frozen: nothing)" if frozen else ""])
	var bell := 0
	for e in result.get("future_effects", []):
		if e.get("source", "") == "charm:2" and e.op == "payout": bell += int(e.amount)
	_check(bell == mini(retriggers, 3), "%s: Bell Tower $%d for %d retriggers" % [label, bell, retriggers])
	var vow := (120.0 if silence else 60.0) if category == "strike" else 0.0
	_check(_charm_sum(result, 3, "add_value") == vow, "%s: Vow of Silence +%d" % [label, int(vow)])
	if charms[3] == "charm.stillness":
		_check((category == "strike" and not curved) == lines.any(func(l): return l.contains("Stillness ×1.50 Mult")), "%s: Stillness exactly on a straight strike" % label)
	else:
		var wick := lines.filter(func(l): return l.contains("Wick ×1.50 Mult")).size()
		_check(wick == (0 if category != "spare" else (2 if fading else 1)), "%s: Wick ×1.5 on a spare, twice under Fading (%d)" % [label, wick])
	_check(_charm_sum(result, 5, "add_mult") == (3.0 * second if category == "spare" else 0.0), "%s: Ember +3 for each of roll 2's %d pins on a spare" % [label, second])
	var down: Array = []
	for r in reports: down.append_array(r.roll_result.fallen_positions)
	_check((3 in down) == lines.any(func(l): return l.begins_with("Pin 3 Echo Pin")), "%s: the Echo Pin's line exactly when it falls" % label)
	# The Career's tally against the same facts.
	var tally_after: Dictionary = lab.career.get("tally", {}).get("counts", {})
	var want := {"retriggers": retriggers, "silence_strikes": 1 if silence and category == "strike" else 0, "fading_spares": 1 if fading and category == "spare" else 0}
	for metric in METRICS:
		var delta := int(tally_after.get(metric, 0)) - int(tally_before.get(metric, 0))
		counted[metric] += want[metric]
		_check(delta == want[metric], "%s: the Career counted %s %d (expected %d)" % [label, metric, delta, want[metric]])
	return {"result": result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines}

func _capture(label: String) -> void:
	print("J03C39 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
