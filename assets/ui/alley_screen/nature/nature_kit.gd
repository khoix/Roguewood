extends RefCounted
## W21-14 (Claude, 2026-12-25): the Nature League's alley-screen kit. A clearing in the
## wood that has grown through the old alley, in pixel art: a dusky wall of trunks with
## slanting light, a ragged canopy overhead, a mossy floor, something small always drifting
## in the air, and a bark frame with a sprig at each corner. It comes in four seasons, each
## with its own light, leaves and drift (petals, fireflies, falling leaves, snow). The
## letters and glows follow the Foundry kit's ways (assets/ui/alley_screen/foundry/
## foundry_kit.gd) in the wood's colours.
const INK := Color("0a0d09")
const BARK := Color("5b4028")
const BARK_DARK := Color("35251a")
const BARK_LIGHT := Color("8a6540")
const MOSS := Color("5c8a3a")
const LEAF := Color("79b04a")
const LEAF_DARK := Color("3f6b30")
const GOLD := Color("f2c14e")
const HONEY := Color("f0a020")
const HONEY_LIGHT := Color("ffd87a")
const SNOW := Color("eaf3fa")
const SNOW_SHADE := Color("b4cbdd")
const PETAL := Color("f7b9cf")
const WHITE := Color("f7f3e8")
const RED := Color("cf4a35")
const CREAM := Color("f0ead8")
const PIN := Color("f3ecd9")
const STONE := Color("8d9088")
const WATER := Color("3f86a6")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")
## Each season's wall (top, foot), far and near trunks, canopy (two greens), floor (two),
## slanting light and what drifts.
const SEASONS := {
	"spring": {"top": Color("14302b"), "foot": Color("2f5a45"), "far": Color("1f4238"), "near": Color("10221c"), "canopy": Color("2f6b3c"), "canopy_lit": Color("6fae4e"),
		"floor": Color("27472a"), "floor_lit": Color("4c7a38"), "light": Color("d6f0a0"), "drift": Color("f7b9cf")},
	"summer": {"top": Color("1c2f1b"), "foot": Color("4c5c26"), "far": Color("2c4221"), "near": Color("131f10"), "canopy": Color("2d5a26"), "canopy_lit": Color("5f9436"),
		"floor": Color("2d4420"), "floor_lit": Color("5b7a2e"), "light": Color("ffe58a"), "drift": Color("fff0a0")},
	"autumn": {"top": Color("2b1a14"), "foot": Color("6b3b1c"), "far": Color("4a2a18"), "near": Color("1e120d"), "canopy": Color("9a4720"), "canopy_lit": Color("dd8a30"),
		"floor": Color("40301c"), "floor_lit": Color("7a4c22"), "light": Color("ffc060"), "drift": Color("e8792c")},
	"winter": {"top": Color("182438"), "foot": Color("43597a"), "far": Color("2c3f5a"), "near": Color("121b2a"), "canopy": Color("6f88a0"), "canopy_lit": Color("dfeaf3"),
		"floor": Color("3f5470"), "floor_lit": Color("8fa8c0"), "light": Color("cfe6ff"), "drift": Color("ffffff")},
}

static func rect(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(roundf(x), roundf(y), w, h), color)

## A steady scatter in 0..1 for the k-th of anything.
static func noise(k: float, salt: float = 0.0) -> float:
	return fposmod(sin(k * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

## The clearing in `season`. `scroll` moves only what drifts. `canopy` false keeps the
## leaves above a thin line, where a rival's name runs.
static func stage(c: CanvasItem, scroll: float, season: String = "summer", canopy: bool = true) -> void:
	var s: Dictionary = SEASONS.get(season, SEASONS.summer)
	rect(c, 0, 0, 252, 90, INK)
	for row in 14: # the wall of the wood, lighter toward the floor
		rect(c, 3, 6 + row * 4, 246, 4, Color(s.top).lerp(s.foot, row / 13.0))
	for k in 9: # the far trunks
		var x := 10.0 + k * 27.0 + noise(k) * 10.0
		rect(c, x, 8, 3 + noise(k, 2.0) * 3.0, 53, s.far)
	for k in 3: # light slanting through
		var x := 64.0 + k * 62.0
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, 8), Vector2(x + 10, 8), Vector2(x - 14, 61), Vector2(x - 34, 61)]), Color(s.light, 0.07))
	for x: float in [6.0, 150.0, 239.0]: # the near trunks
		rect(c, x, 8, 7, 54, s.near)
		rect(c, x - 2, 58, 11, 4, s.near)
		rect(c, x + 1, 14, 1, 40, Color(s.far, 0.9))
	rect(c, 3, 61, 246, 26, s.floor)
	rect(c, 3, 61, 246, 1, s.floor_lit)
	for k in 46: # moss and tufts
		var p := Vector2(6 + noise(k, 5.0) * 238.0, 63 + noise(k, 6.0) * 20.0)
		rect(c, p.x, p.y, 2 + k % 3, 1, Color(s.floor_lit, 0.55))
		if k % 5 == 0: rect(c, p.x + 1, p.y - 1, 1, 1, s.floor_lit)
	for x in range(6, 247, 5): # the canopy's ragged edge
		var deep := (6.0 + noise(x, 3.0) * 7.0) if canopy else 2.0 + noise(x, 3.0) * 2.0
		c.draw_circle(Vector2(x, 7), deep, s.canopy)
	for x in range(8, 247, 9):
		var y := (8.0 + noise(x, 4.0) * 5.0) if canopy else 7.0
		rect(c, x, y, 3, 1, s.canopy_lit)
		rect(c, x + 1, y - 1, 2, 1, s.canopy_lit)
	drift(c, scroll, season, s.drift)
	frame(c, season)

## What the season sets adrift: petals and leaves on the wind, fireflies that wander and
## glow, snow falling straight.
static func drift(c: CanvasItem, scroll: float, season: String, color: Color) -> void:
	for i in 14:
		var p := Vector2(10 + noise(i, 7.0) * 230.0, 14 + noise(i, 8.0) * 66.0)
		match season:
			"summer":
				p += Vector2(sin(scroll * 1.3 + i * 2.0), cos(scroll * 1.7 + i * 1.4)) * 4.0
				if i % 2 == 0: glow(c, p, 4.0, color, 1.2)
				rect(c, p.x, p.y, 1, 1, Color(color, 0.9))
			"winter":
				p.y = 14 + fposmod(p.y - 14.0 + scroll * (8.0 + i % 3 * 3.0), 68.0)
				rect(c, p.x + sin(scroll + i) * 2.0, p.y, 1 + i % 2, 1 + i % 2, Color(color, 0.75))
			_:
				p = Vector2(10 + fposmod(p.x - 10.0 - scroll * 9.0, 230.0), 14 + fposmod(p.y - 14.0 + scroll * 7.0, 66.0))
				rect(c, p.x, p.y, 2, 1, Color(color, 0.8))
				if i % 3 == 0: rect(c, p.x + 1, p.y + 1, 1, 1, Color(color, 0.6))

## The bark frame, a sprig at each corner; drawn again over the scene, so things that enter
## from off the card pass behind it.
static func frame(c: CanvasItem, season: String = "summer") -> void:
	var s: Dictionary = SEASONS.get(season, SEASONS.summer)
	for r: Rect2 in [Rect2(0, 0, 252, 3), Rect2(0, 87, 252, 3), Rect2(0, 0, 3, 90), Rect2(249, 0, 3, 90)]:
		c.draw_rect(r, INK)
	c.draw_rect(Rect2(3, 3, 246, 84), BARK, false, 2.0)
	c.draw_rect(Rect2(5, 5, 242, 80), BARK_DARK, false, 1.0)
	for x in range(14, 240, 11): # the grain
		rect(c, x, 2, 4, 1, BARK_LIGHT)
		rect(c, x + 5, 87, 4, 1, BARK_LIGHT)
	for y in range(12, 80, 10):
		rect(c, 2, y, 1, 3, BARK_LIGHT)
		rect(c, 249, y + 4, 1, 3, BARK_LIGHT)
	for corner in 4:
		var p := Vector2(4 if corner % 2 == 0 else 248, 4 if corner < 2 else 86)
		var into := Vector2(1 if corner % 2 == 0 else -1, 1 if corner < 2 else -1)
		leaf(c, p, Vector2(into.x, into.y * 0.25).angle(), s.canopy_lit, 1.3)
		leaf(c, p, Vector2(into.x * 0.25, into.y).angle(), s.canopy_lit, 1.3)
		leaf(c, p, into.angle(), s.canopy, 1.2)

## Words with a dark shadow; `lit` 0..1 fades them in.
static func word(c: CanvasItem, text: String, rect_: Rect2, font_size: int, color: Color, lit: float = 1.0) -> void:
	if lit <= 0.0: return
	var fs := font_size
	while fs > 8 and FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > rect_.size.x:
		fs -= 1
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(roundf(rect_.position.x + (rect_.size.x - width) * 0.5), roundf(rect_.position.y + FONT.get_ascent(fs)))
	for o: Vector2 in [Vector2(1, 1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		c.draw_string(FONT, p + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, 0.85 * lit))
	c.draw_string(FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(color, lit))

static func glow(c: CanvasItem, p: Vector2, radius: float, color: Color, strength: float = 1.0) -> void:
	for k in 3:
		c.draw_circle(p, radius * (1.0 - k * 0.28), Color(color, 0.08 * strength))

## A pin of the League: cream with two leaf-green rings, its foot at `p`, turned by `angle`.
static func pin(c: CanvasItem, p: Vector2, angle: float = 0.0, body: Color = PIN, alpha: float = 1.0) -> void:
	var shape := PackedVector2Array([Vector2(-2,-16),Vector2(2,-16),Vector2(4,-13),Vector2(3,-9),Vector2(5,-4),Vector2(5,1),Vector2(3,3),Vector2(-3,3),Vector2(-5,1),Vector2(-5,-4),Vector2(-3,-9),Vector2(-4,-13)])
	var t := Transform2D(angle, p.round())
	c.draw_colored_polygon(t * shape, Color(body, alpha))
	c.draw_polyline(t * (shape + PackedVector2Array([shape[0]])), Color(INK, 0.8 * alpha), 1.0)
	c.draw_line(t * Vector2(-3, -10), t * Vector2(3, -10), Color(MOSS, alpha), 1.0)
	c.draw_line(t * Vector2(-3, -12), t * Vector2(3, -12), Color(MOSS, alpha), 1.0)

## The ball: a turned burl of dark wood with its growth rings, speed lines behind.
static func ball(c: CanvasItem, p: Vector2, streak: Vector2 = Vector2.ZERO, spin: float = 0.0) -> void:
	if streak != Vector2.ZERO:
		for i in 3:
			var o := Vector2(0, (i - 1) * 4)
			c.draw_line(p + o - streak, p + o - streak * 0.3, Color(LEAF, 0.55 - i * 0.12), 1.0)
	c.draw_circle(p.round(), 7.0, BARK)
	var knot := p.round() + Vector2.from_angle(spin) * 1.5
	c.draw_arc(knot, 4.5, 0.0, TAU, 14, BARK_DARK, 1.0)
	c.draw_arc(knot, 2.0, 0.0, TAU, 8, BARK_LIGHT, 1.0)
	c.draw_arc(p.round(), 7.0, 0.0, TAU, 20, INK, 1.0)
	rect(c, p.x - 4, p.y - 4, 2, 2, Color(CREAM, 0.8))

## A leaf from its stem at `p`, pointing along `angle`.
static func leaf(c: CanvasItem, p: Vector2, angle: float, color: Color, size_: float = 1.0) -> void:
	if size_ < 0.15: return # too small to fill
	var t := Transform2D(angle, Vector2.ONE * size_, 0.0, p)
	c.draw_colored_polygon(t * PackedVector2Array([Vector2(0, 0), Vector2(2, -2), Vector2(5, -1.5), Vector2(7, 0), Vector2(5, 1.5), Vector2(2, 2)]), color)
	c.draw_line(t * Vector2(1, 0), t * Vector2(5, 0), color.darkened(0.3), 1.0)

## A flower on a stalk rising from `p`: `open` 0..1 grows the stalk, then the petals.
static func flower(c: CanvasItem, p: Vector2, open: float, petals: Color, tall: float = 12.0, wide: float = 3.0) -> void:
	if open <= 0.0: return
	var stalk := tall * minf(open * 1.6, 1.0)
	var head := p - Vector2(0, stalk)
	c.draw_line(p, head, LEAF_DARK, 1.0)
	if open > 0.35: leaf(c, p - Vector2(0, stalk * 0.4), -0.6, LEAF, 0.6)
	var bloom := clampf((open - 0.4) / 0.6, 0.0, 1.0)
	if bloom <= 0.0: return
	for k in 5:
		c.draw_circle(head + Vector2.from_angle(k * TAU / 5.0 - PI * 0.5) * wide * bloom, wide * 0.72 * bloom, petals)
	c.draw_circle(head, maxf(1.0, wide * 0.5 * bloom), GOLD)

## A toadstool with its foot at `p`, `grown` 0..1 up out of the moss.
static func toadstool(c: CanvasItem, p: Vector2, grown: float, size_: float = 1.0, cap: Color = RED) -> void:
	if grown <= 0.0: return
	var h := 13.0 * size_ * grown
	var w := 10.0 * size_ * (0.5 + 0.5 * grown)
	rect(c, p.x - 2.0 * size_, p.y - h, 4.0 * size_, h, CREAM)
	rect(c, p.x + 1.0 * size_, p.y - h, 1, h, Color("c9bfa3"))
	var dome := PackedVector2Array()
	for k in 9: dome.append(p + Vector2(0, -h + 1) + Vector2(cos(PI + PI * k / 8.0) * w, sin(PI + PI * k / 8.0) * w * 0.85))
	c.draw_colored_polygon(dome, cap)
	c.draw_polyline(dome + PackedVector2Array([dome[0]]), INK, 1.0)
	for d: Vector2 in [Vector2(-0.5, -0.35), Vector2(0.05, -0.6), Vector2(0.5, -0.25)]:
		rect(c, p.x + d.x * w - 1, p.y - h + d.y * w, 2, 2, WHITE)

## A vine along `points`, `grown` 0..1 of its length, with a leaf at every other joint.
static func vine(c: CanvasItem, points: PackedVector2Array, grown: float, thick: float = 2.0, leaves: float = 1.0) -> void:
	if grown <= 0.0 or points.size() < 2: return
	var reach := grown * (points.size() - 1)
	for k in points.size() - 1:
		if k >= reach: break
		var end := points[k].lerp(points[k + 1], minf(reach - k, 1.0))
		c.draw_line(points[k], end, INK, thick + 2.0)
	for k in points.size() - 1:
		if k >= reach: break
		var end := points[k].lerp(points[k + 1], minf(reach - k, 1.0))
		c.draw_line(points[k], end, MOSS if k % 2 else LEAF_DARK.lightened(0.15), thick)
		if leaves > 0.0 and k < reach - 0.6:
			var along := (points[k + 1] - points[k]).angle()
			leaf(c, points[k + 1], along + (1.1 if k % 2 else -1.1), LEAF, leaves)

## A snow goose on the wing at `p`, heading right; `beat` -1..1 is its wings, `load_` a pin
## hanging from its feet.
static func goose(c: CanvasItem, p: Vector2, beat: float, load_: bool = false) -> void:
	p = p.round()
	if load_:
		c.draw_line(p + Vector2(-1, 3), p + Vector2(-1, 9), HONEY, 1.0)
		pin(c, p + Vector2(-1, 25))
	var far := PackedVector2Array([p + Vector2(-2, -3), p + Vector2(5, -3), p + Vector2(1, -3 - 11.0 * beat)])
	if absf(beat) > 0.15: c.draw_colored_polygon(far, SNOW_SHADE)
	var body := PackedVector2Array([p + Vector2(-13, -3), p + Vector2(-5, -4), p + Vector2(5, -4), p + Vector2(8, 0), p + Vector2(3, 3), p + Vector2(-5, 2)])
	c.draw_colored_polygon(body, WHITE)
	c.draw_polyline(body + PackedVector2Array([body[0]]), INK, 1.0)
	c.draw_line(p + Vector2(6, -2), p + Vector2(15, -6), INK, 5.0) # the neck, stretched out
	c.draw_line(p + Vector2(6, -2), p + Vector2(15, -6), WHITE, 3.0)
	c.draw_circle(p + Vector2(16, -7), 2.5, WHITE)
	rect(c, p.x + 18, p.y - 7, 3, 2, HONEY)
	rect(c, p.x + 16, p.y - 8, 1, 1, INK)
	if absf(beat) > 0.15:
		var tip := p + Vector2(-8, -2 - 14.0 * beat)
		var wing := PackedVector2Array([p + Vector2(-6, -2), p + Vector2(4, -2), tip])
		c.draw_colored_polygon(wing, WHITE)
		c.draw_polyline(wing + PackedVector2Array([wing[0]]), INK, 1.0)
		c.draw_line(tip, tip.lerp(p + Vector2(-1, -2), 0.3), INK, 3.0) # its black wing tips

## A bee at `p`; `flap` 0..1 its wings.
static func bee(c: CanvasItem, p: Vector2, flap: float = 0.5) -> void:
	rect(c, p.x - 1, p.y - 2 - roundf(flap), 2, 2, Color(WHITE, 0.8))
	rect(c, p.x - 2, p.y, 5, 3, GOLD)
	rect(c, p.x - 1, p.y, 1, 3, INK)
	rect(c, p.x + 1, p.y, 1, 3, INK)

## A squirrel sitting at `p` (its feet), facing left, `sway` turning its tail.
static func squirrel(c: CanvasItem, p: Vector2, sway: float = 0.0) -> void:
	var fur := Color("b8622a")
	var tail := PackedVector2Array([Vector2(4, 0), Vector2(11, -3), Vector2(14, -11), Vector2(12, -19), Vector2(16, -23), Vector2(9, -24), Vector2(6, -18), Vector2(8, -11), Vector2(4, -6)])
	for k in tail.size(): tail[k] = p + tail[k] + Vector2(sway * -tail[k].y * 0.1, 0)
	c.draw_colored_polygon(tail, fur.darkened(0.15))
	c.draw_polyline(tail + PackedVector2Array([tail[0]]), INK, 1.0)
	c.draw_circle(p + Vector2(0, -5), 6.0, fur)
	c.draw_circle(p + Vector2(-2, -4), 3.5, CREAM)
	c.draw_circle(p + Vector2(-3, -13), 4.5, fur)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-3, -17), p + Vector2(1, -17), p + Vector2(0, -21)]), fur)
	rect(c, p.x - 6, p.y - 14, 1, 2, INK)
	rect(c, p.x - 8, p.y - 12, 1, 1, INK)
	rect(c, p.x - 4, p.y, 7, 2, fur.darkened(0.25))

## A frog at `p` (its belly), `leap` 0..1 stretching its legs.
static func frog(c: CanvasItem, p: Vector2, leap: float = 0.0) -> void:
	var skin := Color("7cc04a")
	for side: float in [-1.0, 1.0]:
		c.draw_line(p + Vector2(side * 4, -1), p + Vector2(side * (7 - leap * 3.0), 1 + leap * 7.0), skin.darkened(0.25), 2.0)
	c.draw_circle(p + Vector2(0, -3), 5.0, skin)
	c.draw_circle(p + Vector2(0, -1), 3.0, Color("d8eaa0"))
	for side: float in [-1.0, 1.0]:
		c.draw_circle(p + Vector2(side * 3, -8), 2.0, skin)
		rect(c, p.x + side * 3 - (1 if side < 0 else 0), p.y - 9, 1, 2, INK)

## A woodpecker clinging at `p` to a trunk on its right; `peck` 0..1 drives its beak home.
static func woodpecker(c: CanvasItem, p: Vector2, peck: float) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-2, 10), p + Vector2(-6, 2), p + Vector2(-4, -5), p + Vector2(1, -4), p + Vector2(2, 4)]), Color("23262b"))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-1, 3), p + Vector2(-2, -3), p + Vector2(1, -3), p + Vector2(2, 3)]), WHITE)
	var head := p + Vector2(-5 + 4.0 * peck, -8)
	c.draw_circle(head, 3.5, Color("23262b"))
	c.draw_colored_polygon(PackedVector2Array([head + Vector2(-4, -1), head + Vector2(1, -7), head + Vector2(3, -2)]), RED)
	rect(c, head.x + 3, head.y, 5, 1, GOLD)
	rect(c, head.x + 1, head.y - 1, 1, 1, WHITE)
	c.draw_line(p + Vector2(0, 7), p + Vector2(4, 8), GOLD, 1.0)

## A drift of snow or a heap of leaves on the floor: a mound `wide` across and `high`.
static func mound(c: CanvasItem, p: Vector2, wide: float, high: float, color: Color, shade: Color) -> void:
	if high <= 0.5: return
	var shape := PackedVector2Array()
	for k in 13:
		var u := k / 12.0
		shape.append(p + Vector2((u - 0.5) * wide, -sin(u * PI) * high * (0.86 + 0.14 * sin(u * 17.0))))
	c.draw_colored_polygon(shape + PackedVector2Array([p + Vector2(wide * 0.5, 2), p + Vector2(-wide * 0.5, 2)]), color)
	for k in 5:
		rect(c, p.x + (noise(k, 9.0) - 0.5) * wide * 0.7, p.y - noise(k, 10.0) * high * 0.6, 4, 1, shade)
