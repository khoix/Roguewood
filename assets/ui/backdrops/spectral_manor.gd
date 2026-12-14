extends "res://assets/ui/backdrops/backdrop_base.gd"
## E22-L05 (Claude, W19-11): the Spectral League's backdrop, the manor's snowbound
## grounds at midnight beyond the alley. All original, drawn in code. Layers, far to near:
## - a midnight sky, indigo above a pale teal horizon haze, a full moon high to one side;
##   later Divisions are deeper in the night, with more stars;
## - the manor along the skyline: gables and a tower, a few windows lit by cold candles;
## - bare black trees and leaning gravestones in the side zones, under snow;
## - will-o'-the-wisps drifting slowly over the snow, and a light snowfall.
## The Championship hangs an aurora of pale teal and violet over the manor.
## No strobe in any mode; under `reduced` (reduced motion, or reduced flash) it holds still.
const SKY_TOP := Color("05070f")
const SKY_MID := Color("121a38")
const HAZE := Color("2a4a58")
const MOON := Color("e6eef2")
const MANOR := Color("0b0f1a")
const MANOR_EDGE := Color("2a3448")
const WINDOW := Color("9fe8ff")
const TREE := Color("080a10")
const STONE := Color("4a5260")
const SNOW := Color("c8d8e4")
const GROUND := Color("1a2230")
const WISP := Color("8ff0dc")
const AURORA_A := Color("5fe0c0")
const AURORA_B := Color("a68cff")

func paint(c: CanvasItem, s: Vector2, t: float) -> void:
	var w := s.x
	var h := s.y
	var hz := floorf(h * horizon)
	var night := 1.0 if championship else (division - 1) / 7.0
	var top := floorf(h * sky_top)
	bands(c, w, 0.0, hz * 0.6, SKY_TOP, SKY_MID, 8)
	bands(c, w, hz * 0.6, hz, SKY_MID, HAZE.lerp(SKY_MID, night * 0.5), 10)
	for i in int(10 + night * 40):
		px(c, rnd(i, 71.0) * w, top + rnd(i, 72.0) * (hz - top) * 0.6, 1, 1, Color(MOON, 0.2 + 0.5 * rnd(i, 73.0)))
	var moon := Vector2(w * 0.8, top + (hz - top) * 0.28)
	glow(c, moon, 18.0, MOON, 0.6)
	c.draw_circle(moon, 7.0, MOON)
	c.draw_circle(moon + Vector2(-2, 1), 1.5, Color("b8c4cc"))
	if championship:
		for k in 24: # an aurora's slow curtain over the manor
			var x := w * (0.15 + 0.7 * k / 23.0)
			var sway := 0.0 if t == 0.0 else sin(t * 0.3 + k * 0.5) * 2.0
			var top_y := top + (hz - top) * (0.18 + 0.08 * sin(k * 0.7)) + sway
			px(c, x, top_y, maxf(1.0, w * 0.03), (hz - top_y) * 0.45, Color(AURORA_A.lerp(AURORA_B, k / 23.0), 0.18))
	# The manor: a long roof with gables and one tower behind the lane.
	var eave := hz - 12.0
	px(c, w * 0.22, eave, w * 0.56, hz - eave + 1, MANOR)
	for k in 5:
		var x := w * (0.26 + 0.12 * k)
		var gw := 10.0 + 4.0 * rnd(k, 74.0)
		var gh := 8.0 + 6.0 * rnd(k, 75.0)
		c.draw_colored_polygon(PackedVector2Array([Vector2(x - gw * 0.5, eave), Vector2(x, eave - gh), Vector2(x + gw * 0.5, eave)]), MANOR)
		px(c, x - 1, eave - gh, 2, 1, SNOW)
		if rnd(k, 76.0) < 0.35 + night * 0.4:
			px(c, x - 1, eave + 3, 2, 3, Color(WINDOW, 0.75))
	var tower := Vector2(w * 0.62, eave - 26.0)
	px(c, tower.x - 4, tower.y, 8, eave - tower.y, MANOR)
	c.draw_colored_polygon(PackedVector2Array([Vector2(tower.x - 5, tower.y), Vector2(tower.x, tower.y - 10), Vector2(tower.x + 5, tower.y)]), MANOR)
	px(c, tower.x - 1, tower.y + 6, 2, 3, Color(WINDOW, 0.85))
	px(c, w * 0.22, eave, w * 0.56, 1, MANOR_EDGE)
	# The ground: snow over the grounds.
	px(c, 0, hz, w, h - hz, GROUND)
	bands(c, w, hz, hz + 6, SNOW.darkened(0.45), GROUND, 4)
	for i in 70:
		px(c, rnd(i, 77.0) * w, hz + 2 + rnd(i, 78.0) * (h - hz), 1, 1, Color(SNOW, 0.35))
	# Bare trees and leaning gravestones in the side zones.
	for side in [0, 1]:
		for k in 3:
			var x := (w * (0.05 + 0.08 * k)) if side == 0 else (w * (0.95 - 0.08 * k))
			var base := hz + 4.0 + k * 9.0
			var tall := 24.0 + k * 8.0
			px(c, x, base - tall, 1 + k, tall, TREE)
			for b in 4:
				var by := base - tall * (0.45 + 0.13 * b)
				var dir := -1.0 if (b + side) % 2 == 0 else 1.0
				c.draw_line(Vector2(x, by), Vector2(x + dir * (6.0 + b * 2.0), by - 5.0 - b), TREE, 1.0)
		for k in 4:
			var x := (w * (0.12 + 0.06 * k)) if side == 0 else (w * (0.88 - 0.06 * k))
			var y := hz + 8.0 + k * 11.0
			var lean := (rnd(k + side * 4, 79.0) - 0.5) * 3.0
			c.draw_colored_polygon(PackedVector2Array([Vector2(x - 3, y), Vector2(x - 3 + lean, y - 7), Vector2(x + lean, y - 9), Vector2(x + 3 + lean, y - 7), Vector2(x + 3, y)]), STONE)
			px(c, x - 3 + lean, y - 8, 6, 1, SNOW)
	# Will-o'-the-wisps drifting over the snow.
	for k in 6:
		var drift := 0.0 if t == 0.0 else t * 0.15
		var x := fposmod(rnd(k, 80.0) + drift * (0.3 + 0.4 * rnd(k, 81.0)), 1.0) * w
		var y := hz + 6.0 + rnd(k, 82.0) * (h - hz) * 0.5 + (0.0 if t == 0.0 else sin(t * 0.9 + k) * 2.0)
		if absf(x / w - 0.5) < 0.18: continue # not over the lane
		glow(c, Vector2(x, y), 5.0, WISP, 0.7)
		px(c, x, y, 1, 1, Color(WISP, 0.95))
	# A light snowfall.
	for i in 40:
		var fall := 0.0 if t == 0.0 else t * (8.0 + 6.0 * rnd(i, 83.0))
		var y := fposmod(rnd(i, 84.0) * h + fall, h - top) + top
		var x := rnd(i, 85.0) * w + (0.0 if t == 0.0 else sin(t * 0.7 + i) * 2.0)
		px(c, x, y, 1, 1, Color(SNOW, 0.55))
