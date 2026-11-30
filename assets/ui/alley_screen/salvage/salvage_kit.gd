extends RefCounted
## UI-A9-S (Claude, 2026-11-30; moved from Codex by the owner, 2026-11-24): the Salvage
## League's alley-screen kit, at the House and Neon kits' 252 x 90 display resolution.
## A scrapyard at night under a work lamp: corrugated iron, rust, oxide green, a
## hazard-striped frame and welding sparks. Everything is drawn here in code; no
## runtime randomness, no textures but the rivals' own portraits.
const YARD := Color("120e0c")
const WALL := Color("2b231e")
const WALL_LIT := Color("3a2f27")
const STEEL := Color("8e989c")
const STEEL_DARK := Color("4b5458")
const RUST := Color("c4622d")
const RUST_DARK := Color("7a3a1c")
const OXIDE := Color("5fa38c")
const HAZARD := Color("f2c230")
const INK := Color("1a1410")
const CREAM := Color("f4ead8")
const SPARK := Color("ffd27a")
const GOLD := Color("e9b768")
const GRIME := Color("4d4a2c")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")

static func rect(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(roundf(x), roundf(y), w, h), color)

## The yard: a corrugated wall under a work lamp, a gravel floor, drifting dust, and a
## hazard-striped frame with a rivet at each corner. `scroll` drifts the dust only.
static func stage(c: CanvasItem, scroll: float) -> void:
	rect(c, 0, 0, 252, 90, INK)
	rect(c, 3, 3, 246, 84, YARD)
	for x in range(8, 244, 6): # corrugation: a lit rib and a shadow per sheet
		var lamp := 1.0 - absf(x - 126.0) / 140.0
		rect(c, x, 9, 3, 55, WALL.lerp(WALL_LIT, lamp * 0.8))
		rect(c, x + 3, 9, 1, 55, Color(INK, 0.5))
	for x in [62, 126, 190]: # the sheets' seams, riveted
		rect(c, x, 9, 1, 55, Color(INK, 0.8))
		for y in range(13, 62, 12):
			rect(c, x - 1, y, 2, 2, STEEL_DARK)
	rect(c, 8, 63, 236, 21, Color("1d1713")) # gravel floor
	for i in 40:
		rect(c, 10 + (i * 37) % 232, 65 + (i * 13) % 17, 1, 1, Color(STEEL_DARK, 0.6))
	for i in 9: # dust in the lamp light, drifting slowly
		var p := Vector2(30 + fposmod(i * 29.0 + scroll * 6.0, 196.0), 14 + fposmod(i * 17.0 - scroll * 3.0, 46.0))
		rect(c, p.x, p.y, 1, 1, Color(SPARK, 0.25))
	frame(c)

## The hazard-striped frame and its corner rivets; drawn again over the scene, so
## things entering from off the screen pass behind it.
static func frame(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 252, 3), INK)
	c.draw_rect(Rect2(0, 87, 252, 3), INK)
	c.draw_rect(Rect2(0, 0, 3, 90), INK)
	c.draw_rect(Rect2(249, 0, 3, 90), INK)
	hazard_frame(c, Rect2(3, 3, 246, 84), 4.0)
	for p: Vector2 in [Vector2(6, 6), Vector2(244, 6), Vector2(6, 82), Vector2(244, 82)]:
		rivet(c, p)

## A hazard-striped border `width` thick just inside `r` (yellow and black diagonals).
static func hazard_frame(c: CanvasItem, r: Rect2, width: float) -> void:
	for side: Rect2 in [Rect2(r.position, Vector2(r.size.x, width)), Rect2(r.position.x, r.end.y - width, r.size.x, width),
			Rect2(r.position, Vector2(width, r.size.y)), Rect2(r.end.x - width, r.position.y, width, r.size.y)]:
		c.draw_rect(side, INK)
		var along := maxf(side.size.x, side.size.y)
		var i := 0.0
		while i < along:
			var a := side.position + (Vector2(i, 0) if side.size.x > side.size.y else Vector2(0, i))
			var b := a + Vector2(minf(3.0, side.size.x), minf(3.0, side.size.y))
			c.draw_rect(Rect2(a, b - a), HAZARD)
			i += 6.0

static func rivet(c: CanvasItem, p: Vector2) -> void:
	c.draw_circle(p.round(), 1.6, STEEL_DARK)
	rect(c, p.x - 1, p.y - 1, 1, 1, CREAM)

## Stencilled words: a dark offset shadow, then the letters; `lit` 0..1 fades them in
## like paint going on. `rect_` is the box the letters stand in (its top is their top).
static func word(c: CanvasItem, text: String, rect_: Rect2, font_size: int, color: Color, lit: float = 1.0) -> void:
	if lit <= 0.0: return
	var fs := _fit(text, rect_.size.x, font_size)
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(roundf(rect_.position.x + (rect_.size.x - width) * 0.5), roundf(rect_.position.y + FONT.get_ascent(fs)))
	c.draw_string(FONT, p + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, 0.9 * lit))
	c.draw_string(FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(color, lit))

## Letters that appear one at a time behind a moving point (a weld bead or a paint
## gun); returns where the point is, for its sparks.
static func letters(c: CanvasItem, text: String, rect_: Rect2, font_size: int, color: Color, done: float) -> Vector2:
	var fs := _fit(text, rect_.size.x, font_size)
	var x := roundf(rect_.position.x + (rect_.size.x - FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * 0.5)
	var count := text.length()
	var base := roundf(rect_.position.y + FONT.get_ascent(fs))
	var head := Vector2(x, base - fs * 0.35)
	for i in count:
		var ch := text[i]
		var on := clampf(done * count - i, 0.0, 1.0)
		var w := FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if on > 0.0:
			var p := Vector2(x, base)
			c.draw_string(FONT, p + Vector2(1, 1), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, 0.9))
			c.draw_string(FONT, p, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color.lerp(SPARK, 1.0 - on) if on < 1.0 else color)
			head = Vector2(x + w * on, base - fs * 0.35)
		x += w
	return head

static func _fit(text: String, width: float, font_size: int) -> int:
	var fs := font_size
	while fs > 8 and FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		fs -= 1
	return fs

## A scrap pin: steel with a rust band and a rivet, standing or knocked at `angle`.
static func pin(c: CanvasItem, p: Vector2, angle: float = 0.0, body: Color = STEEL, alpha: float = 1.0) -> void:
	var shape := PackedVector2Array([Vector2(-2,-16),Vector2(2,-16),Vector2(4,-13),Vector2(3,-9),Vector2(5,-4),Vector2(5,1),Vector2(3,3),Vector2(-3,3),Vector2(-5,1),Vector2(-5,-4),Vector2(-3,-9),Vector2(-4,-13)])
	var t := Transform2D(angle, p.round())
	c.draw_colored_polygon(t * shape, Color(body, alpha))
	c.draw_polyline(t * (shape + PackedVector2Array([shape[0]])), Color(INK, 0.8 * alpha), 1.0)
	c.draw_line(t * Vector2(-3, -10), t * Vector2(3, -10), Color(RUST, alpha), 2.0)
	c.draw_line(t * Vector2(-1, -14), t * Vector2(-1, -12), Color(CREAM, 0.7 * alpha), 1.0)

## The ball: dark iron with a rust patch and a lamp highlight, and speed lines behind.
static func ball(c: CanvasItem, p: Vector2, streak: Vector2 = Vector2.ZERO) -> void:
	if streak != Vector2.ZERO:
		for i in 3:
			var o := Vector2(0, (i - 1) * 4)
			c.draw_line(p + o - streak, p + o - streak * 0.3, Color(STEEL, 0.5 - i * 0.12), 1.0)
	c.draw_circle(p.round(), 7.0, Color("2f3336"))
	c.draw_circle(p.round() + Vector2(2, 2), 3.0, Color(RUST_DARK, 0.9))
	c.draw_arc(p.round(), 7.0, 0.0, TAU, 20, INK, 1.0)
	rect(c, p.x - 3, p.y - 4, 2, 2, CREAM)

## A welding spark: a bright point with a short tail.
static func spark(c: CanvasItem, p: Vector2, dir: Vector2, color: Color = SPARK) -> void:
	c.draw_line(p, p - dir, Color(color, 0.6), 1.0)
	rect(c, p.x, p.y, 1, 1, Color.WHITE.lerp(color, 0.4))

## A burst of sparks from `at`, `spread` 0..1 grown; deterministic directions.
static func sparks(c: CanvasItem, at: Vector2, spread: float, count: int = 10, reach: float = 26.0) -> void:
	if spread <= 0.0 or spread >= 1.0: return
	for i in count:
		var dir := Vector2.from_angle(-PI * (0.1 + 0.8 * fposmod(i * 0.618, 1.0)))
		var p := at + dir * reach * spread + Vector2(0, 30.0 * spread * spread)
		spark(c, p, dir * 4.0, SPARK if i % 3 else HAZARD)

## A gear of `teeth` teeth, turned by `angle`.
static func gear(c: CanvasItem, at: Vector2, radius: float, teeth: int, angle: float, color: Color = STEEL) -> void:
	var points := PackedVector2Array()
	for i in teeth * 2:
		var a := angle + i * PI / teeth
		var r := radius if i % 2 == 0 else radius * 0.78
		points.append(at + Vector2.from_angle(a - PI / teeth * 0.5) * r)
		points.append(at + Vector2.from_angle(a + PI / teeth * 0.5) * r)
	c.draw_colored_polygon(points, color)
	c.draw_circle(at, radius * 0.32, INK)

## A crane hook at `p` (the tip of its curve), hanging from a chain up to `top`.
static func hook(c: CanvasItem, p: Vector2, top: float) -> void:
	chain(c, Vector2(p.x, top), p + Vector2(0, -10))
	c.draw_arc(p + Vector2(0, -3), 5.0, 0.0, PI * 1.25, 10, STEEL, 2.0)
	rect(c, p.x - 2, p.y - 13, 4, 4, STEEL_DARK)

static func chain(c: CanvasItem, a: Vector2, b: Vector2) -> void:
	var n := int(a.distance_to(b) / 4.0)
	for i in n:
		var q := a.lerp(b, (i + 0.5) / maxf(n, 1))
		c.draw_rect(Rect2(q - Vector2(1, 2), Vector2(2, 3)) if i % 2 == 0 else Rect2(q - Vector2(1.5, 1), Vector2(3, 2)), STEEL_DARK, false, 1.0)

static func coin(c: CanvasItem, p: Vector2, turn: float = 1.0) -> void:
	var w := maxf(1.0, 4.0 * absf(turn))
	c.draw_rect(Rect2(p.x - w * 0.5, p.y - 4, w, 8), GOLD)
	c.draw_rect(Rect2(p.x - w * 0.5, p.y - 4, w, 8), Color("8a6a2a"), false, 1.0)

## A soft lamp glow: a few faint discs.
static func glow(c: CanvasItem, p: Vector2, radius: float, color: Color, strength: float = 1.0) -> void:
	for k in 3:
		c.draw_circle(p, radius * (1.0 - k * 0.28), Color(color, 0.08 * strength))
