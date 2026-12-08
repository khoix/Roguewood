extends "res://assets/ui/backdrops/backdrop_base.gd"
## E22-L04 (Claude, 2026-12-08): the Royal League's backdrop, the palace grounds at
## dusk beyond the alley. All original, drawn in code. Layers, far to near:
## - a dusk sky, plum above a gold horizon; later Divisions are later in the evening,
##   and the stars come out;
## - the palace along the skyline: towers with gold-capped domes and lit windows, and
##   pennants on the towers moving slowly;
## - clipped hedges and cone topiaries in the side zones;
## - lanterns on posts lining a gravel walk toward the alley.
## The Championship hangs a crown of lights over the palace and sends slow lanterns up.
## No strobe in any mode; under `reduced` (reduced motion, or reduced flash) it holds still.
const SKY_TOP := Color("150b1e")
const SKY_MID := Color("3a1638")
const DUSK := Color("b0683a")
const PALACE := Color("1c1020")
const PALACE_EDGE := Color("3a2030")
const WINDOW := Color("ffd58a")
const GOLD := Color("e6b84a")
const HEDGE := Color("12221a")
const HEDGE_LIT := Color("1f3a2a")
const GROUND := Color("1a1214")
const LANTERN := Color("ffcf6a")
const PENNANT := Color("8f1d2c")

func paint(c: CanvasItem, s: Vector2, t: float) -> void:
	var w := s.x
	var h := s.y
	var hz := floorf(h * horizon)
	var evening := 1.0 if championship else (division - 1) / 7.0
	bands(c, w, 0.0, hz * 0.55, SKY_TOP, SKY_MID, 8)
	bands(c, w, hz * 0.55, hz, SKY_MID, DUSK.lerp(Color("5a2a3a"), evening * 0.7), 10)
	for i in int(6 + evening * 34):
		px(c, rnd(i, 61.0) * w, rnd(i, 62.0) * hz * 0.5, 1, 1, Color(Color("f2e6d8"), 0.2 + 0.4 * rnd(i, 63.0)))
	# The palace: a long wall with towers, lower behind the lane.
	var wall_top := hz - 10.0
	px(c, 0, wall_top, w, hz - wall_top + 1, PALACE)
	px(c, 0, wall_top, w, 1, PALACE_EDGE)
	for k in 7:
		var x := w * (0.05 + 0.15 * k)
		var centre := absf(x / w - 0.5) * 2.0
		var tall := 18.0 + 10.0 * rnd(k, 64.0) + (1.0 - centre) * 6.0
		var tw := 8.0 + 4.0 * rnd(k, 65.0)
		px(c, x - tw * 0.5, wall_top - tall, tw, tall, PALACE)
		px(c, x - tw * 0.5, wall_top - tall, tw, 1, PALACE_EDGE)
		c.draw_circle(Vector2(x, wall_top - tall), tw * 0.5, PALACE)
		px(c, x, wall_top - tall - tw * 0.5 - 3, 1, 3, GOLD)
		var wave := 0.0 if t == 0.0 else sin(t * 0.8 + k) * 1.0
		px(c, x + 1, wall_top - tall - tw * 0.5 - 3, 4, 2 + roundf(wave * 0.5), PENNANT)
		for j in 3: # lit windows, more as the evening deepens
			if rnd(k * 3 + j, 66.0) < 0.4 + evening * 0.5:
				px(c, x - 1, wall_top - tall + 4 + j * 5, 2, 2, Color(WINDOW, 0.85))
	for x in range(4, int(w), 9): # the long wall's windows
		if rnd(x, 67.0) < 0.3 + evening * 0.4:
			px(c, x, wall_top + 3, 1, 2, Color(WINDOW, 0.7))
	if championship:
		var at := Vector2(w * 0.5, wall_top - 34.0)
		glow(c, at, 14.0, GOLD, 1.0)
		for k in 5: # a crown of lights over the palace
			var a := PI + k * PI / 4.0
			px(c, at.x + cos(a) * 12.0, at.y + sin(a) * 6.0, 2, 2, WINDOW)
		for k in 10: # lanterns rising slowly
			var age := fposmod(t / 6.0 + k / 10.0, 1.0)
			var p := Vector2(w * (0.2 + 0.6 * rnd(k, 68.0)), hz - age * hz * 0.6)
			px(c, p.x, p.y, 1, 2, Color(LANTERN, 0.8 * (1.0 - age)))
	# The ground: gravel walks under the lanterns.
	px(c, 0, hz, w, h - hz, GROUND)
	for i in 50:
		px(c, rnd(i, 69.0) * w, hz + 2 + rnd(i, 70.0) * (h - hz), 1, 1, Color(Color("4a3a3a"), 0.5))
	# Hedges and cone topiaries in the side zones.
	for side in [0, 1]:
		for k in 4:
			var x := (w * (0.04 + 0.07 * k)) if side == 0 else (w * (0.96 - 0.07 * k))
			var y := hz + 6.0 + k * 10.0
			var size := 6.0 + k * 3.0
			c.draw_colored_polygon(PackedVector2Array([Vector2(x, y - size * 2.2), Vector2(x + size * 0.7, y), Vector2(x - size * 0.7, y)]), HEDGE)
			px(c, x - 1, y - size * 2.0, 1, size * 1.6, HEDGE_LIT)
			px(c, x - size * 1.6, y, size * 3.2, 3, HEDGE)
	# Lanterns on posts along the walk, their light pooled on the gravel.
	for side in [0, 1]:
		for k in 3:
			var x := (w * (0.18 + 0.06 * k)) if side == 0 else (w * (0.82 - 0.06 * k))
			var y := hz + 10.0 + k * 14.0
			var flicker := 1.0 if t == 0.0 else 0.9 + 0.1 * sin(t * 2.3 + k + side)
			px(c, x, y - 12 - k * 2, 1, 12 + k * 2, Color("2a2024"))
			glow(c, Vector2(x, y - 13 - k * 2), 6.0 + k, LANTERN, flicker)
			px(c, x - 1, y - 14 - k * 2, 3, 3, LANTERN)
			glow(c, Vector2(x, y + 2), 8.0 + k * 2, LANTERN, 0.5 * flicker)
