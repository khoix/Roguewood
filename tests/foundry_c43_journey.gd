extends "res://tests/foundry_c41_journey.gd"
## J03C43 (E18-C43, W20-6, Foundry's physics primitives): blasts, splitting and mass in
## the real game, before any Foundry item uses them, on the C41 fixture League
## (--content=foundry_c41: five Ruby and five Prism pins, none heavier than Wood) and
## the opener's House Oil. No catalogue item has the primitives yet, so one logged
## fixture step adds mechanics_c43's fixture items to this run's catalogue and puts
## them in the run, as if bought: a deck of three ball cards (the Spark Ball, the
## Splitter Ball, and the Counterweight wearing the Shrapnel Coat), a Fuse Pin at 5, a
## Lead Weight on the pin at 2, and the Charms Blast Radius (+15 Value per pin a blast
## knocks down), Powder (+1 Mult per blast), the chain blast (at three or more pins)
## and Dead Weight (+1 Mult per pin heavier than Wood, -1 per lighter). Then real input:
##   frame 1: the Spark Ball, armed by a tap, bursts the pins around the first pin it
##            hits; the Fuse Pin bursts when it falls; every pin a blast took names it,
##            and the Charms pay for them;
##   frame 2: the Splitter Ball splits in two at 15 ft, and both halves roll on;
##   frame 3: the Counterweight weighs 5% more for the one heavy pin; thrown into the
##            gutter, the Shrapnel Coat bursts at the gutter's edge, and what that blast
##            knocked down still counts for the gutter ball.
## Every bank equals an independent resolution. Run with --fixed-fps 60.
const C43 = preload("res://tests/mechanics_c43_test.gd")
const Contracts = preload("res://src/contracts/contracts.gd")
const LANDSCAPE := Vector2i(800, 450)
const FIXTURES := ["ball.test_spark", "ball.test_splitter", "ball.test_counterweight", "pin.test_fuse", "pin_mod.test_lead_weight", "ball_mod.test_shrapnel",
	"charm.test_blast_radius", "charm.test_powder", "charm.test_chain", "charm.test_dead_weight"]
var coated := "" # the Counterweight's card, wearing the Shrapnel Coat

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
	_check(lab.content.id == "foundry_c41", "the C41 fixture League is loaded")
	_check(lab.lane.lane_condition in ["lane.house", "lane_condition.house_oil"] and lab.lane.rules.is_empty(), "the opener plays House Oil")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _fixture()
	await _spark_frame()
	await _gutter_frame()
	await _split_frame()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_J03C43_OK")
	quit(0 if failures.is_empty() else 1)

## The logged fixture step: the fixture items join this run's catalogue and the run.
func _fixture() -> void:
	var catalogue: Dictionary = lab.content.catalogue
	var added: Array = C43._catalogue_with_fixtures().items.filter(func(i): return String(i.id) in FIXTURES)
	_check(added.size() == FIXTURES.size(), "mechanics_c43 has every fixture item")
	catalogue.items.append_array(added)
	for item in added:
		lab._names[item.id] = item.name
	var run = lab.run
	run._index(catalogue)
	run.charms = [Inventory._entry("charm.test_blast_radius", 0), Inventory._entry("charm.test_powder", 0), Inventory._entry("charm.test_chain", 0), Inventory._entry("charm.test_dead_weight", 0)]
	run.rack[5] = Inventory._entry("pin.test_fuse", 0)
	run.rack[2].mod = "pin_mod.test_lead_weight"
	for key in run.cards.keys(): run.cards.erase(key)
	for id in ["ball.test_spark", "ball.test_splitter", "ball.test_counterweight"]:
		_check(run.place(id, 0, "card:new").is_empty(), "the %s card joins the deck" % id)
	for uid in run.cards:
		if run.cards[uid].item_id == "ball.test_counterweight": coated = uid
	_check(run.place("ball_mod.test_shrapnel", 0, "card:" + coated).is_empty() and run.cards[coated].mod == "ball_mod.test_shrapnel", "the Shrapnel Coat goes on the Counterweight")
	lab.equipment.sync(run.deck_cards())
	for uid in run.cards: # dealt into this frame's hand, as every frame deals all three (a hand holds four)
		if uid not in lab.equipment.hand: lab.equipment.hand.append(uid)
	lab._new_roll() # the lane racks the Fuse Pin and the Lead Weight, as a new roll would
	lab._refresh_hand()
	for i in 3: await process_frame
	print("J03C43 fixture: mechanics_c43's items in the run's catalogue; a deck of the Spark Ball, the Splitter Ball and the Counterweight wearing the Shrapnel Coat; a Fuse Pin at 5, a Lead Weight at 2; Blast Radius, Powder, the chain blast and Dead Weight")

## Frame 1: the Spark Ball's first-contact blast, the Fuse Pin's, and their pins.
func _spark_frame() -> void:
	await _aim()
	var armed := await _arm("ball.test_spark")
	if not armed:
		var button: Button = lab.card_hand.button_for("card-3")
		print("J03C43 arm: button=%s visible=%s disabled=%s armed=%s" % [str(button), str(button.is_visible_in_tree()) if button else "-", str(button.disabled) if button else "-", lab.armed_ball_id()])
	_check(armed, "the Spark Ball arms from the hand")
	_check(is_equal_approx(float(lab.lane.pins[5].mass), Lane.PIN_MASS) and is_equal_approx(float(lab.lane.pins[2].mass), Lane.PIN_MASS * 1.3), "the Lead Weight's pin weighs 1.3 times as much on the lane, the Fuse Pin as Wood")
	var frame := await _c43_frame([HOOK], [HOOK_SPIN], "the Spark Ball")
	var report: Dictionary = frame.reports[0]
	var log: Dictionary = report.knockdown_log
	var blasts: Array = log.get("blasts", [])
	print("J03C43 Spark blasts=%s knockdowns=%s" % [str(blasts), str(log.knockdowns.map(func(k): return [k.position, k.cause, k.source_position, k.get("blast", 0)]))])
	_check(report.roll_result.ball_id == "ball.test_spark" and not blasts.is_empty() and blasts[0].kind == "contact", "the Spark Ball bursts at the first pin it hits (%s)" % str(blasts.map(func(b): return b.kind)))
	var first_ball: Array = log.knockdowns.filter(func(k): return k.cause == "ball")
	_check(not blasts.is_empty() and int(blasts[0].source_position) in report.roll_result.fallen_positions and int(blasts[0].source_position) not in blasts[0].moved,
		"the burst is centred on the pin the ball hit, and never moves it")
	var fuse: Array = blasts.filter(func(b): return b.kind == "fall" and int(b.source_position) == 5)
	_check(5 in report.roll_result.fallen_positions and fuse.size() == 1, "the Fuse Pin bursts once when it falls")
	var taken: Array = log.knockdowns.filter(func(k): return int(k.get("blast", 0)) > 0)
	_check(not taken.is_empty() and taken.all(func(k): return int(k.blast) <= blasts.size()), "%d pins fell to a blast, each naming it" % taken.size())
	_check(log.knockdowns.filter(func(k): return k.cause == "blast").all(func(k): return int(k.chain_depth) == 1 and int(k.source_position) == int(blasts[int(k.blast) - 1].source_position)),
		"each pin a blast took has the blast's centre as its source")
	_check(Contracts.validate("knockdown_log", log).is_empty(), "the knockdown log satisfies its contract: %s" % str(Contracts.validate("knockdown_log", log)))
	_check(_charm_sum(frame.result, 1, "add_value") == 15.0 * taken.size(), "Blast Radius pays +15 for each of the %d pins a blast knocked down" % taken.size())
	_check(_charm_sum(frame.result, 2, "add_mult") == float(blasts.size()), "Powder pays +1 Mult for each of the %d blasts" % blasts.size())
	_check(_charm_sum(frame.result, 4, "add_mult") == 1.0, "Dead Weight pays +1 Mult for the one pin heavier than Wood")
	_check(not log.has("mass") and not log.has("split"), "the Spark Ball weighs as standard and does not split")
	await _capture("c43_blasts")
	await _match_done("the opener", frame)

## Frame 2: the Splitter Ball splits in two at 15 ft; both halves roll on.
func _split_frame() -> void:
	await _wait_for(func(): return lab.state == "intro" and lab.hud.intro.visible, "Foreman Kole's introduction")
	await _begin("Foreman Kole")
	await _aim()
	_check(await _arm("ball.test_splitter"), "the Splitter Ball arms from the hand")
	var frame := await _c43_frame([HOOK], [HOOK_SPIN], "the Splitter Ball")
	var report: Dictionary = frame.reports[0]
	var log: Dictionary = report.knockdown_log
	print("J03C43 Splitter split=%s fallen=%s ball_2=%s" % [str(log.get("split")), str(report.roll_result.fallen_positions), str(report.final_state.get("ball_2"))])
	_check(report.roll_result.ball_id == "ball.test_splitter" and bool(log.get("split", false)) and report.final_state.has("ball_2"), "the Splitter Ball splits in two, and the report keeps the second half's place")
	_check(not report.roll_result.fallen_positions.is_empty() and not bool(log.get("gutter", false)), "the halves reach the pins (%d down)" % report.roll_result.fallen_positions.size())
	_check(Contracts.validate("knockdown_log", log).is_empty(), "the split roll's log satisfies its contract")
	while not bool(frame.match_over):
		await _focus_accept(lab.next_rack)
		frame = await _c43_frame([HOOK], [HOOK_SPIN], "Foreman Kole frame")
	_check(lab.division.outcome != "lost", "Foreman Kole is beaten")

## Frame 3: the Counterweight's mass, and the Shrapnel Coat's blast beside the gutter.
func _gutter_frame() -> void:
	await _aim()
	_check(await _arm("ball.test_counterweight"), "the Counterweight, wearing the Shrapnel Coat, arms from the hand")
	var frame := await _c43_frame([GUTTER], [0.0], "the Counterweight into the gutter")
	var report: Dictionary = frame.reports[0]
	var log: Dictionary = report.knockdown_log
	var blasts: Array = log.get("blasts", [])
	print("J03C43 Counterweight mass=%s gutter=%s blasts=%s fallen=%s" % [str(log.get("mass")), str(log.get("gutter")), str(blasts), str(report.roll_result.fallen_positions)])
	_check(is_equal_approx(float(log.get("mass", 0.0)), 1.05), "the Counterweight weighs 5%% more for the one heavy pin (%s)" % str(log.get("mass")))
	_check(bool(log.get("gutter", false)) and not blasts.is_empty() and blasts[0].kind == "gutter" and int(blasts[0].source_position) == 0 and blasts.slice(1).all(func(b): return b.kind != "gutter"),
		"the gutter ball's Shrapnel Coat bursts once beside the gutter, at no pin")
	var fallen: Array = report.roll_result.fallen_positions
	_check(not fallen.is_empty() and log.knockdowns.all(func(k): return int(k.get("blast", 0)) > 0) and log.knockdowns.any(func(k): return int(k.blast) == 1),
		"the %d pins its blast (and the blasts it set off) knocked down still count for the gutter ball" % fallen.size())
	_check(_charm_sum(frame.result, 1, "add_value") == 15.0 * fallen.size(), "Blast Radius pays for them")
	_check(Contracts.validate("knockdown_log", log).is_empty(), "the gutter roll's log satisfies its contract")
	await _capture("c43_gutter_blast")
	root.size = LANDSCAPE
	for i in 4: await process_frame
	await _capture("c43_gutter_blast_landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame
	await _match_done("the feature", frame)

## Hooks with the House Ball until the match is over, then through the shop.
func _match_done(label: String, last: Dictionary) -> void:
	while not bool(last.match_over):
		await _focus_accept(lab.next_rack)
		last = await _c43_frame([HOOK], [HOOK_SPIN], label + " frame")
	_check(lab.division.outcome != "lost", "%s is won" % label)
	await _to_shop(label)
	await _leave_shop()

## One frame (CLEANUP for a second roll none is given for), its bank checked against an
## independent resolution; the lane carries the rules in force and the chain blast.
func _c43_frame(shots: Array, spins: Array, label: String) -> Dictionary:
	var rules: Array = lab.division.rules()
	var context: Dictionary = RivalRules.frame_context(rules, lab.frame_context())
	var loadout: Dictionary = RivalRules.frame_loadout(rules, lab.run.loadout())
	var before: int = lab.history.size()
	await _throw(shots[0], spins[0])
	var wanted: Dictionary = RivalRules.lane_rules(rules)
	_check(wanted.keys().all(func(k): return lab.lane.rules.get(k) == wanted[k]) and lab.lane.rules.get("chain_blast", {}).get("min", 0) == 3,
		"%s: the roll's lane carries the rules in force and the chain blast (%s)" % [label, str(lab.lane.rules)])
	await _wait_for(func(): return lab.state == "scoring" or (lab.state == "aim" and lab.lane.state == "ready"), label + " next roll or scoring", ROLL_FRAMES)
	if lab.state != "scoring":
		await _throw(shots[1] if shots.size() > 1 else CLEANUP, spins[1] if spins.size() > 1 else 0.0)
	var scored := await _scored()
	var reports: Array = lab.history.slice(before)
	var built := Builder.build(loadout, lab.content.catalogue, reports, {}, context)
	var expected := Rules.resolve(built.frame) if built.ok else {"score": -1}
	var banked: int = RivalRules.bank(rules, expected).score if built.ok else -1
	var lines: Array = lab.scored_frames[-1].steps.map(func(st): return String(st.text))
	print("J03C43 %s: category=%s banked=%d expected=%d value=%s mult=%s balls=%s fallen=%s" % [label, scored.result.category, scored.banked, banked,
		str(scored.result.get("pin_value")), str(scored.result.get("mult")), str(reports.map(func(r): return r.roll_result.ball_id)), str(reports.map(func(r): return r.roll_result.fallen_positions))])
	for l in lines: print("J03C43   " + l)
	_check(built.ok and scored.banked == banked, "%s banks the independent resolution (%d vs %d) %s" % [label, scored.banked, banked, "" if built.ok else str(built.errors)])
	return {"result": scored.result, "banked": int(scored.banked), "reports": reports, "match_over": bool(scored.match_over), "lines": lines}

static func _charm_sum(result: Dictionary, slot: int, op: String) -> float:
	var total := 0.0
	for e in result.get("events", []):
		if e.get("source", "") == "charm:%d" % slot and e.get("op", "") == op and int(e.get("copy_slot", 0)) == 0:
			total += float(e.amount)
	return total

func _capture(label: String) -> void:
	print("J03C43 %s lab=%s lane=%s score=%d" % [label, lab.state, lab.lane.lane_condition, lab.division.match_score])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)
