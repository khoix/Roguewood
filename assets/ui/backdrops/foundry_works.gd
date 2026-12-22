extends "res://assets/ui/backdrops/backdrop_base.gd"
## E22-L06 (Claude, W20-12): the Foundry League's backdrop, the iron works on the night
## shift beyond the alley. All original, drawn in code. Layers, far to near:
## - a sooty sky, near black above a furnace-red haze on the horizon; later Divisions
##   are deeper into the shift, the haze hotter;
## - the works along the skyline: a long shed with lit windows, a cupola stack and three
##   chimneys trailing smoke, a gantry crane over the yard;
## - in the side zones, slag heaps glowing at their cracks and stacked ingots under a lamp;
## - sparks rising off the heaps, and slow smoke from the chimneys.
## The Championship tips a ladle over the shed, its pour lighting the sky.
## No strobe in any mode; under `reduced` (reduced motion, or reduced flash) it holds still.
const SKY_TOP := Color("08070a")
const SKY_MID := Color("1c1418")
const HAZE := Color("5a2414")
const HAZE_HOT := Color("8a3a16")
const SHED := Color("120d0c")
const SHED_EDGE := Color("3a2a24")
const WINDOW := Color("ffb04a")
const STACK := Color("0e0b0a")
const SMOKE := Color("3a3236")
const GROUND := Color("1a1412")
const GRIT := Color("4a3a30")
const SLAG := Color("201816")
const MOLTEN := Color("ff7a1a")
const WHITE_HOT := Color("ffe0a0")
const INGOT := Color("5a5a60")
const LAMP := Color("ffd27a")

func paint(c: CanvasItem, s: Vector2, t: float) -> void:
	var w := s.x
	var h := s.y
	var hz := floorf(h * horizon)
	var shift := 1.0 if championship else (division - 1) / 7.0
	var top := floorf(h * sky_top)
	bands(c, w, 0.0, hz * 0.55, SKY_TOP, SKY_MID, 8)
	bands(c, w, hz * 0.55, hz, SKY_MID, HAZE.lerp(HAZE_HOT, shift), 10)
	for i in int(6 + (1.0 - shift) * 12): # a few stars through the smoke, fewer late in the shift
		px(c, rnd(i, 91.0) * w, top + rnd(i, 92.0) * (hz - top) * 0.5, 1, 1, Color(WHITE_HOT, 0.15 + 0.3 * rnd(i, 93.0)))
	# The works: a long shed with a saw-tooth roof behind the lane.
	var eave := hz - 10.0
	px(c, w * 0.2, eave, w * 0.6, hz - eave + 1, SHED)
	for k in 8:
		var x := w * (0.2 + 0.075 * k)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x, eave), Vector2(x + w * 0.06, eave - 6), Vector2(x + w * 0.06, eave)]), SHED)
		px(c, x + w * 0.06 - 1, eave - 6, 1, 6, SHED_EDGE)
		if rnd(k, 94.0) < 0.5 + shift * 0.4:
			px(c, x + w * 0.02, eave + 3, 3, 2, Color(WINDOW, 0.8))
	px(c, w * 0.2, eave, w * 0.6, 1, SHED_EDGE)
	# The cupola stack and three chimneys, each trailing smoke.
	var stacks := [[0.3, 22.0, 3.0], [0.38, 30.0, 2.0], [0.66, 26.0, 2.0], [0.72, 18.0, 4.0]]
	for k in stacks.size():
		var sx: float = w * stacks[k][0]
		var tall: float = stacks[k][1]
		var wide: float = stacks[k][2]
		px(c, sx, eave - tall, wide, tall, STACK)
		if k == 0: # the cupola: a glowing tap at its foot
			glow(c, Vector2(sx + 1, eave - 3), 6.0, MOLTEN, 0.8)
			px(c, sx, eave - 3, wide, 2, MOLTEN)
		for p in 6:
			var rise := float(p) + (0.0 if t == 0.0 else fposmod(t * 0.25 + k * 0.3, 1.0))
			var px_ := sx + wide * 0.5 + rise * (2.0 + k * 0.4)
			var py := eave - tall - rise * 4.0
			if py < top: continue
			c.draw_circle(Vector2(px_, py).floor(), 1.5 + rise * 0.6, Color(SMOKE, 0.5 - rise * 0.06))
	# A gantry crane across the yard, its hook over the shed.
	var gy := eave - 34.0
	if gy > top + 2:
		px(c, w * 0.24, gy, w * 0.52, 2, STACK)
		px(c, w * 0.24, gy, 2, hz - gy, STACK)
		px(c, w * 0.76 - 2, gy, 2, hz - gy, STACK)
		for k in 9:
			c.draw_line(Vector2(w * (0.24 + 0.058 * k), gy + 2), Vector2(w * (0.24 + 0.058 * (k + 1)), gy), SHED_EDGE, 1.0)
		var hook := w * (0.45 + (0.0 if t == 0.0 else sin(t * 0.15) * 0.04))
		px(c, hook, gy + 2, 1, 10, SHED_EDGE)
		px(c, hook - 1, gy + 12, 3, 2, SHED_EDGE)
	if championship: # a ladle tipped over the shed, its pour lighting the sky
		var ladle := Vector2(w * 0.55, eave - 22.0)
		glow(c, ladle + Vector2(4, 10), 22.0, MOLTEN, 1.0)
		c.draw_colored_polygon(PackedVector2Array([ladle + Vector2(-6, -4), ladle + Vector2(6, -6), ladle + Vector2(8, 4), ladle + Vector2(-4, 6)]), STACK)
		px(c, ladle.x + 6, ladle.y - 1, 2, 16, MOLTEN)
		px(c, ladle.x + 6, ladle.y - 1, 1, 16, WHITE_HOT)
	# The yard: grit under the night shift.
	px(c, 0, hz, w, h - hz, GROUND)
	bands(c, w, hz, hz + 6, HAZE.darkened(0.5), GROUND, 4)
	for i in 70:
		px(c, rnd(i, 95.0) * w, hz + 2 + rnd(i, 96.0) * (h - hz), 1, 1, Color(GRIT, 0.6))
	# Slag heaps glowing at their cracks, and stacked ingots under a cage lamp.
	for side in [0, 1]:
		for k in 2:
			var cx := (w * (0.08 + 0.1 * k)) if side == 0 else (w * (0.92 - 0.1 * k))
			var base := hz + 10.0 + k * 14.0
			var r := 10.0 + k * 5.0
			c.draw_colored_polygon(PackedVector2Array([Vector2(cx - r, base), Vector2(cx - r * 0.5, base - r * 0.6), Vector2(cx, base - r * 0.8), Vector2(cx + r * 0.6, base - r * 0.5), Vector2(cx + r, base)]), SLAG)
			for crack in 3:
				var at := Vector2(cx + (rnd(crack + k * 3 + side * 9, 97.0) - 0.5) * r, base - 2.0 - rnd(crack + k, 98.0) * r * 0.4)
				var pulse := 1.0 if t == 0.0 else 0.75 + 0.25 * sin(t * 1.3 + crack + k)
				px(c, at.x, at.y, 2, 1, Color(MOLTEN, 0.9 * pulse))
		var lx := w * 0.04 if side == 0 else w * 0.96
		var ly := hz + 40.0
		if ly < h - 6:
			for row in 3:
				for col in 3 - row:
					px(c, lx - 6 + col * 4 + row * 2, ly - row * 2, 3, 2, INGOT)
			px(c, lx, ly - 22, 1, 16, STACK)
			glow(c, Vector2(lx, ly - 22), 6.0, LAMP, 0.8)
			px(c, lx - 1, ly - 23, 3, 2, LAMP)
	# Sparks rising off the heaps (never over the lane).
	for k in 10:
		var life := 0.0 if t == 0.0 else fposmod(t * (0.3 + 0.2 * rnd(k, 99.0)) + rnd(k, 100.0), 1.0)
		var x := rnd(k, 101.0) * w + life * 4.0
		if absf(x / w - 0.5) < 0.2: continue
		var y := hz + 4.0 + rnd(k, 102.0) * (h - hz) * 0.4 - life * 18.0
		px(c, x, y, 1, 1, Color(WHITE_HOT if life < 0.3 else MOLTEN, 0.9 - life * 0.6))
