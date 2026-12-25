extends "res://assets/ui/backdrops/backdrop_base.gd"
## E22-L07 (Claude, W21-15): the Nature League's backdrop, the wood that has grown up round
## the old alley. All original, drawn in code. Layers, far to near:
## - a dusk sky over a glow through the trees, its colours those of the Division's room
##   (YEAR): ivy and ferns, rain, the stream, mushrooms, the hives, the orchard, frost;
## - two rows of far trunks and their canopy along the skyline;
## - in the side zones, near trees with roots, ferns and a pair of toadstools;
## - leaves drifting down (rain in Division 3, snow in Division 8) and a few fireflies.
## The Championship is the great tree's clearing: gold light in shafts and lanterns lit.
## No strobe in any mode; under `reduced` (reduced motion, or reduced flash) it holds still.
const BARK := Color("2e2116")
const BARK_EDGE := Color("644a32")
const EARTH := Color("222a16")
const STONE := Color("3a4038")
const FIREFLY := Color("f4e68a")
const CAP := Color("a8502c")
const CAP_SPOT := Color("e8d8b8")
const STEM := Color("c8b898")
const LANTERN := Color("ffc860")
## Each Division's hour and weather: [sky, glow through the trees, canopy, leaf, what falls].
const YEAR := [
	[Color("0c1814"), Color("6a7a34"), Color("16281a"), Color("6fa048"), "leaf"], # 1: the ivied door
	[Color("0e1a14"), Color("8a8a3c"), Color("1a3018"), Color("8cc04c"), "leaf"], # 2: ferns under a hole in the roof
	[Color("10161a"), Color("4a5a5c"), Color("16221c"), Color("4e7a44"), "rain"], # 3: rain through the rafters
	[Color("101a18"), Color("9a9a58"), Color("1c2c1c"), Color("7aa050"), "leaf"], # 4: the stream and the bridge
	[Color("100f14"), Color("6a4a2c"), Color("1a1c18"), Color("8a7a3c"), "leaf"], # 5: the mushroom cellar
	[Color("160f0a"), Color("a8621c"), Color("2a1e10"), Color("d8962c"), "leaf"], # 6: the hives
	[Color("160e0c"), Color("9a4a1c"), Color("30180e"), Color("d87428"), "leaf"], # 7: the autumn orchard
	[Color("0e141e"), Color("5a7088"), Color("1c2630"), Color("a8c0d0"), "snow"], # 8: the frosted arbour
	[Color("14160c"), Color("d8a83c"), Color("2a2a12"), Color("e0b440"), "leaf"], # the great tree
]

func paint(c: CanvasItem, s: Vector2, t: float) -> void:
	var w := s.x
	var h := s.y
	var hz := floorf(h * horizon)
	var top := floorf(h * sky_top)
	var hour: Array = YEAR[8 if championship else clampi(division, 1, 8) - 1]
	var sky: Color = hour[0]
	var light: Color = hour[1]
	var canopy: Color = hour[2]
	var leaf: Color = hour[3]
	bands(c, w, 0.0, hz * 0.5, sky.darkened(0.35), sky, 8)
	bands(c, w, hz * 0.5, hz, sky, light.lerp(sky, 0.25), 10)
	if championship: # the clearing's light, in slow shafts between the trunks
		for k in 5:
			var at := w * (0.14 + 0.18 * k)
			var lean := h * 0.09
			c.draw_colored_polygon(PackedVector2Array([Vector2(at, top), Vector2(at + w * 0.05, top), Vector2(at + w * 0.07 - lean, hz), Vector2(at - lean, hz)]), Color(LANTERN, 0.10 + 0.05 * rnd(k, 140.0)))
	# The far wood: two rows of trunks, the back row paler in the glow, and their crowns.
	for row in 2:
		var tone := light.lerp(canopy, 0.4 + row * 0.4)
		for k in 16:
			var x := w * (k + 0.2 + 0.6 * rnd(k, 141.0 + row)) / 16.0
			var wide := 1.0 + row + floorf(rnd(k, 143.0 + row) * 2.0)
			px(c, x, hz * (0.42 + 0.06 * row), wide, hz * (0.58 - 0.06 * row) + 1, tone)
		for k in 22:
			var at := Vector2(w * (k + rnd(k, 145.0 + row)) / 21.0, hz * (0.36 + 0.08 * row) + rnd(k, 147.0 + row) * hz * 0.10)
			if at.y < top + 3.0: at.y = top + 3.0
			c.draw_circle(at.floor(), hz * (0.075 + 0.03 * rnd(k, 149.0 + row)), tone)
	for k in 60: # leaves catching the light along the crowns
		var x := rnd(k, 151.0) * w
		px(c, x, hz * (0.34 + 0.24 * rnd(k, 152.0)), 1, 1, Color(leaf, 0.25 + 0.4 * rnd(k, 153.0)))
	# The forest floor.
	px(c, 0, hz, w, h - hz, EARTH)
	bands(c, w, hz, hz + 14, light.darkened(0.5), EARTH, 6)
	for i in 150:
		var y := hz + 2 + rnd(i, 155.0) * (h - hz)
		px(c, rnd(i, 154.0) * w, y, 1 + int(rnd(i, 156.0) > 0.7), 1, Color(leaf if i % 3 != 0 else STONE, 0.35 + 0.35 * rnd(i, 157.0)))
	# The near trees, ferns and toadstools beside the lane.
	for side: float in [-1.0, 1.0]:
		for k in 2:
			var foot := Vector2(w * 0.5 + side * w * (0.33 + 0.12 * k), hz + 9.0 + k * 20.0)
			_tree(c, foot, 2.0 + k * 1.5, top, canopy, leaf, k + (0 if side < 0.0 else 5))
		for k in 4:
			var at := Vector2(w * 0.5 + side * w * (0.29 + 0.18 * rnd(k, 158.0 + side)), hz + 18.0 + k * (h - hz) * 0.16)
			_fern(c, at, 5.0 + k * 1.8, leaf.lerp(EARTH, 0.15), t, k + side)
		var spot := Vector2(w * 0.5 + side * w * 0.44, hz + 44.0)
		if spot.y < h - 8.0:
			for k in 2:
				var stalk := spot + Vector2(k * 6.0 * side, k * 3.0)
				px(c, stalk.x, stalk.y - 4, 2, 4, STEM)
				px(c, stalk.x - 2, stalk.y - 6, 6, 2, CAP)
				px(c, stalk.x - 1, stalk.y - 7, 4, 1, CAP)
				px(c, stalk.x, stalk.y - 6, 1, 1, CAP_SPOT)
		if championship: # a lantern in the near tree
			var lamp := Vector2(w * 0.5 + side * w * 0.38, maxf(top + 12.0, hz * 0.6))
			px(c, lamp.x, lamp.y - 6, 1, 6, BARK_EDGE)
			glow(c, lamp + Vector2(1, 2), 9.0, LANTERN, 1.2)
			px(c, lamp.x - 1, lamp.y, 3, 4, LANTERN)
	_fall(c, s, hz, top, leaf, String(hour[4]), t)
	for k in 8: # fireflies, slow, and never over the lane
		var beat := 0.7 if t == 0.0 else 0.4 + 0.3 * sin(t * (0.6 + 0.3 * rnd(k, 160.0)) + k)
		var at := Vector2(rnd(k, 161.0) * w, hz + (rnd(k, 162.0) - 0.25) * hz * 0.5)
		if t != 0.0: at += Vector2(sin(t * 0.3 + k) * 5.0, cos(t * 0.23 + k * 2.0) * 3.0)
		if absf(at.x / w - 0.5) < 0.22: continue
		px(c, at.x, at.y, 1, 1, Color(FIREFLY, beat))

## A near tree: a trunk to the top of the screen, spreading roots, a bough of leaves.
func _tree(c: CanvasItem, foot: Vector2, half: float, top: float, canopy: Color, leaf: Color, n: int) -> void:
	if foot.y <= top + 8.0: return # the camera is down among the pins: the wood is above the screen
	c.draw_colored_polygon(PackedVector2Array([Vector2(foot.x - half, top), Vector2(foot.x + half, top), Vector2(foot.x + half + 1.0, foot.y - 5.0),
		Vector2(foot.x + half * 2.6, foot.y), Vector2(foot.x - half * 2.6, foot.y), Vector2(foot.x - half - 1.0, foot.y - 5.0)]), BARK)
	px(c, foot.x - half, top, 1, foot.y - 5.0 - top, BARK_EDGE)
	for k in 5: # knots and bark
		px(c, foot.x - half + 1 + rnd(k, 163.0 + n) * half * 1.5, top + rnd(k, 164.0 + n) * (foot.y - top), 1, 3, BARK_EDGE)
	for k in 9:
		var at := Vector2(foot.x + (rnd(k, 165.0 + n) - 0.5) * half * 9.0, top + 2.0 + rnd(k, 166.0 + n) * half * 4.0)
		c.draw_circle(at.floor(), 2.0 + half * 0.9 * rnd(k, 167.0 + n), canopy)
		px(c, at.x, at.y - 1, 2, 1, Color(leaf, 0.7))

## A fern: a fan of arching fronds, stirred a little by the air.
func _fern(c: CanvasItem, at: Vector2, size: float, color: Color, t: float, n: float) -> void:
	var sway := 0.0 if t == 0.0 else sin(t * 0.7 + n * 1.7) * 0.06
	for k in 5:
		var lean := (k - 2) * 0.55 + sway
		var last := at
		for step in 4:
			var reach := size * (step + 1) / 4.0
			var next := at + Vector2(sin(lean * (0.6 + step * 0.22)) * reach, -cos(lean * (0.5 + step * 0.35)) * reach)
			c.draw_line(last.floor(), next.floor(), color.lightened(step * 0.07), 1.0)
			last = next

## What the season drops beside the lane: leaves, rain or snow.
func _fall(c: CanvasItem, s: Vector2, hz: float, top: float, leaf: Color, kind: String, t: float) -> void:
	var speed := {"rain": 1.1, "snow": 0.09}.get(kind, 0.07) as float
	for k in (26 if kind != "leaf" else 12):
		var life := fposmod(t * speed * (0.8 + 0.5 * rnd(k, 170.0)) + rnd(k, 171.0), 1.0)
		var x := rnd(k, 172.0) * s.x
		var y := top + life * (hz * 1.35 - top)
		if kind != "rain" and t != 0.0: x += sin(t * 0.8 + k) * 4.0
		if absf(x / s.x - 0.5) < 0.2: continue
		match kind:
			"rain": px(c, x, y, 1, 4, Color("9ab0b8", 0.35))
			"snow": px(c, x, y, 1, 1, Color("e4eef4", 0.7))
			_: px(c, x, y, 2 if fposmod(life * 9.0, 1.0) < 0.5 else 1, 1, Color(leaf, 0.85))
