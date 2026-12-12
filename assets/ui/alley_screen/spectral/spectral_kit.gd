extends RefCounted
## W19-10a (Claude, 2026-12-12): the Spectral League's alley-screen kit. A haunted
## winter manor at midnight in pixel art: an indigo panelled hall, two tall arched
## windows with snow falling past the moon, a flagstone floor under a low teal mist,
## and a silver frame with a frost crystal at each corner. The letters, sparks and
## glows follow the Royal kit's ways (assets/ui/alley_screen/royal/royal_kit.gd) in
## the manor's colours.
const HALL := Color("0b0d1c")
const PANEL := Color("1a1f3d")
const PANEL_LIT := Color("27305a")
const INDIGO := Color("3b3f86")
const MOON := Color("c9d6f2")
const FROST := Color("eef4ff")
const ICE := Color("9fd3ff")
const TEAL := Color("7ff0e0")
const TEAL_DARK := Color("2a7f86")
const SILVER := Color("b8c2d6")
const SILVER_DARK := Color("5d6680")
const CANDLE := Color("ffd27a")
const DAWN := Color("ff9e6b")
const INK := Color("07070f")
const SPARK := Color("dffcff")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")

static func rect(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(roundf(x), roundf(y), w, h), color)

## The hall: panelled walls lit by the moon from the middle, two arched windows with
## snow falling outside, flagstones and a drifting mist. `scroll` moves the snow, the
## mist and the motes only.
static func stage(c: CanvasItem, scroll: float) -> void:
	rect(c, 0, 0, 252, 90, INK)
	rect(c, 3, 3, 246, 84, HALL)
	for x in range(8, 244, 12): # tall wall panels, lit toward the middle
		var lamp := 1.0 - absf(x + 6.0 - 126.0) / 140.0
		rect(c, x, 9, 11, 54, PANEL.lerp(PANEL_LIT, lamp * 0.6))
		rect(c, x + 2, 12, 7, 1, Color(INDIGO, 0.5))
		rect(c, x + 2, 58, 7, 1, Color(INK, 0.5))
	for x in [14.0, 220.0]:
		window(c, x, scroll)
	rect(c, 8, 63, 236, 21, Color("141629")) # flagstones
	for y in [68, 75]:
		rect(c, 8, y, 236, 1, Color(INK, 0.6))
	for x in range(14, 244, 22):
		rect(c, x + (7 if x % 44 == 14 else 0), 64, 1, 20, Color(INK, 0.5))
	for i in 7: # the low mist, drifting
		var mx := fposmod(i * 41.0 + scroll * 6.0, 260.0) - 10.0
		rect(c, mx, 78 + (i % 3), 26, 2, Color(TEAL, 0.07))
	for i in 9: # dust in the moonlight
		var p := Vector2(30 + fposmod(i * 29.0 + scroll * 3.0, 196.0), 14 + fposmod(i * 17.0 + scroll * 4.0, 46.0))
		rect(c, p.x, p.y, 1, 1, Color(FROST, 0.25))
	frame(c)

## A tall arched window (18 wide) at `x` with the moon's light and snow falling past.
static func window(c: CanvasItem, x: float, scroll: float) -> void:
	rect(c, x - 1, 13, 20, 46, SILVER_DARK)
	c.draw_circle(Vector2(x + 9, 22), 10.0, SILVER_DARK)
	rect(c, x + 1, 22, 16, 36, Color("1c2a52"))
	c.draw_circle(Vector2(x + 9, 22), 8.0, Color("1c2a52"))
	c.draw_circle(Vector2(x + 12, 20), 3.0, Color(MOON, 0.85)) # the moon, through the glass
	for i in 6:
		var s := Vector2(x + 2 + fposmod(i * 5.3, 14.0), 15 + fposmod(i * 11.0 + scroll * 14.0, 42.0))
		rect(c, s.x, s.y, 1, 1, Color(FROST, 0.8))
	rect(c, x + 8, 14, 2, 44, SILVER_DARK) # mullion and transom
	rect(c, x + 1, 36, 16, 1, SILVER_DARK)

## The silver frame, a frost crystal at each corner; drawn again over the scene, so
## things entering from off the screen pass behind it.
static func frame(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 252, 3), INK)
	c.draw_rect(Rect2(0, 87, 252, 3), INK)
	c.draw_rect(Rect2(0, 0, 3, 90), INK)
	c.draw_rect(Rect2(249, 0, 3, 90), INK)
	c.draw_rect(Rect2(3, 3, 246, 84), SILVER, false, 2.0)
	c.draw_rect(Rect2(6, 6, 240, 78), SILVER_DARK, false, 1.0)
	for p: Vector2 in [Vector2(6, 6), Vector2(245, 6), Vector2(6, 83), Vector2(245, 83)]:
		crystal(c, p, 3.0)

## A four-pointed frost crystal at `p`, `r` long.
static func crystal(c: CanvasItem, p: Vector2, r: float, color: Color = ICE, alpha: float = 1.0) -> void:
	var q := p.round()
	c.draw_line(q + Vector2(-r, 0), q + Vector2(r, 0), Color(color, alpha), 1.0)
	c.draw_line(q + Vector2(0, -r), q + Vector2(0, r), Color(color, alpha), 1.0)
	rect(c, q.x - 1, q.y - 1, 2, 2, Color(FROST, alpha))

## A six-armed snowflake at `p`, `r` across, turned by `angle`.
static func snowflake(c: CanvasItem, p: Vector2, r: float, angle: float = 0.0, alpha: float = 1.0) -> void:
	for k in 3:
		var d := Vector2.from_angle(angle + k * PI / 3.0) * r
		c.draw_line(p - d, p + d, Color(FROST, alpha), 1.0)
	c.draw_circle(p, 1.0, Color(ICE, alpha))

## Words with a dark shadow; `lit` 0..1 fades them in.
static func word(c: CanvasItem, text: String, rect_: Rect2, font_size: int, color: Color, lit: float = 1.0) -> void:
	if lit <= 0.0: return
	var fs := _fit(text, rect_.size.x, font_size)
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(roundf(rect_.position.x + (rect_.size.x - width) * 0.5), roundf(rect_.position.y + FONT.get_ascent(fs)))
	c.draw_string(FONT, p + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, 0.9 * lit))
	c.draw_string(FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(color, lit))

static func _fit(text: String, width: float, font_size: int) -> int:
	var fs := font_size
	while fs > 8 and FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		fs -= 1
	return fs

## A manor pin: frost white with an indigo band and a silver collar, standing or knocked
## at `angle`; a low `alpha` makes it a ghost of itself.
static func pin(c: CanvasItem, p: Vector2, angle: float = 0.0, body: Color = FROST, alpha: float = 1.0) -> void:
	var shape := PackedVector2Array([Vector2(-2,-16),Vector2(2,-16),Vector2(4,-13),Vector2(3,-9),Vector2(5,-4),Vector2(5,1),Vector2(3,3),Vector2(-3,3),Vector2(-5,1),Vector2(-5,-4),Vector2(-3,-9),Vector2(-4,-13)])
	var t := Transform2D(angle, p.round())
	c.draw_colored_polygon(t * shape, Color(body, alpha))
	c.draw_polyline(t * (shape + PackedVector2Array([shape[0]])), Color(INK, 0.8 * alpha), 1.0)
	c.draw_line(t * Vector2(-3, -10), t * Vector2(3, -10), Color(INDIGO, alpha), 2.0)
	c.draw_line(t * Vector2(-2, -12), t * Vector2(2, -12), Color(SILVER, alpha), 1.0)

## The ball: midnight indigo with a pale teal swirl, and speed lines behind; `alpha`
## below 1 is a ball phasing through.
static func ball(c: CanvasItem, p: Vector2, streak: Vector2 = Vector2.ZERO, alpha: float = 1.0) -> void:
	if streak != Vector2.ZERO:
		for i in 3:
			var o := Vector2(0, (i - 1) * 4)
			c.draw_line(p + o - streak, p + o - streak * 0.3, Color(TEAL, (0.5 - i * 0.12) * alpha), 1.0)
	c.draw_circle(p.round(), 7.0, Color(INDIGO, alpha))
	c.draw_arc(p.round(), 4.0, -0.5, 2.2, 8, Color(TEAL, alpha), 1.0)
	c.draw_arc(p.round(), 7.0, 0.0, TAU, 20, Color(INK, alpha), 1.0)
	rect(c, p.x - 3, p.y - 4, 2, 2, Color(FROST, alpha))

static func spark(c: CanvasItem, p: Vector2, dir: Vector2, color: Color = SPARK) -> void:
	c.draw_line(p, p - dir, Color(color, 0.6), 1.0)
	rect(c, p.x, p.y, 1, 1, Color.WHITE.lerp(color, 0.4))

## Ghost light bursting from `at`, `spread` 0..1 grown; deterministic directions.
static func sparks(c: CanvasItem, at: Vector2, spread: float, count: int = 10, reach: float = 26.0) -> void:
	if spread <= 0.0 or spread >= 1.0: return
	for i in count:
		var dir := Vector2.from_angle(-PI * (0.1 + 0.8 * fposmod(i * 0.618, 1.0)))
		spark(c, at + dir * reach * spread + Vector2(0, 18.0 * spread * spread), dir * 4.0, SPARK if i % 3 else TEAL)

static func glow(c: CanvasItem, p: Vector2, radius: float, color: Color, strength: float = 1.0) -> void:
	for k in 3:
		c.draw_circle(p, radius * (1.0 - k * 0.28), Color(color, 0.08 * strength))

## A small sheet ghost at `p` (its head), `alpha` faded, its hem rippling with `phase`.
static func ghost(c: CanvasItem, p: Vector2, alpha: float = 1.0, phase: float = 0.0) -> void:
	var hem := PackedVector2Array()
	hem.append(p + Vector2(-5, -2))
	for k in 6:
		hem.append(p + Vector2(-5 + k * 2, 9 + (1.0 if (k + int(phase)) % 2 else 0.0)))
	hem.append(p + Vector2(5, -2))
	c.draw_circle(p + Vector2(0, -2), 5.0, Color(FROST, 0.85 * alpha))
	c.draw_colored_polygon(hem, Color(FROST, 0.85 * alpha))
	rect(c, p.x - 2, p.y - 3, 1, 2, Color(INK, alpha))
	rect(c, p.x + 1, p.y - 3, 1, 2, Color(INK, alpha))

## A candle on the floor at `p` (its base), `lit` 0..1 its flame, `teal` its flame's
## colour shifted toward ghost light.
static func candle(c: CanvasItem, p: Vector2, lit: float, teal: float = 0.0, flicker: float = 0.0) -> void:
	rect(c, p.x - 2, p.y - 9, 4, 9, Color("e9e2cf"))
	rect(c, p.x - 2, p.y - 9, 1, 9, Color("fffaf0"))
	rect(c, p.x - 3, p.y - 1, 6, 1, SILVER_DARK)
	if lit <= 0.0: return
	var flame := CANDLE.lerp(TEAL, teal)
	var h := (3.0 + flicker) * lit
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-1.5, -10), p + Vector2(1.5, -10), p + Vector2(0, -10 - h)]), flame)
	glow(c, p + Vector2(0, -11), 7.0 * lit, flame, lit)

## A hand bell at `p` (its handle's top), swung by `angle`; `felt` 0..1 wraps its clapper.
static func bell(c: CanvasItem, p: Vector2, angle: float = 0.0, felt: float = 0.0, size_: float = 1.0) -> void:
	c.draw_set_transform(p, angle, Vector2.ONE * size_)
	c.draw_rect(Rect2(-1, 0, 2, 5), SILVER_DARK)
	c.draw_colored_polygon(PackedVector2Array([Vector2(-3, 5), Vector2(3, 5), Vector2(6, 15), Vector2(-6, 15)]), SILVER)
	c.draw_line(Vector2(-6, 15), Vector2(6, 15), SILVER_DARK, 1.0)
	c.draw_circle(Vector2(0, 16), 1.6, SILVER_DARK)
	if felt > 0.0:
		c.draw_rect(Rect2(-2.5, 14, 5, 4), Color(Color("7d7f8c"), felt))
	c.draw_set_transform(Vector2.ZERO)

## A lantern on a pole's tip at `p` (its hook); `flame` 0..1 its light.
static func lantern(c: CanvasItem, p: Vector2, flame: float, pole: Vector2 = Vector2.ZERO) -> void:
	if pole != Vector2.ZERO:
		c.draw_line(p, p + pole, Color("6b4a2c"), 2.0)
	rect(c, p.x - 3, p.y + 1, 6, 2, Color("b08a3c"))
	rect(c, p.x - 3, p.y + 3, 6, 7, Color(TEAL, 0.25 + 0.75 * flame) if flame > 0.0 else Color("27305a"))
	c.draw_rect(Rect2(roundf(p.x - 3), roundf(p.y + 3), 6, 7), Color("b08a3c"), false, 1.0)
	rect(c, p.x - 3, p.y + 10, 6, 2, Color("b08a3c"))
	if flame > 0.0: glow(c, p + Vector2(0, 6), 14.0 * flame, TEAL, flame)
