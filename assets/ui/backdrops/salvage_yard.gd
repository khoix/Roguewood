extends "res://assets/ui/backdrops/backdrop_base.gd"
## UI-A8 standard, Salvage (Claude, 2026-11-30): the scrapyard at night beyond the
## alley. All original, drawn in code. Layers, far to near:
## - a smoggy sky over a sodium glow at the horizon; later Divisions are later at night,
##   and a few stars come through;
## - the far junk heaps along the skyline, with the odd car shape and a gantry;
## - two lattice cranes in the side zones, their jibs swinging slowly, each with a
##   steady red warning lamp; one carries a hanging car on its cable;
## - near stacks of crushed cars under sodium lamps, the light pooling on the gravel;
## - a gravel yard with tyre tracks receding toward the alley.
## Division by Division the yard gets busier (a welding arc's glow in the sheds from
## Division 3, the furnace's glow from Division 6); the Championship lights the yard
## with floodlights and lets slow showers of sparks rise. No strobe in any mode; under
## `reduced` (reduced motion, or reduced flash) everything holds still.
const SKY_TOP := Color("0b0d10")
const SKY_MID := Color("1c1b1a")
const SMOG := Color("4a3424")
const SODIUM := Color("ffae4a")
const HEAP := Color("17130f")
const HEAP_EDGE := Color("2a221b")
const STEEL := Color("5a6266")
const RUST := Color("8a4422")
const CRANE := Color("2b2622")
const GROUND := Color("15110d")
const WARN := Color("ff4a3a")
const ARC := Color("9fd8ff")
const GOLD := Color("f2c46a")

func paint(c: CanvasItem, s: Vector2, t: float) -> void:
	var w := s.x
	var h := s.y
	var hz := floorf(h * horizon)
	var night := 1.0 if championship else (division - 1) / 7.0
	var glow_color: Color = GOLD if championship else SODIUM
	# Sky: smoke over a sodium glow, darker later at night.
	bands(c, w, 0.0, hz * 0.55, SKY_TOP, SKY_MID, 8)
	bands(c, w, hz * 0.55, hz, SKY_MID, SMOG.lerp(Color("2a2018"), night * 0.6), 10)
	for i in int(10 + night * 30):
		px(c, rnd(i, 41.0) * w, rnd(i, 42.0) * hz * 0.45, 1, 1, Color(Color("c8c2b4"), 0.2 + 0.3 * rnd(i, 43.0)))
	# Smoke drifting slowly across the low sky.
	for k in 3:
		var y := floorf(hz * (0.5 + 0.12 * k))
		var length := 60.0 + rnd(k, 44.0) * 60.0
		var x := fposmod(rnd(k, 45.0) * w + t * (0.8 + k * 0.4), w + length) - length
		px(c, x, y, length, 2, Color(Color("6a5a4a"), 0.10))
		px(c, x + 8, y - 1, length - 16, 1, Color(Color("6a5a4a"), 0.07))
	# The far junk heaps: a lumpy ridge, lower behind the lane, with a few car shapes.
	for x in range(0, int(w), 2):
		var centre := absf(x / w - 0.5) * 2.0
		var top := hz - 4.0 - centre * 16.0 - 5.0 * sin(x * 0.05 + 0.7) - 3.0 * sin(x * 0.17) - 2.0 * rnd(x, 46.0)
		px(c, x, top, 2, hz - top + 1, HEAP)
		px(c, x, top, 2, 1, HEAP_EDGE)
	for k in 6:
		var cx := w * (0.06 + 0.17 * k + 0.04 * rnd(k, 47.0))
		var cy := hz - 10.0 - absf(cx / w - 0.5) * 22.0
		_car(c, Vector2(cx, cy), 12.0, HEAP_EDGE)
	# The sheds' windows: a welding arc from Division 3, the furnace from Division 6.
	if division >= 3 or championship:
		var at := Vector2(w * 0.38, hz - 6.0)
		var pulse := 1.0 if t == 0.0 else 0.75 + 0.25 * sin(t * 1.7)
		glow(c, at, 14.0, ARC, pulse)
		px(c, at.x - 2, at.y - 1, 4, 2, Color(ARC, 0.8))
	if division >= 6 or championship:
		var at := Vector2(w * 0.6, hz - 5.0)
		var pulse := 1.0 if t == 0.0 else 0.8 + 0.2 * sin(t * 0.6 + 1.0)
		glow(c, at, 18.0, Color("ff6a2a"), pulse)
		px(c, at.x - 4, at.y - 2, 8, 3, Color(Color("ff8a3a"), 0.7))
	# The yard: gravel with tyre tracks receding toward the alley.
	bands(c, w, hz, h, GROUND, Color("0a0806"), 6)
	for k in 30:
		px(c, rnd(k, 48.0) * w, hz + 2 + rnd(k, 49.0) * (h - hz), 1, 1, Color(STEEL, 0.25))
	for side in [-1.0, 1.0]:
		c.draw_line(Vector2(w * 0.5 + side * 4.0, hz), Vector2(w * 0.5 + side * w * 0.22, h), Color(Color("0a0806"), 0.8), 2.0)
	px(c, 0, hz, w, 1, Color(glow_color, 0.25 * (1.0 - night * 0.5)))
	# Two cranes in the side zones, jibs swinging slowly, lamps steady.
	for side in [0, 1]:
		_crane(c, Vector2(w * (0.22 if side == 0 else 0.78), hz), h, side, t)
	# Near stacks of crushed cars under sodium lamps.
	for side in [0, 1]:
		var base := Vector2(w * (0.12 if side == 0 else 0.88), hz + 2.0)
		for row in 3:
			for k in 2 - (row / 2):
				var at := base + Vector2((k - 0.5) * 15.0 + row * (2.0 if side == 0 else -2.0), -7.0 - row * 7.0)
				_cube(c, at, 7.0, row + k + side)
		var lamp := base + Vector2(16.0 if side == 0 else -16.0, -28.0)
		px(c, lamp.x, lamp.y, 1, 28, CRANE)
		px(c, lamp.x - 2, lamp.y - 1, 5, 2, Color(glow_color, 0.9))
		glow(c, lamp + Vector2(0, 2), 14.0, glow_color, 1.0)
		glow(c, base + Vector2(16.0 if side == 0 else -16.0, 1.0), 12.0, glow_color, 0.6)
	# The Championship: floodlights from the gantry and slow showers of sparks.
	if championship:
		for side in [0, 1]:
			var origin := Vector2(w * (0.33 if side == 0 else 0.67), hz - 18.0)
			var dir := Vector2.from_angle(-PI / 2.0 + (-0.5 if side == 0 else 0.5))
			var normal := dir.orthogonal()
			c.draw_colored_polygon(PackedVector2Array([origin - normal, origin + dir * h * 0.5 - normal * 16.0, origin + dir * h * 0.5 + normal * 16.0, origin + normal]), Color(GOLD, 0.05))
		if t > 0.0:
			for k in 12:
				var age := fposmod(t / 4.0 + k / 12.0, 1.0)
				var root := Vector2(w * (0.3 + 0.4 * rnd(k, 50.0)), hz - 8.0)
				var p := root + Vector2((rnd(k, 51.0) - 0.5) * 30.0 * age, -age * hz * 0.5 + age * age * hz * 0.2)
				px(c, p.x, p.y, 1, 1, Color(GOLD if k % 2 else SODIUM, 0.8 * (1.0 - age)))

## A lattice crane: a mast of crossed struts, a jib swinging slowly about its top, a
## steady red lamp at the tip, and a crushed car on the cable of the left one.
func _crane(c: CanvasItem, foot: Vector2, h: float, side: int, t: float) -> void:
	var tall := floorf(h * 0.28)
	var top := foot - Vector2(0, tall)
	px(c, foot.x - 3, top.y, 1, tall, CRANE)
	px(c, foot.x + 2, top.y, 1, tall, CRANE)
	for y in range(int(top.y), int(foot.y), 5):
		c.draw_line(Vector2(foot.x - 3, y), Vector2(foot.x + 2, y + 5), CRANE, 1.0)
	var swing := 0.0 if t == 0.0 else sin(t * 0.18 + side * 2.4) * 0.35
	var reach := h * 0.16
	var tip := top + Vector2(cos(swing) * reach * (1.0 if side == 0 else -1.0), -2.0)
	var tail := top - (tip - top) * 0.35
	c.draw_line(tail, tip, CRANE, 2.0)
	px(c, tail.x - 2, tail.y - 1, 4, 4, CRANE) # the counterweight
	glow(c, tip, 5.0, WARN, 1.0)
	px(c, tip.x, tip.y - 1, 1, 1, WARN)
	if side == 0:
		var hang := tip + Vector2(0, h * 0.08)
		c.draw_line(tip, hang, Color(CRANE, 0.9), 1.0)
		_car(c, hang + Vector2(0, 3), 9.0, RUST.darkened(0.3))

## A car's side as a silhouette, `long` wide.
func _car(c: CanvasItem, at: Vector2, long: float, color: Color) -> void:
	px(c, at.x - long * 0.5, at.y - 2, long, 3, color)
	px(c, at.x - long * 0.25, at.y - 4, long * 0.5, 2, color)

## A crushed car: a cube in a rust or paint colour, with a darker band and a shine.
func _cube(c: CanvasItem, at: Vector2, size: float, k: int) -> void:
	var colours := [RUST, Color("4a5a6a"), Color("6a5a2a"), Color("5a3a4a"), STEEL]
	var col: Color = colours[k % colours.size()].darkened(0.35)
	px(c, at.x - size, at.y - size * 0.5, size * 2.0, size, col)
	px(c, at.x - size, at.y - 1, size * 2.0, 2, col.darkened(0.4))
	px(c, at.x - size + 1, at.y - size * 0.5, size * 2.0 - 2, 1, col.lightened(0.25))
