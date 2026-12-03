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
	var narrow := LaneView.spec("lane.house", RivalRules.lane_rules(["boss_rule.narrow_lane"]), "", "")
	_expect(narrow.edge < Lane.LANE_HALF_WIDTH and is_equal_approx(narrow.edge, Lane.LANE_HALF_WIDTH - 2 * Lane.BOARD_WIDTH), "Narrow Lane: each edge two boards in", failures)
	return failures

static func _expect(condition: bool, label: String, failures: Array[String]) -> void:
	if not condition:
		failures.append(label)
