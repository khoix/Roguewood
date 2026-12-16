extends "res://tests/spectral_c36_journey.gd"
## J03C37 (E18-C37, DC-SP2): Spectral's opening pool in the real game, on the C34
## fixture League (--content=spectral_c34, whose catalogue keeps Spectral's pending
## items). The seven are offered only from E22-L05 (shop weight 0 before it), so one logged
## fixture step puts them in the run, as if bought: Flat Bonus, Reflection, Haunting,
## Second Sight and Vigil in the Charm row, and a deck of two Wraith Balls, one wearing
## Phase Coat. Then real input through three Divisions:
##   opener (House Oil): a House Ball leave, then the coated Wraith Ball, armed by a tap,
##            on roll 2: it passes through the first pin it meets (the knockdown log
##            reports it, and the ball never knocks that pin down itself); the Wraith
##            Ball repeats roll 2's last pin down; Second Sight pays for roll 2's pins,
##            Vigil for those left, Haunting for the retriggers, and Reflection copies
##            Flat Bonus;
##   feature (House Oil): a Wraith strike repeats its last pin down (Phase Coat never
##            phases roll 1), and Haunting pays for it;
##   the Hush (Silence): the Wraith strike repeats nothing, and Haunting still counts its two stopped repeats (W19-12b);
##   the Winter Widow (Charm Freeze): the leftmost Flat Bonus does nothing, and
##            Reflection still applies it;
##   the Wisp (Fading): an open frame; Vigil pays double for every pin left.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const POOL := ["ball.wraith", "ball_mod.phase_coat", "charm.haunting", "charm.reflection", "charm.last_rites", "charm.second_sight", "charm.vigil"]
const MISS_ALL := [0.8, 2.0, 0.6] # into the gutter
var coated := "" # the Wraith Ball card wearing Phase Coat
var plain := ""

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
	var items: Array = lab.content.catalogue.items.filter(func(i): return i.id in POOL)
	_check(items.size() == POOL.size() and items.all(func(i): return float(i.pool_weight) == 1.0), "the fixture's catalogue has Spectral's seven opening items, offered since E22-L05")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_pool_fixture()
	await _phase_opener()
	await _wraith_feature()
	await _hushed_wraith()
	await _frozen_reflection()
	await _fading_vigil()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	for i in 60: await process_frame # the last shop's toasts settle before the game closes
	if failures.is_empty(): print("ROGUEWOOD_J03C37_OK")
	quit(0 if failures.is_empty() else 1)

func _pool_fixture() -> void:
	var run = lab.run
	run.charms = [Inventory._entry("charm.flat_bonus", 0), Inventory._entry("charm.reflection", 6), Inventory._entry("charm.haunting", 4),
		Inventory._entry("charm.second_sight", 4), Inventory._entry("charm.vigil", 4)]
	for key in run.cards.keys(): run.cards.erase(key)
	for i in 2:
		_check(run.place("ball.wraith", 6, "card:new").is_empty(), "a Wraith Ball card joins the deck")
	var uids: Array = run.cards.keys()
	coated = uids[0]
	plain = uids[1]
	_check(run.place("ball_mod.phase_coat", 5, "card:" + coated).is_empty() and run.cards[coated].mod == "ball_mod.phase_coat", "Phase Coat goes on the first Wraith Ball")
	lab.equipment.sync(run.deck_cards())
	for uid in run.cards: # dealt into this frame's hand, as the next frame would
		if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)
	lab._refresh_hand()
	print("J03C37 fixture: Flat Bonus, Reflection, Haunting, Second Sight and Vigil; a deck of two Wraith Balls, one wearing Phase Coat")

func _phase_opener() -> void:
	await _wait_for(func(): return lab.state == "aim", "the opener ready")
	var before: int = lab.history.size()
	await _aim()
	_check(lab.armed_ball.is_empty(), "opener: nothing armed, a House Ball leave")
	await _throw(LEAVE_136)
	await _wait_for(func(): return lab.state == "aim" and lab.lane.state == "ready", "opener roll 2", ROLL_FRAMES)
	await _aim()
	_check(await _arm_card(coated), "opener: the coated Wraith Ball arms from the hand")
	await _throw(CURVED_CLEANUP, 0.25)
	var frame := await _banked("opener, the coated Wraith on roll 2", before)
	_check(frame.reports.size() == 2, "the opener took two rolls")
	if frame.reports.size() < 2: return
	var first: Dictionary = frame.reports[0]
	var second: Dictionary = frame.reports[1]
	var passed := int(second.knockdown_log.get("phased", 0))
	_check(int(first.knockdown_log.get("phased", 0)) == 0, "the House Ball on roll 1 never phases")
	_check(second.roll_result.ball_id == "ball.wraith" and passed in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10], "on roll 2 the coated ball passed through a pin (%d)" % passed)
	_check(not second.knockdown_log.knockdowns.any(func(k): return int(k.position) == passed and k.cause == "ball"), "the ball never knocked the pin it passed (%d) down itself" % passed)
	_wraith(frame, 2, second)
	var felled: int = second.roll_result.fallen_positions.size()
	_check(_charm_sum(frame.result, 4, "add_value") == 10.0 * felled, "Second Sight pays +10 for each of roll 2's %d pins" % felled)
	var standing: int = 10 - first.roll_result.fallen_positions.size() - felled
	_check(_charm_sum(frame.result, 5, "add_value") == 6.0 * standing, "Vigil pays +6 for each of the %d pins left" % standing)
	_reflected(frame, false)
	_haunted(frame)
	await _capture("c37_phase")
	await _finish_match("the opener", frame)

func _wraith_feature() -> void:
	await _wait_for(func(): return lab.state == "aim", "the feature ready")
	var before: int = lab.history.size()
	await _aim()
	var card := await _arm_any_wraith()
	_check(not card.is_empty(), "feature: a Wraith Ball arms from the hand")
	await _throw(STRIKE)
	var frame := await _banked("feature, a Wraith strike", before)
	var first: Dictionary = frame.reports[0]
	_check(int(first.knockdown_log.get("phased", 0)) == 0, "a ball thrown on roll 1 never phases, even the coated one (%s)" % ("coated" if card == coated else "plain"))
	_wraith(frame, 1, first)
	_haunted(frame)
	await _capture("c37_wraith")
	await _finish_match("the feature", frame)

func _hushed_wraith() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "the Hush's introduction")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Hush's match ready")
	_check(lab.division.rules() == ["boss_rule.silence"], "the Hush plays Silence")
	var before: int = lab.history.size()
	await _aim()
	_check(not (await _arm_any_wraith()).is_empty(), "the Hush: a Wraith Ball arms from the hand")
	await _throw(STRIKE)
	var frame := await _banked("the Hush, a Wraith strike", before)
	_check(not frame.result.events.any(func(e): return int(e.get("repeat", 0)) > 0) and frame.lines.any(func(l): return l.begins_with("Silence: ")),
		"under Silence the Wraith Ball repeats nothing, and the log says so")
	_check(_charm_sum(frame.result, 3, "add_mult") == 8.0, "Haunting counts the Wraith Ball's two stopped repeats: +8 Mult (W19-12b)")
	await _spectral_win("the Hush", {"match_over": frame.match_over})

func _frozen_reflection() -> void:
	await _to_boss("Division 2")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Widow's match ready")
	_check(lab.division.rules() == ["boss_rule.charm_freeze"], "the Winter Widow plays Charm Freeze")
	var before: int = lab.history.size()
	await _aim()
	await _throw(STRIKE)
	var frame := await _banked("the Widow, a strike", before)
	_check(frame.lines.has("Charm Freeze: Flat Bonus, the leftmost Charm, did nothing"), "the log names the frozen Flat Bonus")
	_reflected(frame, true)
	await _capture("c37_reflection")
	await _spectral_win("the Winter Widow", {"match_over": frame.match_over})

func _fading_vigil() -> void:
	await _to_boss("Division 3")
	await _focus_accept(lab.hud.intro_button)
	await _wait_for(func(): return lab.state == "aim", "the Wisp's match ready")
	_check(lab.division.rules() == ["boss_rule.fading"], "the Wisp plays Fading")
	var before: int = lab.history.size()
	await _aim()
	await _throw(LEAVE_136)
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), "the Wisp roll 2", ROLL_FRAMES)
	if lab.state != "scoring":
		await _aim()
		await _throw(MISS_ALL)
	var frame := await _banked("the Wisp, an open frame", before)
	var fallen := 0
	for report in frame.reports:
		fallen += report.roll_result.fallen_positions.size()
	_check(frame.result.category == "open" and fallen < 10, "the Wisp's frame is open (%d down)" % fallen)
	_check(_charm_sum(frame.result, 5, "add_value") == 12.0 * (10 - fallen), "under Fading Vigil pays +12 for each of the %d pins left" % (10 - fallen))
	await _capture("c37_vigil")
	await _spectral_win("the Wisp", {"match_over": frame.match_over})

## The bank of the frame begun at history index `before`, against an independent resolution.
func _banked(label: String, before: int) -> Dictionary:
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		await _throw(CLEANUP)
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var built := Builder.build(loadout, lab.content.catalogue, reports, {}, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(s): return String(s.text))
	print("J03C37 %s: category=%s banked=%d expected=%d value=%s mult=%s balls=%s fallen=%s phased=%s" % [label, scored.result.category, scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), str(reports.map(func(r): return r.roll_result.ball_id)),
		str(reports.map(func(r): return r.roll_result.fallen_positions)), str(reports.map(func(r): return int(r.knockdown_log.get("phased", 0))))])
	for l in lines: print("J03C37   " + l)
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines}

## The Wraith Ball thrown on `roll` repeats that roll's last pin down, once, and the log names it.
func _wraith(frame: Dictionary, roll: int, report: Dictionary) -> void:
	var order := Builder.knockdown_order(report.knockdown_log, report.roll_result.fallen_positions)
	var repeats: Array = frame.result.events.filter(func(e): return int(e.get("repeat", 0)) > 0 and e.get("cause", "") == "roll:%d" % roll)
	var want: Array = [] if order.is_empty() else [int(order[-1]), int(order[-1])] # W19-12b: twice
	_check(_sorted(repeats) == want and frame.lines.filter(func(l): return l.contains("· Roll %d Wraith Ball)" % roll)).size() == want.size(),
		"the Wraith Ball repeats roll %d's last pin down %s (order %s), the line naming it" % [roll, str(want), str(order)])

## Reflection (slot 2) applies Flat Bonus (slot 1), frozen or not.
func _reflected(frame: Dictionary, frozen: bool) -> void:
	var copied: Array = frame.result.events.filter(func(e): return e.get("source", "") == "charm:2" and int(e.get("copy_slot", 0)) == 1 and e.get("op", "") == "add_mult")
	_check(copied.size() == 1 and float(copied[0].amount) == 4.0 and _charm_sum(frame.result, 1, "add_mult") == (0.0 if frozen else 4.0),
		"Reflection copies Flat Bonus's +4 Mult (%s)" % ("which is frozen itself" if frozen else "which pays too"))

## Haunting (slot 3): +4 Mult per retrigger this frame, at most five (W19-12b: +4, from +2).
func _haunted(frame: Dictionary) -> void:
	var retriggers := int(frame.result.get("retriggers", 0))
	_check(retriggers > 0 and _charm_sum(frame.result, 3, "add_mult") == 4.0 * mini(retriggers, 5), "Haunting pays +4 Mult for each of %d retriggers" % retriggers)

static func _charm_sum(result: Dictionary, slot: int, op: String) -> float:
	var total := 0.0
	for e in result.get("events", []):
		if e.get("source", "") == "charm:%d" % slot and e.get("op", "") == op and int(e.get("copy_slot", 0)) == 0:
			total += float(e.amount)
	return total

func _arm_card(uid: String) -> bool:
	if uid not in lab.equipment.hand:
		return false
	await _tap(lab.card_hand.button_for(uid))
	return lab.armed_ball_id() == "ball.wraith"

func _arm_any_wraith() -> String:
	for uid in [plain, coated]:
		if await _arm_card(uid):
			return uid
	return ""

func _capture(label: String) -> void:
	print("J03C37 %s lab=%s rules=%s lane=%s score=%d" % [label, lab.state, str(lab.division.rules()), lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
