extends RefCounted
## W21-18 (AV-NA3): the Nature items' cues, as foundry_glyph draws Foundry's. The item's
## own icon sits in the middle; a small motif above it shows the resolver's or the lane's
## count or fact (never the animation's), and the caption below names the payment, cost or
## fact. A cost, or a count that paid nothing yet, is drawn in cold steel. Reduced Motion
## draws the finished motif still.
const Foundry = preload("res://src/presentation/foundry_glyph.gd") # its caption, sizes and font
const Nature = preload("res://src/presentation/nature_events.gd")
const HONEY := Color("ffc14a")
const LEAF := Color("8fd05a")
const BLOOM := Color("f7a8bd")
const APPLE := Color("ee5a44")
const COPPER := Color("e79a5b")
const SNOW := Color("d7e6ee")
const WIDTH := Foundry.WIDTH

static func draw_cue(view: Control, c: Vector2, t: float, green: Color) -> bool:
	var id: String = view.style.item_id
	if id not in Nature.IDS and id not in Nature.PHYSICAL and id not in Nature.ELSEWHERE: return false
	var d: Dictionary = view.details
	var cold: bool = d.get("lost", false) or d.get("zero", false)
	var ink := Foundry.COLD if cold else green
	if view.identity: view.draw_texture_rect(view.identity, Rect2(c - Vector2(17, 23), Vector2(34, 34)), false)
	var grow := 1.0 if view.still else clampf(t * 2.2, 0, 1)
	var count := int(d.get("count", 0))
	var top := c + Vector2(0, -26) # the motif stays inside the 64px box
	match id:
		"ball.hive", "pin.honeycomb", "charm.busy_bees", "charm.queen_bee":
			# A bee for each honeyed pin; one alone for a pin's own payment.
			var bees := clampi(count, 1, 6)
			for j in bees: bee(view, top + Vector2((j - (bees - 1) * .5) * 10, 3 - 5 * grow + 2 * (j % 2)), ink if cold else HONEY)
			if id == "charm.queen_bee": _crown(view, top + Vector2(0, -8), HONEY)
		"pin_mod.honey_jar", "ball_mod.beeswax":
			for x in ([-7, 0, 7] if id == "ball_mod.beeswax" else [0]): _drop(view, top + Vector2(x, -4 + 6 * grow), ink if cold else HONEY)
		"consumable.smoker":
			for x in [-10, 0, 10]: Foundry._steam(view, top + Vector2(x, 6), SNOW, grow)
		"ball.heartwood":
			# A ring for each year on its card.
			for j in mini(maxi(count, 1), 10):
				if j < ceili(count * grow): view.draw_arc(top, 1.5 + j * .85, 0, TAU, 14, ink, .8, true)
		"ball.acorn":
			var at := top + Vector2(0, -4 * (1 - grow))
			view.draw_arc(at + Vector2(0, -1), 6, PI, TAU, 10, ink, 3, true)
			view.draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 1), at + Vector2(5, 1), at + Vector2(0, 9)]), COPPER)
		"ball.homing":
			view.draw_arc(top + Vector2(0, 2), 7, -PI * .1, -PI * .1 - PI * 1.3 * grow, 12, ink, 2, true)
			view.draw_colored_polygon(PackedVector2Array([top + Vector2(-9, 0), top + Vector2(-1, 2), top + Vector2(-7, 8)]), Color(ink, grow))
		"ball_mod.moss_wrap":
			# A level line through the thorns.
			view.draw_line(top + Vector2(-13, 0), top + Vector2(-13 + 26 * grow, 0), ink, 2, true)
			for x in [-6, 2, 10]: view.draw_line(top + Vector2(x, 7), top + Vector2(x - 3, 2), Color(ink, .5), 1.5, true)
		"ball_mod.harvest_edge":
			view.draw_arc(top + Vector2(0, 8), 13, PI + .3, PI + .3 + (PI - .6) * grow, 12, COPPER, 3, true)
		"pin.goose":
			# Two webbed feet, one before the other.
			for j in 2:
				var at := top + Vector2(-6 + 11 * j, 4 - 5 * j)
				if j < ceili(2 * grow):
					for a in [-2.2, -1.57, -.94]: view.draw_line(at + Vector2(0, 3), at + Vector2(0, 3) + Vector2.from_angle(a) * 6, COPPER, 1.5, true)
		"pin.mushroom", "charm.wildwood", "consumable.replant":
			sprout(view, top + Vector2(0, 7), ink, grow)
		"charm.second_crop", "charm.compost":
			var shoots := clampi(d.get("positions", []).size(), 1, 5)
			for j in shoots: sprout(view, top + Vector2((j - (shoots - 1) * .5) * 11, 7), ink, grow)
		"pin.orchard", "pin_mod.evergreen", "charm.almanac", "consumable.leap_year":
			_season(view, top, String(d.get("season", "autumn")), grow)
		"pin.clover":
			_clover(view, top, ink, 4 if d.get("lucky", false) else 3, grow)
		"pin.cicada":
			# Four marks, one for each fall counted.
			for j in 4: view.draw_rect(Rect2(top + Vector2(-13 + j * 7, -1), Vector2(5, 5)), ink, j < (4 if not cold else count))
		"pin_mod.graft":
			view.draw_line(top + Vector2(-9, 6), top + Vector2(0, 0), COPPER, 2, true)
			view.draw_line(top + Vector2(9, 6), top + Vector2(0, 0), ink, 2, true)
			view.draw_line(top, top + Vector2(0, -6 * grow), ink, 2, true)
		"pin_mod.ivy":
			for j in mini(count, 10):
				if j < ceili(count * grow): view.draw_circle(top + Vector2(-13 + j * 3, 5 - j * 1.1 + 2 * (j % 2)), 1.8, ink)
		"charm.winter_store":
			view.draw_rect(Rect2(top + Vector2(-7, -5), Vector2(14, 13)), SNOW, false, 1.5)
			view.draw_rect(Rect2(top + Vector2(-5, 6 - 9 * grow), Vector2(10, 9 * grow)), COPPER)
		"charm.food_chain":
			# A ring for each pin another pin toppled, each a little larger.
			var links: int = mini(d.get("positions", []).size(), 8)
			for j in links: view.draw_circle(top + Vector2((j - (links - 1) * .5) * 7, 2), 1.4 + j * .28, Color(ink, 1.0 if j < ceili(links * grow) else .3))
		"charm.late_bloomer":
			var open: float = clampf(count / 4.0, 0, 1) if d.has("grown") else 1.0
			for j in 5: view.draw_circle(top + Vector2(0, 1) + Vector2.from_angle(-PI * .5 + TAU * j / 5.0) * 5 * open * grow, 3, BLOOM)
			view.draw_circle(top + Vector2(0, 1), 2.4, HONEY)
		"consumable.tanglevine":
			var line := PackedVector2Array()
			for j in 9: line.append(top + Vector2(-14 + 28 * j / 8.0, 6 * sin(PI * j / 8.0) * (1.0 if d.has("kind") else 1.0 - grow)))
			view.draw_polyline(line, ink, 2, true)
			for x in [-14, 14]: view.draw_circle(top + Vector2(x, 0), 2.5, ink)
		"shop_upgrade.greenhouse":
			view.draw_polyline(PackedVector2Array([top + Vector2(-10, 8), top + Vector2(-10, 0), top + Vector2(0, -6), top + Vector2(10, 0), top + Vector2(10, 8), top + Vector2(-10, 8)]), SNOW, 1.5, true)
			sprout(view, top + Vector2(0, 8), ink, grow * .8)
	var text := caption(d)
	for edge in [true, false]:
		if edge: view.draw_string_outline(Foundry.FONT, c + Vector2(-WIDTH * .5, 27), text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, Foundry.size_for(text), 4, Foundry.EDGE)
		else: view.draw_string(Foundry.FONT, c + Vector2(-WIDTH * .5, 27), text, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, Foundry.size_for(text), ink)
	return true

## The cue's words: a played card's by its kind, else as Foundry's.
static func caption(d: Dictionary) -> String:
	match String(d.get("kind", "")) if not d.has("caption") else "":
		"replant": return "PIN %d" % int(d.get("position", 0))
		"turn_season": return String(d.get("season", "")).to_upper()
		"tangle": return "%d TO %d" % [int(d.spots[0]), int(d.spots[1])]
	return Foundry.caption(d)

## A bee: a striped body and two wings. Drawn on the lane too, at `size`.
static func bee(view: CanvasItem, at: Vector2, ink: Color, size: float = 1.0) -> void:
	for side in [-1, 1]: view.draw_circle(at + Vector2(side * 1.8, -3) * size, 2.2 * size, Color(1, 1, 1, .75))
	view.draw_circle(at, 3.2 * size, Foundry.EDGE)
	view.draw_circle(at, 2.5 * size, ink)
	view.draw_line(at + Vector2(0, -2.4) * size, at + Vector2(0, 2.4) * size, Foundry.EDGE, 1.2 * size)

static func sprout(view: CanvasItem, foot: Vector2, ink: Color, grow: float) -> void:
	var tip := foot + Vector2(0, -11 * grow)
	view.draw_line(foot, tip, ink, 2, true)
	for side in [-1, 1]: view.draw_colored_polygon(PackedVector2Array([tip + Vector2(0, 3), tip + Vector2(side * 3, -2) * grow, tip + Vector2(side * 7, -3) * grow, tip + Vector2(side * 4, 2) * grow]) if grow > .05 else PackedVector2Array([tip, tip + Vector2(side, 0), tip + Vector2(0, 1)]), ink)

static func _drop(view: Control, at: Vector2, ink: Color) -> void:
	view.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(3.4, 1), at + Vector2(-3.4, 1)]), ink)
	view.draw_circle(at + Vector2(0, 2), 3.6, ink)

static func _crown(view: Control, at: Vector2, ink: Color) -> void:
	view.draw_polyline(PackedVector2Array([at + Vector2(-6, 3), at + Vector2(-6, -2), at + Vector2(-3, 1), at + Vector2(0, -3), at + Vector2(3, 1), at + Vector2(6, -2), at + Vector2(6, 3), at + Vector2(-6, 3)]), ink, 1.5, true)

## The season it paid in: blossom, a leaf, an apple or a snowflake.
static func _season(view: Control, at: Vector2, season: String, grow: float) -> void:
	match season:
		"spring":
			for j in 5: view.draw_circle(at + Vector2.from_angle(-PI * .5 + TAU * j / 5.0) * 4.5 * grow, 3, BLOOM)
			view.draw_circle(at, 2.2, HONEY)
		"summer":
			view.draw_circle(at, 3 + 2 * grow, HONEY)
			for j in 8: view.draw_line(at + Vector2.from_angle(TAU * j / 8.0) * 6, at + Vector2.from_angle(TAU * j / 8.0) * (6 + 3 * grow), HONEY, 1.5, true)
		"winter":
			for j in 3: view.draw_line(at - Vector2.from_angle(PI * j / 3.0) * 8 * grow, at + Vector2.from_angle(PI * j / 3.0) * 8 * grow, SNOW, 1.8, true)
		_:
			view.draw_circle(at + Vector2(0, 2), 3 + 3 * grow, APPLE)
			view.draw_line(at + Vector2(0, -3), at + Vector2(1, -7), COPPER, 1.5, true)
			view.draw_line(at + Vector2(1, -5), at + Vector2(6, -7), LEAF, 2, true)

## Three leaves, and a fourth that opens on a lucky fall.
static func _clover(view: Control, at: Vector2, ink: Color, leaves: int, grow: float) -> void:
	for j in leaves:
		var size := 3.4 * (grow if j == 3 else 1.0)
		var a := -PI * .5 + (TAU * j / 4.0 if leaves == 4 else TAU * j / 3.0)
		view.draw_circle(at + Vector2.from_angle(a) * 4.5, size, HONEY if j == 3 else ink)
