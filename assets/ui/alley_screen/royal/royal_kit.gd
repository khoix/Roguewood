extends RefCounted
## E22-L04 (Claude, 2026-12-08): the Royal League's alley-screen kit. A plum throne
## hall in pixel art: damask wall, gilt pilasters, a red carpet, a gold frame with a
## jewel at each corner. The letters, sparks and glows follow the Salvage kit's ways
## (assets/ui/alley_screen/salvage/salvage_kit.gd) in the court's colours.
const HALL := Color("140a12")
const DAMASK := Color("3a1328")
const DAMASK_LIT := Color("5a1f3c")
const PLUM := Color("6d2147")
const CARPET := Color("8f1d2c")
const GOLD := Color("e6b84a")
const GOLD_DARK := Color("8a6420")
const IVORY := Color("f4ead8")
const ROYAL_BLUE := Color("2a4aa0")
const RUBY := Color("d0243c")
const INK := Color("120a10")
const SPARK := Color("ffe39a")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")

static func rect(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(roundf(x), roundf(y), w, h), color)

## The hall: a damask wall lit from the middle, gilt pilasters, a carpet floor and
## slow motes of gold. `scroll` moves the motes only.
static func stage(c: CanvasItem, scroll: float) -> void:
	rect(c, 0, 0, 252, 90, INK)
	rect(c, 3, 3, 246, 84, HALL)
	for x in range(8, 244, 8):
		var lamp := 1.0 - absf(x - 126.0) / 140.0
		rect(c, x, 9, 8, 55, DAMASK.lerp(DAMASK_LIT, lamp * 0.7))
		for y in range(13, 60, 10): # the damask's small lozenges
			rect(c, x + 3 + ((y / 10) % 2) * 2, y, 2, 2, Color(PLUM, 0.55))
	for x in [40, 212]: # gilt pilasters
		rect(c, x, 9, 6, 55, GOLD_DARK)
		rect(c, x + 1, 9, 2, 55, Color(GOLD, 0.6))
	rect(c, 8, 63, 236, 21, Color("24101a")) # the floor, a carpet down the middle
	rect(c, 60, 63, 132, 21, CARPET)
	rect(c, 60, 63, 132, 1, GOLD)
	for x in [62, 188]:
		rect(c, x, 64, 2, 20, GOLD_DARK)
	for i in 9:
		var p := Vector2(30 + fposmod(i * 29.0 + scroll * 5.0, 196.0), 14 + fposmod(i * 17.0 - scroll * 2.0, 46.0))
		rect(c, p.x, p.y, 1, 1, Color(SPARK, 0.3))
	frame(c)

## The gold frame and a ruby at each corner; drawn again over the scene, so things
## entering from off the screen pass behind it.
static func frame(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 252, 3), INK)
	c.draw_rect(Rect2(0, 87, 252, 3), INK)
	c.draw_rect(Rect2(0, 0, 3, 90), INK)
	c.draw_rect(Rect2(249, 0, 3, 90), INK)
	c.draw_rect(Rect2(3, 3, 246, 84), GOLD, false, 2.0)
	c.draw_rect(Rect2(6, 6, 240, 78), GOLD_DARK, false, 1.0)
	for p: Vector2 in [Vector2(6, 6), Vector2(245, 6), Vector2(6, 83), Vector2(245, 83)]:
		jewel(c, p, RUBY)

static func jewel(c: CanvasItem, p: Vector2, color: Color, radius: float = 2.2) -> void:
	c.draw_circle(p.round(), radius + 0.8, GOLD_DARK)
	c.draw_circle(p.round(), radius, color)
	rect(c, p.x - 1, p.y - 1, 1, 1, IVORY)

## Words with a dark shadow; `lit` 0..1 fades them in.
static func word(c: CanvasItem, text: String, rect_: Rect2, font_size: int, color: Color, lit: float = 1.0) -> void:
	if lit <= 0.0: return
	var fs := _fit(text, rect_.size.x, font_size)
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var p := Vector2(roundf(rect_.position.x + (rect_.size.x - width) * 0.5), roundf(rect_.position.y + FONT.get_ascent(fs)))
	c.draw_string(FONT, p + Vector2(1, 1), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, 0.9 * lit))
	c.draw_string(FONT, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(color, lit))

## Letters that appear one at a time (a quill writing them); returns the quill's point.
static func letters(c: CanvasItem, text: String, rect_: Rect2, font_size: int, color: Color, done: float) -> Vector2:
	var fs := _fit(text, rect_.size.x, font_size)
	var x := roundf(rect_.position.x + (rect_.size.x - FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) * 0.5)
	var base := roundf(rect_.position.y + FONT.get_ascent(fs))
	var head := Vector2(x, base - fs * 0.35)
	for i in text.length():
		var ch := text[i]
		var on := clampf(done * text.length() - i, 0.0, 1.0)
		var w := FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if on > 0.0:
			c.draw_string(FONT, Vector2(x, base) + Vector2(1, 1), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(INK, 0.9))
			c.draw_string(FONT, Vector2(x, base), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color.lerp(SPARK, 1.0 - on) if on < 1.0 else color)
			head = Vector2(x + w * on, base - fs * 0.35)
		x += w
	return head

static func _fit(text: String, width: float, font_size: int) -> int:
	var fs := font_size
	while fs > 8 and FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width:
		fs -= 1
	return fs

## A court pin: ivory with a plum band and a gold collar, standing or knocked at `angle`.
static func pin(c: CanvasItem, p: Vector2, angle: float = 0.0, body: Color = IVORY, alpha: float = 1.0) -> void:
	var shape := PackedVector2Array([Vector2(-2,-16),Vector2(2,-16),Vector2(4,-13),Vector2(3,-9),Vector2(5,-4),Vector2(5,1),Vector2(3,3),Vector2(-3,3),Vector2(-5,1),Vector2(-5,-4),Vector2(-3,-9),Vector2(-4,-13)])
	var t := Transform2D(angle, p.round())
	c.draw_colored_polygon(t * shape, Color(body, alpha))
	c.draw_polyline(t * (shape + PackedVector2Array([shape[0]])), Color(INK, 0.8 * alpha), 1.0)
	c.draw_line(t * Vector2(-3, -10), t * Vector2(3, -10), Color(PLUM, alpha), 2.0)
	c.draw_line(t * Vector2(-2, -12), t * Vector2(2, -12), Color(GOLD, alpha), 1.0)

## The ball: plum with a gold band, and speed lines behind.
static func ball(c: CanvasItem, p: Vector2, streak: Vector2 = Vector2.ZERO) -> void:
	if streak != Vector2.ZERO:
		for i in 3:
			var o := Vector2(0, (i - 1) * 4)
			c.draw_line(p + o - streak, p + o - streak * 0.3, Color(GOLD, 0.5 - i * 0.12), 1.0)
	c.draw_circle(p.round(), 7.0, PLUM)
	c.draw_line(p.round() + Vector2(-7, 0), p.round() + Vector2(7, 0), GOLD, 2.0)
	c.draw_arc(p.round(), 7.0, 0.0, TAU, 20, INK, 1.0)
	rect(c, p.x - 3, p.y - 4, 2, 2, IVORY)

static func spark(c: CanvasItem, p: Vector2, dir: Vector2, color: Color = SPARK) -> void:
	c.draw_line(p, p - dir, Color(color, 0.6), 1.0)
	rect(c, p.x, p.y, 1, 1, Color.WHITE.lerp(color, 0.4))

## Gold glitter bursting from `at`, `spread` 0..1 grown; deterministic directions.
static func sparks(c: CanvasItem, at: Vector2, spread: float, count: int = 10, reach: float = 26.0) -> void:
	if spread <= 0.0 or spread >= 1.0: return
	for i in count:
		var dir := Vector2.from_angle(-PI * (0.1 + 0.8 * fposmod(i * 0.618, 1.0)))
		spark(c, at + dir * reach * spread + Vector2(0, 24.0 * spread * spread), dir * 4.0, SPARK if i % 3 else GOLD)

static func glow(c: CanvasItem, p: Vector2, radius: float, color: Color, strength: float = 1.0) -> void:
	for k in 3:
		c.draw_circle(p, radius * (1.0 - k * 0.28), Color(color, 0.08 * strength))

## A crown `w` wide with its base at `p` (centre), five points and jewels.
static func crown(c: CanvasItem, p: Vector2, w: float = 24.0, alpha: float = 1.0) -> void:
	var h := w * 0.55
	var pts := PackedVector2Array([p + Vector2(-w * 0.5, 0), p + Vector2(-w * 0.5, -h), p + Vector2(-w * 0.25, -h * 0.5), p + Vector2(0, -h * 1.1),
		p + Vector2(w * 0.25, -h * 0.5), p + Vector2(w * 0.5, -h), p + Vector2(w * 0.5, 0)])
	c.draw_colored_polygon(pts, Color(GOLD, alpha))
	c.draw_polyline(pts + PackedVector2Array([pts[0]]), Color(GOLD_DARK, alpha), 1.0)
	c.draw_rect(Rect2(p.x - w * 0.5, p.y - 3, w, 3), Color(GOLD_DARK, alpha))
	for k in 3:
		c.draw_circle(p + Vector2((k - 1) * w * 0.3, -1.5), 1.2, Color([RUBY, ROYAL_BLUE, RUBY][k], alpha))

## A hanging banner `w` wide from `top`, unrolled `open` 0..1, with a gold fringe.
static func banner(c: CanvasItem, x: float, top: float, w: float, length: float, open: float, color: Color) -> void:
	var h := length * open
	if h < 1.0: return
	rect(c, x - 2, top - 2, w + 4, 2, GOLD_DARK)
	rect(c, x, top, w, h, color)
	var tip := PackedVector2Array([Vector2(x, top + h), Vector2(x + w, top + h), Vector2(x + w * 0.5, top + h + 5 * open)])
	c.draw_colored_polygon(tip, color)
	c.draw_polyline(tip, GOLD, 1.0)

## A scroll at `p` (top-left), `w` wide, unrolled to `h`.
static func scroll(c: CanvasItem, p: Vector2, w: float, h: float) -> void:
	rect(c, p.x, p.y, w, h, Color("efe0bf"))
	rect(c, p.x - 2, p.y - 2, w + 4, 4, Color("c9b48a"))
	rect(c, p.x - 2, p.y + h - 2, w + 4, 4, Color("c9b48a"))

## A wax seal at `p`, `r` across.
static func seal(c: CanvasItem, p: Vector2, r: float = 6.0, alpha: float = 1.0) -> void:
	c.draw_circle(p, r, Color(RUBY.darkened(0.25), alpha))
	c.draw_arc(p, r - 1.5, 0.0, TAU, 16, Color(RUBY.lightened(0.2), alpha), 1.0)
	crown(c, p + Vector2(0, 2), r * 0.9, alpha)
