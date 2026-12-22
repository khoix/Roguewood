extends RefCounted
## W20-11 (Claude, 2026-12-21): the Foundry League's alley-screen kit. A foundry floor on
## the night shift in pixel art: a soot-dark brick wall warmed from below by the furnaces,
## a riveted girder overhead with two cage lamps, riveted steel floor plates, embers
## drifting up, and a riveted steel frame with a hazard-striped plate at each corner. The
## letters, sparks and glows follow the Spectral kit's ways (assets/ui/alley_screen/
## spectral/spectral_kit.gd) in the foundry's colours.
const SOOT := Color("0e0b0a")
const BRICK := Color("2b1813")
const BRICK_LIT := Color("4f2819")
const MORTAR := Color("150c09")
const FLOOR := Color("23252b")
const STEEL := Color("8b939e")
const STEEL_DARK := Color("4a505a")
const STEEL_LIGHT := Color("d3d9e2")
const IRON := Color("2c2d33")
const RUST := Color("8a3b1c")
const EMBER := Color("ff7a1a")
const MOLTEN := Color("ffb347")
const WHITE_HOT := Color("fff3c8")
const HAZARD := Color("f2c230")
const BRASS := Color("c8963c")
const STEAM := Color("e4e4e0")
const GLASS := Color("8fe3ff")
const WOOD := Color("a8743f")
const WATER := Color("3d7fb0")
const RED := Color("d8402a")
const PIN := Color("e6e9ee")
const INK := Color("080606")
const SPARK := Color("ffe6a8")
const HANDLE := Color("6b4a2c")
const FONT = preload("res://assets/ui/fonts/PixelifySans.ttf")

static func rect(c: CanvasItem, x: float, y: float, w: float, h: float, color: Color) -> void:
	c.draw_rect(Rect2(roundf(x), roundf(y), w, h), color)

## The shop floor: a brick wall warmed toward the floor, a riveted girder with two cage
## lamps (left out with `lamps` false, where a rival's name runs under the girder), steel
## floor plates and embers rising. `scroll` moves the embers only.
static func stage(c: CanvasItem, scroll: float, lamps: bool = true) -> void:
	rect(c, 0, 0, 252, 90, INK)
	rect(c, 3, 3, 246, 84, SOOT)
	rect(c, 6, 12, 240, 49, MORTAR)
	for row in 8: # bricks, 13 x 5, every other row offset; warmer toward the floor
		var y := 12 + row * 6
		var heat := row / 7.0
		var x := 6.0 - (7.0 if row % 2 else 0.0)
		while x < 246.0:
			var left := maxf(x, 6.0)
			var right := minf(x + 13.0, 246.0)
			var shade := fposmod(x * 0.37 + row * 1.7, 1.0)
			if right > left: rect(c, left, y, right - left, 5, BRICK.lerp(BRICK_LIT, heat * 0.5 + shade * 0.18))
			x += 14.0
	for k in 4: # the furnaces' glow along the foot of the wall
		rect(c, 6, 45 + k * 4, 240, 4, Color(EMBER, 0.035 * (k + 1)))
	girder(c, 7)
	if lamps:
		for x in [64.0, 190.0]:
			cage_lamp(c, Vector2(x, 12))
	rect(c, 6, 61, 240, 23, FLOOR) # steel floor plates
	rect(c, 6, 61, 240, 1, STEEL_DARK)
	for x in range(46, 246, 40):
		rect(c, x, 62, 1, 22, Color(INK, 0.55))
		for y in [64.0, 81.0]:
			rect(c, x - 3, y, 1, 1, Color(STEEL, 0.6))
			rect(c, x + 3, y, 1, 1, Color(STEEL, 0.6))
	for y in range(65, 84, 4): # the tread
		for x in range(8 + (y % 8), 244, 8):
			rect(c, x, y, 2, 1, Color(STEEL_DARK, 0.35))
	for i in 10: # embers drifting up out of the furnaces
		var p := Vector2(14 + fposmod(i * 23.0 + sin(i * 1.3) * 9.0, 224.0), 60 - fposmod(i * 13.0 + scroll * 11.0, 48.0))
		rect(c, p.x, p.y, 1, 1, Color(EMBER if i % 3 else MOLTEN, 0.55))
	frame(c)

## A riveted I-beam across the top of the card at `y`.
static func girder(c: CanvasItem, y: float) -> void:
	rect(c, 6, y, 240, 5, STEEL_DARK)
	rect(c, 6, y, 240, 1, STEEL)
	rect(c, 6, y + 4, 240, 1, IRON)
	for x in range(12, 244, 12):
		rect(c, x, y + 2, 1, 1, STEEL_LIGHT)

## A cage lamp hanging from the girder at `p` (its cord's top), with a warm pool of light.
static func cage_lamp(c: CanvasItem, p: Vector2) -> void:
	rect(c, p.x, p.y, 1, 3, IRON)
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 3), p + Vector2(5, 3), p + Vector2(7, 7), p + Vector2(-6, 7)]), IRON)
	rect(c, p.x - 2, p.y + 7, 5, 2, MOLTEN)
	for k in 3:
		rect(c, p.x - 2 + k * 2, p.y + 7, 1, 2, Color(INK, 0.6))
	glow(c, p + Vector2(0.5, 9), 9.0, MOLTEN, 0.8)

## The riveted steel frame, a hazard-striped plate at each corner; drawn again over the
## scene, so things entering from off the card pass behind it.
static func frame(c: CanvasItem) -> void:
	c.draw_rect(Rect2(0, 0, 252, 3), INK)
	c.draw_rect(Rect2(0, 87, 252, 3), INK)
	c.draw_rect(Rect2(0, 0, 3, 90), INK)
	c.draw_rect(Rect2(249, 0, 3, 90), INK)
	c.draw_rect(Rect2(3, 3, 246, 84), STEEL, false, 2.0)
	c.draw_rect(Rect2(6, 6, 240, 78), STEEL_DARK, false, 1.0)
	for x in range(16, 240, 16):
		rect(c, x, 3, 1, 1, STEEL_LIGHT)
		rect(c, x, 86, 1, 1, STEEL_LIGHT)
	for p: Vector2 in [Vector2(3, 3), Vector2(242, 3), Vector2(3, 80), Vector2(242, 80)]:
		hazard(c, Rect2(p, Vector2(7, 7)))

## Yellow-and-black hazard stripes filling `r`; `phase` slides them.
static func hazard(c: CanvasItem, r: Rect2, phase: float = 0.0) -> void:
	rect(c, r.position.x, r.position.y, r.size.x, r.size.y, HAZARD)
	for row in int(r.size.y):
		var x := fposmod(-row - phase, 6.0) - 6.0
		while x < r.size.x:
			var a := maxf(x, 0.0)
			var b := minf(x + 3.0, r.size.x)
			if b > a: rect(c, r.position.x + a, r.position.y + row, b - a, 1, INK)
			x += 6.0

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

## A foundry pin: steel white with a furnace-orange band and a dark collar, standing or
## knocked at `angle`. `squash` 0..1 flattens it onto the floor (rolled flat).
static func pin(c: CanvasItem, p: Vector2, angle: float = 0.0, body: Color = PIN, alpha: float = 1.0, squash: float = 0.0) -> void:
	var shape := PackedVector2Array([Vector2(-2,-16),Vector2(2,-16),Vector2(4,-13),Vector2(3,-9),Vector2(5,-4),Vector2(5,1),Vector2(3,3),Vector2(-3,3),Vector2(-5,1),Vector2(-5,-4),Vector2(-3,-9),Vector2(-4,-13)])
	var t := Transform2D(0.0, Vector2(1.0 + squash * 0.7, 1.0 - squash * 0.78), 0.0, p.round()) * Transform2D(angle * (1.0 - squash), Vector2.ZERO)
	c.draw_colored_polygon(t * shape, Color(body, alpha))
	c.draw_polyline(t * (shape + PackedVector2Array([shape[0]])), Color(INK, 0.8 * alpha), 1.0)
	c.draw_line(t * Vector2(-3, -10), t * Vector2(3, -10), Color(EMBER, alpha), 2.0)
	c.draw_line(t * Vector2(-2, -12), t * Vector2(2, -12), Color(STEEL_DARK, alpha), 1.0)

## The ball: cast iron with a furnace-orange seam, speed lines behind; `heat` 0..1 turns
## it white hot.
static func ball(c: CanvasItem, p: Vector2, streak: Vector2 = Vector2.ZERO, alpha: float = 1.0, heat: float = 0.0) -> void:
	if streak != Vector2.ZERO:
		for i in 3:
			var o := Vector2(0, (i - 1) * 4)
			c.draw_line(p + o - streak, p + o - streak * 0.3, Color(EMBER.lerp(WHITE_HOT, heat), (0.5 - i * 0.12) * alpha), 1.0)
	if heat > 0.0: glow(c, p, 14.0, MOLTEN, heat)
	c.draw_circle(p.round(), 7.0, Color(IRON.lerp(MOLTEN, heat * 0.85), alpha))
	c.draw_arc(p.round(), 4.0, -0.5, 2.2, 8, Color(EMBER.lerp(WHITE_HOT, heat), alpha), 1.0)
	c.draw_arc(p.round(), 7.0, 0.0, TAU, 20, Color(INK, alpha), 1.0)
	rect(c, p.x - 3, p.y - 4, 2, 2, Color(STEEL_LIGHT.lerp(WHITE_HOT, heat), alpha))

static func spark(c: CanvasItem, p: Vector2, dir: Vector2, color: Color = SPARK) -> void:
	c.draw_line(p, p - dir, Color(color, 0.6), 1.0)
	rect(c, p.x, p.y, 1, 1, Color.WHITE.lerp(color, 0.4))

## Hot sparks bursting from `at`, `spread` 0..1 grown, falling as they go; deterministic.
static func sparks(c: CanvasItem, at: Vector2, spread: float, count: int = 10, reach: float = 26.0) -> void:
	if spread <= 0.0 or spread >= 1.0: return
	for i in count:
		var dir := Vector2.from_angle(-PI * (0.1 + 0.8 * fposmod(i * 0.618, 1.0)))
		spark(c, at + dir * reach * spread + Vector2(0, 18.0 * spread * spread), dir * 4.0, SPARK if i % 3 else EMBER)

static func glow(c: CanvasItem, p: Vector2, radius: float, color: Color, strength: float = 1.0) -> void:
	for k in 3:
		c.draw_circle(p, radius * (1.0 - k * 0.28), Color(color, 0.08 * strength))

## A rising cloud of steam from `p`: `amount` 0..1 its size, `rise` 0..1 how far it has
## climbed, `lean` its drift sideways.
static func steam(c: CanvasItem, p: Vector2, amount: float, rise: float, lean: float = 0.0, puffs: int = 5) -> void:
	if amount <= 0.0: return
	for k in puffs:
		var q := p + Vector2(lean * k * 3.0 + sin(k * 2.1) * 2.0, -k * 5.0 - rise * 8.0)
		c.draw_circle(q.round(), (2.0 + k * 1.3) * amount, Color(STEAM, (0.55 - k * 0.08) * amount))

## An anvil with its face's top centre at `p`, the horn to the left (31 wide, 16 tall).
static func anvil(c: CanvasItem, p: Vector2) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-14, 0), p + Vector2(-25, 1), p + Vector2(-14, 6)]), STEEL)
	rect(c, p.x - 14, p.y, 30, 6, STEEL)
	rect(c, p.x - 14, p.y, 30, 1, STEEL_LIGHT)
	rect(c, p.x - 7, p.y + 6, 15, 5, STEEL_DARK)
	rect(c, p.x - 12, p.y + 11, 25, 5, STEEL_DARK)
	rect(c, p.x - 12, p.y + 11, 25, 1, STEEL)
	c.draw_rect(Rect2(roundf(p.x - 14), roundf(p.y), 30, 6), INK, false, 1.0)

## A sledgehammer pivoting at `p` (the end of its handle), turned by `angle` (0: head up).
static func hammer(c: CanvasItem, p: Vector2, angle: float, length: float = 20.0) -> void:
	c.draw_set_transform(p.round(), angle, Vector2.ONE)
	c.draw_rect(Rect2(-1, -length, 3, length), HANDLE)
	c.draw_rect(Rect2(-6, -length - 6, 13, 7), STEEL)
	c.draw_rect(Rect2(-6, -length - 6, 13, 1), STEEL_LIGHT)
	c.draw_rect(Rect2(-6, -length - 6, 13, 7), INK, false, 1.0)
	c.draw_set_transform(Vector2.ZERO)

## A brass pressure gauge at `p`, `r` across: its needle at `needle` 0..1 of the dial (the
## last quarter red), `crack` 0..1 breaking its glass.
static func gauge(c: CanvasItem, p: Vector2, r: float, needle: float, crack: float = 0.0) -> void:
	c.draw_circle(p, r + 2.0, BRASS)
	c.draw_circle(p, r, Color("efe6cf"))
	c.draw_arc(p, r - 2.0, PI * 0.75 + PI * 1.5 * 0.75, PI * 2.25, 8, RED, 2.0)
	for k in 9:
		var d := Vector2.from_angle(PI * 0.75 + PI * 1.5 * k / 8.0)
		c.draw_line(p + d * (r - 3.0), p + d * (r - 1.0), INK, 1.0)
	var a := PI * 0.75 + PI * 1.5 * needle
	c.draw_line(p, p + Vector2.from_angle(a) * (r - 2.0), RED.darkened(0.2), 1.0)
	c.draw_circle(p, 1.5, BRASS)
	c.draw_arc(p, r + 2.0, 0.0, TAU, 24, INK, 1.0)
	if crack > 0.0:
		for k in 4:
			var d := Vector2.from_angle(k * 1.7 + 0.4)
			c.draw_line(p + d * 2.0, p + d * (2.0 + (r - 2.0) * crack), Color(INK, 0.8), 1.0)

## A steel block with a hazard band (a drop hammer's ram or a blast door's half).
static func plate(c: CanvasItem, r: Rect2, band: float = 0.0, phase: float = 0.0) -> void:
	c.draw_rect(r, STEEL_DARK)
	c.draw_rect(Rect2(r.position, Vector2(r.size.x, 1)), STEEL)
	c.draw_rect(Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), IRON)
	if band > 0.0:
		hazard(c, Rect2(r.position + Vector2(2, (r.size.y - band) * 0.5), Vector2(r.size.x - 4, band)), phase)
	for x in [r.position.x + 2, r.end.x - 3]:
		rect(c, x, r.position.y + 2, 1, 1, STEEL_LIGHT)
		rect(c, x, r.end.y - 3, 1, 1, STEEL_LIGHT)

## A pin of glass (Glassjaw's) at `p`, glowing pale blue; `wood` 0..1 turns it to plain Wood.
static func glass_pin(c: CanvasItem, p: Vector2, wood: float = 0.0, alpha: float = 1.0, size_: float = 1.4) -> void:
	var shape := PackedVector2Array([Vector2(-2,-16),Vector2(2,-16),Vector2(4,-13),Vector2(3,-9),Vector2(5,-4),Vector2(5,1),Vector2(3,3),Vector2(-3,3),Vector2(-5,1),Vector2(-5,-4),Vector2(-3,-9),Vector2(-4,-13)])
	var t := Transform2D(0.0, Vector2.ONE * size_, 0.0, p.round())
	if wood < 1.0: glow(c, p + Vector2(0, -8) * size_, 14.0 * size_, GLASS, (1.0 - wood) * alpha)
	c.draw_colored_polygon(t * shape, Color(Color(GLASS, 0.75).lerp(WOOD, wood), alpha))
	c.draw_polyline(t * (shape + PackedVector2Array([shape[0]])), Color(Color.WHITE.lerp(INK, wood), 0.8 * alpha), 1.0)
	if wood < 1.0:
		c.draw_line(t * Vector2(-2, -12), t * Vector2(-2, -3), Color(Color.WHITE, 0.8 * (1.0 - wood) * alpha), 1.0)
	if wood > 0.0:
		for k in 3: # the grain coming through
			c.draw_line(t * Vector2(-3 + k * 2.5, -12), t * Vector2(-3 + k * 2.5 + 0.5, 1), Color(Color("6e4826"), wood * alpha), 1.0)
