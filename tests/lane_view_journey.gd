extends "res://tests/slice_journey.gd"
## JUI61 (UI-61, owner 2026-12-03): the hand's Lane button and the lane from above,
## in the real game (House League, the default content). Real input:
##   the hand has no pile counts ("Draw · Discard · Used"); Lane sits beside Pins and
##   Cycle, all on screen; a tap opens the Lane view on House Oil (oil to 40 ft,
##   nothing else), inside the screen; Close closes it and the match is still at aim;
##   a logged fixture step puts the live lane on Warped Boards: the view now draws its
##   band from 20 to 40 ft pushing right, and names it;
##   landscape: Lane is on screen and the sheet fits, the map beside its notes.
## UI-63: in each lane shown, portrait and landscape, the drawing is centred in the map.
## UI-62: with a Metronome (a logged fixture step), its tick sits at the hand's top left.
## Its captures also show Two-Tone with Narrow Lane, Grit, Brass Inlay and the Crowned
## Lane (E18-C29), opened on the same view.
const LaneSpec = preload("res://src/simulation/lane_spec.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")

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
	for i in 4: await process_frame
	await _hand()
	await _house()
	await _warped()
	await _others()
	await _landscape()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_UI61_OK")
	quit(0 if failures.is_empty() else 1)

func _hand() -> void:
	var hand = lab.card_hand
	_check(not hand.info.text.contains("Draw") and not hand.info.text.contains("Discard") and not hand.info.text.contains("Used"), "the hand shows no pile counts: '%s'" % hand.info.text)
	var screen: Rect2 = lab.get_viewport_rect()
	for button in [hand.cycle_button, hand.pins_button, hand.lane_button]:
		_check(button.is_visible_in_tree() and not button.disabled and screen.encloses(button.get_global_rect()), "%s is on screen and usable (%s)" % [button.text, str(button.get_global_rect())])
	_check(hand.lane_button.text == "Lane" and hand.lane_button.get_parent() == hand.pins_button.get_parent(), "Lane sits beside Pins")
	# UI-62 (owner, 2026-12-03): an aiming marker (the Metronome's tick) sits at the
	# hand's top left, not beside the ball.
	lab.run.charms.append({"item_id": "charm.metronome", "growth": 0})
	print("JUI61 fixture: a Metronome in the Charms, for its marker")
	for i in 3: await process_frame
	var tick: Control = hand.status_row.get_node_or_null("MetronomeStatus")
	var hand_rect: Rect2 = hand.get_global_rect()
	_check(tick != null and tick.is_visible_in_tree() and hand_rect.encloses(tick.get_global_rect()) and tick.get_global_rect().position.x < hand_rect.position.x + hand_rect.size.x * 0.5
		and tick.get_global_rect().position.y < hand_rect.position.y + 80.0, "UI-62: the Metronome's tick is at the hand's top left (%s in %s)" % [str(tick.get_global_rect()) if tick else "none", str(hand_rect)])
	await _capture("ui61_hand")
	lab.run.charms.pop_back()
	for i in 2: await process_frame
	_check(not tick.visible, "without the Metronome, no tick")

func _house() -> void:
	await _tap(lab.card_hand.lane_button)
	for i in 3: await process_frame
	var view = lab.lane_view
	_check(view.visible and view.title.text == "The Lane: House Oil", "Lane opens the lane from above: '%s'" % view.title.text)
	_check(view.spec_shown.oil_left == LaneSpec.OIL_END_F and view.spec_shown.oil_right == LaneSpec.OIL_END_F and view.spec_shown.zones.is_empty(), "House Oil: oil to 40 ft, nothing else")
	_check(view.get_viewport_rect().encloses(view.sheet.get_global_rect()) and view.map.size.y >= 280.0, "portrait: the sheet fits the screen, the map tall (%s)" % str(view.sheet.get_global_rect()))
	_centred(view, "House Oil")
	await _capture("ui61_house")
	_check(lab.state == "aim" and lab.history.is_empty(), "nothing was thrown under the sheet")
	await _tap(view.close_button)
	await process_frame
	_check(not view.visible and lab.state == "aim", "Close closes it; the match waits at aim")

func _warped() -> void:
	lab.lane.lane_condition = LaneSpec.WARPED_BOARDS
	print("JUI61 fixture: the live lane set to Warped Boards")
	await _tap(lab.card_hand.lane_button)
	for i in 3: await process_frame
	var view = lab.lane_view
	var zones: Array = view.spec_shown.zones
	_check(view.title.text == "The Lane: Warped Boards" and zones.size() == 1 and zones[0].kind == "warp" and zones[0].from == LaneSpec.WARP_START_F and zones[0].to == LaneSpec.WARP_END_F,
		"Warped Boards: its band from 20 to 40 ft (%s)" % view.title.text)
	_check(view.notes.text.contains("right gutter"), "the notes say where it pushes: %s" % view.notes.text)
	_centred(view, "Warped Boards")
	await _capture("ui61_warped")
	await _tap(view.close_button)
	lab.lane.lane_condition = "lane.house"

func _others() -> void:
	var view = lab.lane_view
	view.open(view.spec(LaneSpec.TWO_TONE, RivalRules.lane_rules(["boss_rule.narrow_lane"]), "Two-Tone", "The lane's two halves hook differently.\nNarrow Lane: Each gutter edge is two boards in. Crossing it is a gutter ball."))
	for i in 3: await process_frame
	_check(view.notes.find_child("Modification", false, false) != null, "a rule in force reads as its own box")
	_centred(view, "Two-Tone, Narrow Lane")
	await _capture("ui61_two_tone_narrow")
	view.open(view.spec(LaneSpec.GRIT, {}, "Grit", "The ball loses speed on the gritty front of the lane."))
	for i in 3: await process_frame
	_centred(view, "Grit")
	await _capture("ui61_grit")
	# E18-C29: Royal's two lanes.
	view.open(view.spec(LaneSpec.INLAY, {}, "Brass Inlay", "A ball on the inlay cannot hook until 40 ft: A curve must start off it, and a ball that drifts onto it runs straight from there."))
	for i in 3: await process_frame
	_centred(view, "Brass Inlay")
	await _capture("ui61_inlay")
	view.open(view.spec(LaneSpec.CROWNED, {}, "Crowned Lane", "An off-centre ball drifts outward between 15 and 45 ft: A wide line or a late hook ends in the gutter."))
	for i in 3: await process_frame
	_centred(view, "Crowned Lane")
	await _capture("ui61_crowned")
	# E18-C34: Spectral's two lanes; the Ghost Line with a previous roll's hooking line.
	view.open(view.spec(LaneSpec.MIRROR, {}, "Mirror Line", "At 42 ft the ball's spin turns over: A hook that has begun bends back the other way, and a straight ball runs on."))
	for i in 3: await process_frame
	_centred(view, "Mirror Line")
	await _capture("ui61_mirror")
	var line: Array = []
	for i in LaneSpec.ghost_samples():
		line.append(0.28 - 0.3 * pow(float(i) / float(LaneSpec.ghost_samples() - 1), 2.0))
	view.open(view.spec(LaneSpec.GHOST_LINE, {}, "Ghost Line", "From 20 to 45 ft the ball is drawn toward the match's previous roll: Its line repeats.", line))
	for i in 3: await process_frame
	_check(view.map.spec.zones.any(func(z): return z.kind == "ghost" and z.path.size() == LaneSpec.ghost_samples()), "the Ghost Line's map carries the previous line")
	_centred(view, "Ghost Line")
	await _capture("ui61_ghost")
	# E18-C41: Foundry's two lanes; the Slag Heap with a match's lumps.
	view.open(view.spec(LaneSpec.ROLLING_MILL, {}, "Rolling Mill", "From 15 to 45 ft the lane is grooved steel: A ball with little side spin drops into the nearest groove and rides it. A curve hops the grooves."))
	for i in 3: await process_frame
	_check(view.map.spec.zones.any(func(z): return z.kind == "mill" and z.grooves.size() >= 9), "the Rolling Mill's map carries its grooves")
	_centred(view, "Rolling Mill")
	await _capture("ui61_mill")
	view.open(view.spec(LaneSpec.SLAG_HEAP, {}, "Slag Heap", "Lumps of cooled slag lie between 20 and 40 ft: A ball that rolls over one is knocked aside, a heavier ball less.", [], LaneSpec.slag_lumps(41)))
	for i in 3: await process_frame
	_check(view.map.spec.zones.any(func(z): return z.kind == "slag" and z.lumps.size() == LaneSpec.SLAG_COUNT), "the Slag Heap's map carries the match's lumps")
	_centred(view, "Slag Heap")
	await _capture("ui61_slag")
	await _nature(view, "")
	view.close()

## E18-C49: Nature's three lanes: this match's thorns, the wind, and the moss on the
## match's earlier lines. Opened one after another, the sheet always fits its own note
## (the Moss's comes out as tall as the Wind's, so nothing says that it changed).
func _nature(view, suffix: String) -> void:
	var strips := [range(LaneSpec.moss_samples()).map(func(i): return 0.3 - 0.0075 * i), range(LaneSpec.moss_samples()).map(func(_i): return -0.1)]
	for shown in [[LaneSpec.THORNS, "Thorns", "Thorn clumps lie scattered over every straight line to the pocket. Each one a ball hits slows it and knocks it sideways, so curve around them."],
			[LaneSpec.WIND, "Wind", "A crosswind pushes every straight throw sideways. It keeps shifting until you let go. Curved throws ignore it."],
			[LaneSpec.MOSS, "Moss", "Moss grows over every line already rolled this match. Roll the same line again and the ball drags, slides off it and hits softer."]]:
		view.open(view.spec(shown[0], {}, shown[1], shown[2], [], [], {"thorns": LaneSpec.thorn_clumps(49), "moss": strips}))
		for i in 3: await process_frame
		_check(view.map.spec.zones.size() == 1 and view.map.spec.zones[0].get("clumps", []).size() == (LaneSpec.THORN_COUNT if shown[0] == LaneSpec.THORNS else 0) and view.map.spec.zones[0].get("strips", []).size() == (2 if shown[0] == LaneSpec.MOSS else 0), "the map of %s carries what lies on it" % shown[1])
		_check(is_equal_approx(view.sheet.size.y, view.sheet.get_combined_minimum_size().y) and view.get_viewport_rect().encloses(view.sheet.get_global_rect()), "%s: the sheet fits its content, on screen (%s)" % [shown[1], str(view.sheet.get_global_rect())])
		_centred(view, shown[1] + suffix.replace("_", ", "))
		await _capture("ui61_" + String(shown[1]).to_lower() + suffix)

## UI-63: the drawing (distance marks, lane, labels) sits in the middle of the
## map, its margins equal to within a pixel.
func _centred(view, label: String) -> void:
	var map = view.map
	var r: Rect2 = map.lane_rect()
	var left: float = r.position.x - map.GUTTER_PX - map.ticks_px()
	var right: float = map.size.x - (left + map.content_width(r.size.x))
	_check(left > 8.0 and absf(left - right) <= 1.5, "%s: the lane drawing is centred (margins %.0f and %.0f)" % [label, left, right])
	# The capitals rule: every line of every label on the map starts with a capital.
	for item in map._items():
		for text in String(item.text).split("\n"):
			_check(text.left(1) == text.left(1).to_upper(), "%s: the map's label line starts with a capital (%s)" % [label, text])
	# UI-69: the caption is centred in its own thin frame.
	var frame: PanelContainer = view.notes_frame
	var style := frame.get_theme_stylebox("panel") as StyleBoxFlat
	var line: Control = view.notes.get_child(0) if view.notes.get_child_count() > 0 else null
	_check(frame.visible and view.notes.centered and style != null and style.border_width_top == 1 and line is RichTextLabel
		and (line as RichTextLabel).text.begins_with("[center]") and view.sheet.get_global_rect().encloses(frame.get_global_rect()),
		"%s: the caption is centred, in a thin border (%s)" % [label, str(frame.get_global_rect())])

func _landscape() -> void:
	root.size = Vector2i(844, 390)
	for i in 6: await process_frame
	var lane_button: Button = lab.card_hand.lane_button
	_check(lab.get_viewport_rect().encloses(lane_button.get_global_rect()), "landscape: Lane is on screen (%s)" % str(lane_button.get_global_rect()))
	await _tap(lane_button)
	for i in 3: await process_frame
	var view = lab.lane_view
	var sheet: Rect2 = view.sheet.get_global_rect()
	_check(view.visible and view.get_viewport_rect().encloses(sheet) and not view.body.vertical, "landscape: the sheet fits the screen, the map beside its notes (%s)" % str(sheet))
	_centred(view, "landscape")
	await _capture("ui61_landscape")
	# E18-C41: Foundry's two lanes in landscape too (the style rule).
	view.open(view.spec(LaneSpec.ROLLING_MILL, {}, "Rolling Mill", "From 15 to 45 ft the lane is grooved steel: A ball with little side spin drops into the nearest groove and rides it. A curve hops the grooves."))
	for i in 3: await process_frame
	_centred(view, "Rolling Mill, landscape")
	await _capture("ui61_mill_landscape")
	view.open(view.spec(LaneSpec.SLAG_HEAP, {}, "Slag Heap", "Lumps of cooled slag lie between 20 and 40 ft: A ball that rolls over one is knocked aside, a heavier ball less.", [], LaneSpec.slag_lumps(41)))
	for i in 3: await process_frame
	_centred(view, "Slag Heap, landscape")
	await _capture("ui61_slag_landscape")
	await _nature(view, "_landscape")
	await _tap(view.close_button)
	# Turned upright again: the sheet is laid out for the new width, its note included.
	root.size = PORTRAIT
	for i in 6: await process_frame
	await _nature(view, "_turned")
	view.close()
	root.size = Vector2i(844, 390)
	for i in 6: await process_frame
