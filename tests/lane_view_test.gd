extends RefCounted
## UI-61: what the Lane view draws, from LaneSpec's own numbers: each condition's
## oil, backend and zones, and Narrow Lane's edge.
const LaneView = preload("res://src/presentation/lane_view.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const RivalRules = preload("res://src/rules/rival_rules.gd")

static func run() -> Array[String]:
	var failures: Array[String] = []
	var house := LaneView.spec("lane.house", {}, "House Oil", "")
	_expect(house.oil_left == Lane.OIL_END_F and house.oil_right == Lane.OIL_END_F and not house.dry and house.zones.is_empty() and house.edge == Lane.LANE_HALF_WIDTH,
		"House Oil: oil to 40 ft on both sides, nothing else", failures)
	_expect(LaneView.spec(Lane.LONG_OIL, {}, "", "").oil_right == Lane.LONG_OIL_END_F, "Long Oil runs to 47 ft", failures)
	var two := LaneView.spec(Lane.TWO_TONE, {}, "", "")
	_expect(two.oil_left == Lane.TWO_TONE_LEFT_END_F and two.oil_right == Lane.OIL_END_F, "Two-Tone: 34 ft on the left, 40 on the right", failures)
	_expect(LaneView.spec("lane_condition.dry_backend", {}, "", "").dry, "Dry Backend is drawn dry", failures)
	var grit := LaneView.spec(Lane.GRIT, {}, "", "")
	_expect(grit.zones.size() == 1 and grit.zones[0].kind == "grit" and grit.zones[0].from == 0.0 and grit.zones[0].to == Lane.GRIT_END_F and String(grit.zones[0].label).contains("0–30 ft"),
		"Grit: the front 30 ft", failures)
	var warp := LaneView.spec(Lane.WARPED_BOARDS, {}, "", "")
	_expect(warp.zones.size() == 1 and warp.zones[0].kind == "warp" and warp.zones[0].from == Lane.WARP_START_F and warp.zones[0].to == Lane.WARP_END_F
		and String(warp.zones[0].label).contains("20–40 ft") and String(warp.zones[0].label).contains("right"), "Warped Boards: 20 to 40 ft, pushing right", failures)
	var inlay := LaneView.spec(Lane.INLAY, {}, "", "")
	_expect(inlay.zones.size() == 1 and inlay.zones[0].kind == "inlay" and inlay.zones[0].from == 0.0 and inlay.zones[0].to == Lane.INLAY_END_F
		and inlay.zones[0].half_width == Lane.INLAY_HALF_WIDTH and String(inlay.zones[0].label).contains("0–40 ft") and inlay.oil_right == Lane.OIL_END_F,
		"Brass Inlay (E18-C29): a strip five boards wide to 40 ft, House Oil beside it", failures)
	var crown := LaneView.spec(Lane.CROWNED, {}, "", "")
	_expect(crown.zones.size() == 1 and crown.zones[0].kind == "crown" and crown.zones[0].from == Lane.CROWN_START_F and crown.zones[0].to == Lane.CROWN_END_F
		and String(crown.zones[0].label).contains("15–45 ft") and String(crown.zones[0].label).contains("outward"), "the Crowned Lane (E18-C29): 15 to 45 ft, pushing outward", failures)
	var mirror := LaneView.spec(Lane.MIRROR, {}, "", "")
	_expect(mirror.zones.size() == 1 and mirror.zones[0].kind == "mirror" and mirror.zones[0].at == Lane.MIRROR_F and String(mirror.zones[0].label).contains("42 ft")
		and mirror.oil_right == Lane.OIL_END_F, "the Mirror Line (E18-C34): a line at 42 ft, House Oil before it", failures)
	var ghost := LaneView.spec(Lane.GHOST_LINE, {}, "", "", [0.1, 0.11, 0.12])
	var no_line := LaneView.spec(Lane.GHOST_LINE, {}, "", "")
	_expect(ghost.zones.size() == 1 and ghost.zones[0].kind == "ghost" and ghost.zones[0].from == Lane.GHOST_START_F and ghost.zones[0].to == Lane.GHOST_END_F
		and ghost.zones[0].path == [0.1, 0.11, 0.12] and String(ghost.zones[0].label).contains("20–45 ft") and String(no_line.zones[0].label).contains("No line yet"),
		"the Ghost Line (E18-C34): 20 to 45 ft with the previous line drawn, or none yet", failures)
	var mill := LaneView.spec(Lane.ROLLING_MILL, RivalRules.lane_rules(["boss_rule.heavy_set"]), "", "")
	_expect(mill.zones.size() == 1 and mill.zones[0].kind == "mill" and mill.zones[0].from == Lane.MILL_START_F and mill.zones[0].to == Lane.MILL_END_F
		and mill.zones[0].grooves == Lane.grooves() and String(mill.zones[0].label).contains("15–45 ft") and mill.edge == Lane.LANE_HALF_WIDTH,
		"the Rolling Mill (E18-C41): steel from 15 to 45 ft with every groove; Heavy Set moves no edge", failures)
	var lumps := Lane.slag_lumps(41)
	var slag := LaneView.spec(Lane.SLAG_HEAP, {}, "", "", [], lumps)
	_expect(slag.zones.size() == 1 and slag.zones[0].kind == "slag" and slag.zones[0].from == Lane.SLAG_START_F and slag.zones[0].to == Lane.SLAG_END_F
		and slag.zones[0].lumps == lumps and String(slag.zones[0].label).contains("20–40 ft"),
		"the Slag Heap (E18-C41): 20 to 40 ft with this match's lumps", failures)
	var clumps := Lane.thorn_clumps(49)
	var thorns := LaneView.spec(Lane.THORNS, {}, "", "", [], [], {"thorns": clumps})
	_expect(thorns.zones.size() == 1 and thorns.zones[0].kind == "thorns" and thorns.zones[0].from == Lane.THORN_START_F and thorns.zones[0].to == Lane.THORN_END_F
		and thorns.zones[0].clumps == clumps and String(thorns.zones[0].label).contains("8–45 ft") and thorns.oil_right == Lane.OIL_END_F,
		"the Thorns (E18-C49): 8 to 45 ft with this match's clumps", failures)
	var wind := LaneView.spec(Lane.WIND, {}, "", "")
	_expect(wind.zones.size() == 1 and wind.zones[0].kind == "wind" and wind.zones[0].from == 0.0 and wind.zones[0].to == Lane.HEAD_PIN_F, "the Wind (E18-C49): the whole way to the head pin", failures)
	var strips := [range(Lane.moss_samples()).map(func(_i): return 0.1)]
	var moss := LaneView.spec(Lane.MOSS, {}, "", "", [], [], {"moss": strips})
	var bare := LaneView.spec(Lane.MOSS, {}, "", "")
	_expect(moss.zones.size() == 1 and moss.zones[0].kind == "moss" and moss.zones[0].from == Lane.MOSS_START_F and moss.zones[0].to == Lane.MOSS_END_F and moss.zones[0].strips == strips
		and String(moss.zones[0].label).contains("10–45 ft") and String(bare.zones[0].label).contains("None grown yet"),
		"the Moss (E18-C49): 10 to 45 ft with the match's strips, or none yet", failures)
	for zone in mill.zones + slag.zones + thorns.zones + wind.zones + moss.zones + bare.zones:
		for line in String(zone.label).split("\n"):
			_expect(line.left(1) == line.left(1).to_upper(), "every line of %s's label starts with a capital: %s" % [zone.kind, line], failures)
	var narrow := LaneView.spec("lane.house", RivalRules.lane_rules(["boss_rule.narrow_lane"]), "", "")
	_expect(narrow.edge < Lane.LANE_HALF_WIDTH and is_equal_approx(narrow.edge, Lane.LANE_HALF_WIDTH - 2 * Lane.BOARD_WIDTH), "Narrow Lane: each edge two boards in", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
