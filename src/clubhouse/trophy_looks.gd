extends RefCounted
## CASE-LOOK (owner, 2026-12-25: "There's really no significant difference" between the
## Trophies page before and after the trophy case is won): how its two looks are drawn.
## - Before the case: bare, dusty, slightly crooked boards on brackets against an old wall.
## - After it: a walnut cabinet with a crowned top and brass corners; each shelf a boarded
##   box with depth, a lamp over every piece, bright over the ones won; glass in front.
## Everything is code-drawn, with fixed seeds, so it never changes between two draws.
## clubhouse.gd lays the page out and calls these from its nodes' draw signals.

const WOOD := Color("5e3a20")
const WOOD_EDGE := Color("2c1a0e")
const GOLD := Color("d9b25f")
const DIM_GOLD := Color("8f6e35")
const PALE := Color("fbe6ab")
const BULB := Color("fffbe6")
const BACK := Color("0c2629")
const HEADROOM := 26.0 # over each lit row, for its lamps
const TOP_HEIGHT := 92.0 # the cabinet's crowned top

static func panel(fill: Color, edge: Color, width: int, radius: int, side: float, top: float, bottom: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = side
	style.content_margin_right = side
	style.content_margin_top = top
	style.content_margin_bottom = bottom
	return style

static func bare(side: float, top: float, bottom: float) -> StyleBoxEmpty:
	var style := StyleBoxEmpty.new()
	style.content_margin_left = side
	style.content_margin_right = side
	style.content_margin_top = top
	style.content_margin_bottom = bottom
	return style

static func frame_style(cased: bool) -> StyleBox:
	if not cased: return bare(10, 10, 10)
	var style := panel(WOOD, WOOD_EDGE, 2, 4, 16, 16, 26)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 14
	style.shadow_offset = Vector2(0, 5)
	return style

static func back_style(cased: bool) -> StyleBox:
	return panel(BACK, GOLD, 2, 2, 10, 14, 8) if cased else bare(12, 14, 6)

## The plate over the page: gold on the cabinet, a rough board (drawn) before it.
static func sign_style(cased: bool) -> StyleBox:
	if not cased: return bare(30, 5, 7)
	var style := panel(Color("e0b65c"), PALE, 2, 5, 24, 4, 6)
	style.shadow_color = Color(1.0, 0.82, 0.45, 0.45)
	style.shadow_size = 12
	return style

static func heading_style(cased: bool) -> StyleBox:
	return panel(Color("c79c4c"), PALE, 1, 3, 10, 1, 2) if cased else bare(2, 1, 2)

## A piece's nameplate: brass in the cabinet (dark until won), a paper label before it.
static func plate_style(earned: bool, cased: bool) -> StyleBox:
	if not cased: return panel(Color("8f8369"), Color("6d634e"), 1, 0, 8, 2, 3)
	return panel(Color("e0b65c"), PALE, 1, 3, 8, 2, 3) if earned else panel(Color("10302f"), Color("7d6a3e"), 1, 3, 8, 2, 3)

static func plate_ink(earned: bool, cased: bool) -> Color:
	if not cased: return Color("1f1a12")
	return Color("24180e") if earned else Color("b9c4bd")

## A piece's art: won ones are lit in the cabinet and a little dull before it; the rest
## are silhouettes.
static func art_tint(earned: bool, cased: bool) -> Color:
	if earned: return Color(1.12, 1.10, 1.05) if cased else Color(0.80, 0.78, 0.74)
	return Color(0.0, 0.05, 0.06, 0.72) if cased else Color(0.0, 0.01, 0.015, 0.92)

## The same in the cabinet while its lamps are still off (the install).
static func unlit_tint(earned: bool) -> Color:
	return Color(0.42, 0.44, 0.48) if earned else Color(0.0, 0.03, 0.04, 0.80)

# ---- Before the case

## Patches of old brick showing through the wall behind the shelves.
static func draw_wall(wall: Control) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 11
	var brick := Vector2(46, 18)
	var laid := {}
	for patch in int(wall.size.x * wall.size.y / 75000.0):
		var cell := Vector2i(random.randi_range(0, int(wall.size.x / brick.x)), random.randi_range(0, int(wall.size.y / brick.y)))
		for i in random.randi_range(7, 14):
			var at := cell + Vector2i(random.randi_range(-1, 2), random.randi_range(-2, 2))
			if laid.has(at): continue
			laid[at] = true
			var corner := Vector2(at.x * brick.x + (brick.x * 0.5 if at.y % 2 else 0.0), at.y * brick.y)
			if corner.x < 0 or corner.y < 40 or corner.x + brick.x > wall.size.x or corner.y + brick.y > wall.size.y: continue
			wall.draw_rect(Rect2(corner + Vector2(1, 1), brick - Vector2(3, 3)), Color(0.42, 0.30, 0.25, random.randf_range(0.10, 0.15)))

## A weathered board: a worn top edge, grain and chipped ends.
static func draw_board(on: CanvasItem, area: Rect2, seed_value: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	on.draw_rect(area, Color("4c443b"))
	on.draw_rect(Rect2(area.position, Vector2(area.size.x, 2)), Color("7d7263"))
	on.draw_rect(Rect2(area.position + Vector2(0, area.size.y - 2), Vector2(area.size.x, 2)), Color("2b2621"))
	# A sign's words sit on its board, so it has less grain than a shelf.
	for i in int(area.size.x * area.size.y / (260.0 if area.size.y < 20.0 else 900.0)):
		var from := Vector2(random.randf_range(4, area.size.x - 30), random.randf_range(3, area.size.y - 4))
		on.draw_rect(Rect2(area.position + from, Vector2(random.randf_range(8, 26), 1)), Color("38312a"))
	for i in 5:
		on.draw_rect(Rect2(area.position + Vector2(0.0 if i % 2 else area.size.x - 3, random.randf_range(0, area.size.y - 3)), Vector2(3, 3)), Color("131d22"))

static func draw_web(on: CanvasItem, corner: Vector2, toward: Vector2, reach: float) -> void:
	var thread := Color(0.78, 0.80, 0.78, 0.30)
	var rays: Array[Vector2] = []
	for i in 5:
		rays.append(Vector2.from_angle(PI / 2 * i / 4.0) * toward)
		on.draw_line(corner, corner + rays[i] * reach * (1.0 if i % 2 == 0 else 0.86), thread, 1.0, true)
	for ring in [0.3, 0.52, 0.76]:
		for i in 4:
			var a: Vector2 = rays[i] * reach * ring
			var b: Vector2 = rays[i + 1] * reach * ring
			var sag := (a + b) * 0.43
			on.draw_line(corner + a, corner + sag, thread, 1.0, true)
			on.draw_line(corner + sag, corner + b, thread, 1.0, true)

## One bare shelf under a row's art (`top` is the art's foot): iron brackets, a slightly
## crooked board, dust along it, and a cobweb on some. The install (case_install.gd)
## draws the parts one by one, to blow the dust off and let the board fall.
static func draw_rough_shelf(tier: Control, top: float, number: int) -> void:
	var width := tier.size.x
	draw_brackets(tier, top, number, width)
	tier.draw_set_transform(Vector2(width / 2, top), tilt(number))
	draw_loose_board(tier, number, width)
	draw_dust(tier, number, width)
	tier.draw_set_transform(Vector2.ZERO)
	for web in webs(top, number, width): draw_web(tier, web[0], web[1], web[2])

static func tilt(number: int) -> float:
	return [0.004, -0.005, 0.0, 0.003, -0.003][number % 5]

## The board's two ends, and the random numbers after them (its dust's).
static func _ends(number: int, width: float) -> Array:
	var random := RandomNumberGenerator.new()
	random.seed = 100 + number
	var left := -8.0 + random.randf_range(0, 5)
	return [left, width + 8.0 - random.randf_range(0, 5), random]

static func draw_brackets(on: CanvasItem, top: float, number: int, width: float) -> void:
	var ends := _ends(number, width)
	for x in [ends[0] + 5, ends[1] - 9]:
		on.draw_rect(Rect2(x, top + 10, 4, 30), Color("3b4346"))
		on.draw_rect(Rect2(x, top + 10, 1, 30), Color("5b6467"))
		on.draw_rect(Rect2(x + 1, top + 33, 2, 2), Color("8a6f57"))

## The board, and the dust on it, both around the middle of its top edge.
static func draw_loose_board(on: CanvasItem, number: int, width: float) -> void:
	var ends := _ends(number, width)
	var span: float = ends[1] - ends[0]
	on.draw_rect(Rect2(ends[0] + 4 - width / 2, 13, span - 8, 5), Color(0, 0, 0, 0.28))
	draw_board(on, Rect2(ends[0] - width / 2, 0, span, 13), 200 + number)

static func draw_dust(on: CanvasItem, number: int, width: float) -> void:
	var ends := _ends(number, width)
	var random: RandomNumberGenerator = ends[2]
	for i in int(width / 4.0):
		var x := random.randf_range(ends[0] + 2, ends[1] - 4)
		var drift := 0.5 + 0.5 * sin(x * 0.031 + number * 1.7)
		on.draw_rect(Rect2(Vector2(x - width / 2, -1.0 - drift * 1.5), Vector2(random.randf_range(2, 7), 2.0 + drift)), Color(0.72, 0.68, 0.60, 0.22 + 0.30 * drift))

## A shelf's cobwebs: [corner, the way it opens, reach].
static func webs(top: float, number: int, width: float) -> Array:
	var ends := _ends(number, width)
	var out: Array = []
	if number % 3 == 1: out.append([Vector2(ends[0] + 9, top + 13), Vector2(1, 1), 20.0])
	if number % 3 == 2: out.append([Vector2(ends[1] - 9, top - 1), Vector2(-1, -1), 46.0])
	if number % 4 == 3: out.append([Vector2(ends[1] - 9, top + 13), Vector2(-1, 1), 20.0])
	return out

# ---- The cabinet

static func _draw_grain(on: Control, area: Rect2, seed_value: int, upright: bool) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	for i in int(area.size.x * area.size.y / 200.0):
		var from := area.position + Vector2(random.randf() * area.size.x, random.randf() * area.size.y)
		var length := random.randf_range(14, 44)
		var streak := Vector2(1, minf(length, area.end.y - from.y)) if upright else Vector2(minf(length, area.end.x - from.x), 1)
		on.draw_rect(Rect2(from, streak), Color("7b4f2e") if i % 2 else Color("462a16"))

## The frame's grain, its lit edge and its brass corners.
static func draw_cabinet(frame: Control) -> void:
	var s := frame.size
	_draw_grain(frame, Rect2(3, 3, 12, s.y - 6), 1, true)
	_draw_grain(frame, Rect2(s.x - 15, 3, 12, s.y - 6), 2, true)
	_draw_grain(frame, Rect2(3, s.y - 23, s.x - 6, 20), 3, false)
	frame.draw_rect(Rect2(2, 2, 2, s.y - 4), Color("9a683f"))
	for x in [3.0, s.x - 25.0]:
		for y in [3.0, s.y - 35.0]:
			var inward: float = 0.0 if x < 10.0 else 11.0
			frame.draw_rect(Rect2(x + inward, y, 11, 32), GOLD)
			frame.draw_rect(Rect2(x, y if y < 10.0 else y + 21, 22, 11), GOLD)
			frame.draw_rect(Rect2(x + inward, y, 11, 2), PALE)
			frame.draw_circle(Vector2(x + inward + 5.5, y + (5.5 if y < 10.0 else 26.5)), 2.0, Color("6b4a1e"))

## The cabinet's top: an arch over the plate, gold along its edge, a small crown.
static func draw_top(top: Control) -> void:
	var w := top.size.x
	var middle := w / 2
	var base := TOP_HEIGHT
	var outline := PackedVector2Array([Vector2(6, base), Vector2(6, 70), Vector2(middle - 150, 52)])
	for i in 13:
		var angle := PI - PI * i / 12.0
		outline.append(Vector2(middle + cos(angle) * 132, 52 - sin(angle) * 34))
	outline.append_array([Vector2(middle + 150, 52), Vector2(w - 6, 70), Vector2(w - 6, base)])
	top.draw_colored_polygon(outline, WOOD)
	_draw_grain(top, Rect2(12, 74, w - 24, 16), 7, false)
	var edge := outline.slice(1, outline.size() - 1)
	top.draw_polyline(edge, WOOD_EDGE, 7.0, true)
	top.draw_polyline(edge, GOLD, 4.0, true)
	var shine := PackedVector2Array()
	for point in edge: shine.append(point - Vector2(0, 1.2))
	top.draw_polyline(shine, PALE, 1.0, true)
	top.draw_rect(Rect2(0, base - 8, w, 8), Color("7a4c2a"))
	top.draw_rect(Rect2(0, base - 8, w, 2), GOLD)
	var c := Vector2(middle, 32)
	top.draw_colored_polygon(PackedVector2Array([c + Vector2(-13, 7), c + Vector2(-15, -7), c + Vector2(-7, 0), c + Vector2(0, -11),
		c + Vector2(7, 0), c + Vector2(15, -7), c + Vector2(13, 7)]), Color("f0cb74"))
	for tip in [Vector2(-15, -8), Vector2(0, -12), Vector2(15, -8)]: top.draw_circle(c + tip, 2.4, PALE)

## The case's own shade along its two sides.
static func draw_back(back: Control) -> void:
	for side in [[2.0, 18.0], [back.size.x - 2.0, back.size.x - 18.0]]:
		back.draw_polygon(PackedVector2Array([Vector2(side[0], 2), Vector2(side[1], 2), Vector2(side[1], back.size.y - 2), Vector2(side[0], back.size.y - 2)]),
			PackedColorArray([Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.4)]))

## One shelf's inside (owner, 2026-12-25: "a little darker and give it some subtle lines
## to look like a shelf with a little depth"): a boarded back set in from the front, two
## side walls, a floor and a shaded ceiling.
static func _draw_bay(tier: Control, front: Rect2) -> void:
	var back := Rect2(front.position + Vector2(17, 9), front.size - Vector2(34, 23))
	var corners := func(r: Rect2) -> Array: return [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	var f: Array = corners.call(front)
	var b: Array = corners.call(back)
	var high := Color("0c2a2e")
	var low := Color("123a3d")
	tier.draw_polygon(PackedVector2Array(b), PackedColorArray([high, high, low, low]))
	var boards := maxi(int(back.size.x / 34.0), 1)
	for i in range(1, boards):
		var x := roundf(back.position.x + back.size.x * i / boards)
		tier.draw_rect(Rect2(x, back.position.y, 1, back.size.y), Color(0, 0, 0, 0.34))
		tier.draw_rect(Rect2(x + 1, back.position.y, 1, back.size.y), Color(0.55, 0.85, 0.82, 0.075))
	for side in [[f[0], b[0], b[3], f[3]], [f[1], b[1], b[2], f[2]]]:
		tier.draw_polygon(PackedVector2Array(side), PackedColorArray([Color("0f3033"), Color("081d20"), Color("0a2427"), Color("143c3f")]))
	tier.draw_colored_polygon(PackedVector2Array([f[0], f[1], b[1], b[0]]), Color("061719"))
	tier.draw_polygon(PackedVector2Array([b[3], b[2], f[2], f[3]]), PackedColorArray([Color("143f42"), Color("143f42"), Color("1f5755"), Color("1f5755")]))
	for line in [[b[0], b[3]], [b[1], b[2]], [b[3], b[2]], [b[3], f[3]], [b[2], f[2]]]:
		tier.draw_line(line[0], line[1], Color(0.62, 0.90, 0.86, 0.20), 1.0)
	tier.draw_polygon(PackedVector2Array([b[0], b[1], b[1] + Vector2(0, 24), b[0] + Vector2(0, 24)]),
		PackedColorArray([Color(0, 0, 0, 0.4), Color(0, 0, 0, 0.4), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))

## One shelf of the cabinet: its inside, a rail of lamps (`spots`: [x, won, power: 1 lit,
## 0 not switched on yet]), the light each throws, and the polished board the pieces of side `side` stand on.
static func draw_lit_shelf(tier: Control, side: float, spots: Array, number: int) -> void:
	var top := HEADROOM + side
	var width := tier.size.x
	_draw_bay(tier, Rect2(-8, 3, width + 16, top - 3))
	tier.draw_rect(Rect2(-8, 1, width + 16, 3), DIM_GOLD)
	tier.draw_rect(Rect2(-8, 1, width + 16, 1), GOLD)
	for spot in spots:
		var x: float = spot[0]
		var power: float = spot[2]
		var strength := (1.0 if spot[1] else 0.30) * power
		var near := Color(1, 0.88, 0.60, 0.17 * strength)
		var far := Color(1, 0.80, 0.48, 0.055 * strength)
		for i in 5:
			var a := 7.0 + i * 2.0
			var b := side * (0.24 + i * 0.075)
			tier.draw_polygon(PackedVector2Array([Vector2(x - a, 14), Vector2(x + a, 14), Vector2(x + b, top), Vector2(x - b, top)]),
				PackedColorArray([near, near, far, far]))
		if spot[1]:
			for i in 6: tier.draw_circle(Vector2(x, HEADROOM + side * 0.52), side * (0.50 - i * 0.07), Color(1, 0.86, 0.55, 0.045 * power))
	tier.draw_rect(Rect2(-10, top, width + 20, 3), PALE.darkened(0.12))
	tier.draw_rect(Rect2(-10, top + 3, width + 20, 9), Color("7a4a27"))
	_draw_grain(tier, Rect2(-10, top + 4, width + 20, 7), 300 + number, false)
	tier.draw_rect(Rect2(-10, top + 12, width + 20, 2), Color("a37a38"))
	tier.draw_polygon(PackedVector2Array([Vector2(-10, top + 14), Vector2(width + 10, top + 14), Vector2(width + 10, top + 24), Vector2(-10, top + 24)]),
		PackedColorArray([Color(0, 0, 0, 0.45), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), Color(0, 0, 0, 0)]))
	for spot in spots:
		var x: float = spot[0]
		var won: bool = spot[1]
		var power: float = spot[2]
		if won and power > 0.0:
			tier.draw_rect(Rect2(x - side * 0.42, top, side * 0.84, 3), Color(BULB, power))
			for i in 3: # the pool of light on the shelf's floor
				var half := side * (0.46 - i * 0.07)
				var inner := side * (0.40 - i * 0.07)
				tier.draw_colored_polygon(PackedVector2Array([Vector2(x - half, top), Vector2(x - inner, top - 13), Vector2(x + inner, top - 13), Vector2(x + half, top)]),
					Color(1, 0.88, 0.60, 0.10 * power))
		tier.draw_rect(Rect2(x - 2, 3, 4, 5), DIM_GOLD)
		tier.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, 7), Vector2(x + 6, 7), Vector2(x + 12, 15), Vector2(x - 12, 15)]), DIM_GOLD.lerp(GOLD, power) if won else DIM_GOLD)
		tier.draw_rect(Rect2(x - 9, 15, 18, 3), Color("4a3a20").lerp(BULB if won else Color("c9a765"), power))
		if won and power > 0.0:
			for i in 4: tier.draw_circle(Vector2(x, 17), 6.0 + i * 5, Color(1, 0.9, 0.6, 0.10 * power))

## The glass over the shelves: wide and thin shines all the way down, a bright edge and
## one glint. `glass` fills the back inside its margins, so it is drawn out to the brass.
static func draw_glass(glass: Control) -> void:
	if glass.size.x <= 0.0: return
	var s := glass.size + Vector2(20, 22)
	glass.draw_set_transform(Vector2(-10, -14))
	var pane := PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), s, Vector2(0, s.y)])
	var rise := s.x * 0.9
	var y := 160.0
	while y - rise < s.y:
		for shine in [[0.0, 62.0, 0.075], [84.0, 14.0, 0.11], [330.0, 30.0, 0.055]]:
			var from: float = y + shine[0]
			var band := PackedVector2Array([Vector2(0, from), Vector2(s.x, from - rise), Vector2(s.x, from - rise + shine[1]), Vector2(0, from + shine[1])])
			for piece in Geometry2D.intersect_polygons(band, pane):
				glass.draw_colored_polygon(piece, Color(0.92, 1, 1, shine[2]))
		y += 720.0
	glass.draw_rect(Rect2(Vector2(4, 4), s - Vector2(8, 8)), Color(0.88, 1.0, 1.0, 0.35), false, 1.5)
	var glint := Vector2(s.x - 6, 74)
	for arm in [Vector2(9, 0), Vector2(0, 9)]: glass.draw_line(glint - arm, glint + arm, Color(1, 1, 1, 0.8), 1.5)
	glass.draw_set_transform(Vector2.ZERO)
