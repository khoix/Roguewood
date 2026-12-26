extends RefCounted
## STAGES (owner, 2026-12-25: "The stage alongside the lane in the images looks a lot like
## all the other stages ... that needs to be corrected"): what stands beside the lane in the
## Royal, Spectral, Foundry and Nature Leagues. Until now all four wore the House's rail,
## lantern posts and planters in other colours. Each has its own edge, lights, floor and
## hangings now, and in every Division the things from that Division's painted room
## (assets/leagues/*/environment.gd) stand along both shoulders, so no two rooms look alike:
## - **Nature:** logs, a creek, a fence or brambles along the edge, trees beyond it.
##   1 signposts, 2 ferns, 3 rain buckets, 4 mossy falls, 5 toadstools, 6 hives, 7 apple
##   trees, 8 frosted briar arches; the Championship, the great oak's roots.
## - **Royal:** velvet ropes on gilt posts, and candelabra.
##   1 marble pillars, 2 treasure chests, 3 velvet chairs, 4 easels, 5 banners, 6 mirrors,
##   7 bookcases, 8 crowns on cushions; the Championship, golden thrones.
## - **Spectral:** an iron fence, and candles that hang in the air.
##   1 chairs under dust sheets, 2 piles of books, 3 tarnished mirrors, 4 frozen palms,
##   5 séance tables, 6 organ pipes, 7 stopped clocks, 8 bells; the Championship, ice.
## - **Foundry:** a pipe with red valves, and braziers.
##   1 brick piers and time clocks, 2 pattern shelves, 3 cupola furnaces, 4 rollers, 5 slag,
##   6 boilers, 7 racks of glowing pins, 8 blast doors; the Championship, crucibles and a
##   channel of molten iron.
## Boxes only, drawn into the alley's own merged meshes (alley_interior.gd); cosmetic.
const Lane = preload("res://src/simulation/lane_spec.gd")
const LEAGUES := ["royal", "spectral", "foundry", "nature"]
const HALF := 1.9 # the shoulder's outer edge, AlleyInterior.STEM_HALF
const END := -16.0 # its far end, AlleyInterior.CROSS_FRONT
const ROOF := 6.0
## The room's own light on every piece (the lane's is cool): candlelight, moonlight, fire, sun.
const LIFT := {"royal": Vector3(0.62, 0.52, 0.34), "spectral": Vector3(0.34, 0.42, 0.44), "foundry": Vector3(0.62, 0.48, 0.32), "nature": Vector3(0.62, 0.56, 0.32)}
const SIZE := 0.84 # the pieces, small enough to keep below the match's top bars

static func room(a) -> int:
	return 9 if a.championship else a.division

static func dress(a) -> void:
	var mid := (Lane.LANE_HALF_WIDTH + Lane.GUTTER_WIDTH + HALF) * 0.5 + 0.04
	var n := room(a)
	for side in [-1, 1]:
		match a.league:
			"royal": _royal_edge(a, side)
			"spectral": _spectral_edge(a, side)
			"foundry": _foundry_edge(a, side, n)
			"nature": _nature_edge(a, side, n)
		var spots: Array = a._spots()
		for k in spots.size():
			var z: float = spots[k] + (0.0 if side < 0 else 1.6)
			var x: float = side * mid
			if k % 2 == 0:
				match a.league:
					"royal": _candelabrum(a, x, z)
					"spectral": _candles(a, x, z, k)
					"foundry": _foundry_light(a, x, z, n)
					"nature": _nature_light(a, x, z, side, n)
				continue
			a._shadows.append(Vector3(x, z, 0.75))
			a._frame = Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3(x, 0, z) * (1.0 - SIZE))
			match a.league:
				"royal": _royal(a, x, z, side, k, n)
				"spectral": _spectral(a, x, z, side, k, n)
				"foundry": _foundry(a, x, z, side, k, n)
				"nature": _nature(a, x, z, side, k, n)
			a._frame = Transform3D.IDENTITY
	_hang(a)

# --- Shapes ------------------------------------------------------------------------

## A round thing standing at `at` (its foot): eight flat sides, from four turned boxes.
## The side toward the player is FLAT of its radius out.
const FLAT := 0.924
static func drum(a, key: String, at: Vector3, r: float, h: float) -> void:
	for turn in 4:
		a._box(key, at + Vector3(0, h * 0.5, 0), Vector3(r * 0.765, h + 0.001 * turn, r * FLAT * 2.0), turn * PI / 4.0)

## A ball: three drums.
static func ball(a, key: String, at: Vector3, r: float) -> void:
	for layer in [[-0.62, 0.72], [0.0, 1.0], [0.62, 0.72]]:
		drum(a, key, at + Vector3(0, (layer[0] - 0.36) * r, 0), r * layer[1], r * 0.72)

## A straight piece from one point to another.
static func bar(a, key: String, from: Vector3, to: Vector3, thick: float, deep: float = 0.0) -> void:
	var up := (to - from).normalized()
	var out := up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	a._slab(key, (from + to) * 0.5, Vector3(thick, from.distance_to(to), deep if deep > 0.0 else thick), Basis(up.cross(out).normalized() * -1.0, up, out))

## A leaf from one point to another, flat side up and `wide` across.
static func blade(a, key: String, from: Vector3, to: Vector3, wide: float) -> void:
	var along := (to - from).normalized()
	var across := along.cross(Vector3.UP).normalized()
	a._slab(key, (from + to) * 0.5, Vector3(wide, from.distance_to(to) + 0.02, 0.03), Basis(across, along, across.cross(along)))

## A bowling pin, `h` tall.
static func pin(a, key: String, at: Vector3, h: float) -> void:
	for part in [[0.0, 0.2, 0.22], [0.2, 0.25, 0.32], [0.45, 0.17, 0.24], [0.62, 0.16, 0.13], [0.78, 0.22, 0.19]]:
		a._box(key, at + Vector3(0, h * (part[0] + part[1] * 0.5), 0), Vector3(h * part[2], h * part[1], h * part[2]))

## The same made-up number each time.
static func rnd(i: float, salt: float = 0.0) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)

static func light(a, x: float, z: float, reach: float, strength: float, color: Color) -> void:
	a._lights.append([Vector2(x, z), reach, strength, color])

## A line sagging between posts along the edge: `drop` deep at its middle.
static func sag(a, key: String, x: float, z: float, y: float, length: float, drop: float, thick: float) -> void:
	for i in 6:
		var u := (i + 0.5) / 6.0
		a._box(key, Vector3(x, y - drop * 4.0 * u * (1.0 - u), z - u * length), Vector3(thick, thick, length / 6.0 + 0.02))

# --- Nature ------------------------------------------------------------------------

static func _nature_edge(a, side: int, n: int) -> void:
	var x: float = side * (HALF - 0.14)
	var i := 0
	var z := 0.6
	match n:
		4: # the creek, over stones
			a._box("water", Vector3(side * (HALF - 0.2), -0.045, END * 0.5), Vector3(0.36, 0.02, -END))
			while z > END:
				a._box("foam", Vector3(side * (HALF - 0.2 + 0.1 * (rnd(i) - 0.5)), -0.03, z), Vector3(0.05, 0.01, 0.34))
				for bank in [-0.2, 0.17]:
					var r := 0.07 + 0.07 * rnd(i, 1.0 + bank)
					a._box("stone", Vector3(side * (HALF - 0.2 + bank), r * 0.6, z + 0.3 * rnd(i, bank)), Vector3(r * 2.0, r * 1.7, r * 2.6), rnd(i, 3.0))
				z -= 0.55; i += 1
		7: # a split-rail fence
			while z > END:
				a._box("bark", Vector3(x, 0.32, z), Vector3(0.09, 0.64, 0.09))
				bar(a, "wood", Vector3(x, 0.5, z), Vector3(x, 0.44, z - 1.62), 0.06)
				bar(a, "wood", Vector3(x, 0.22, z), Vector3(x, 0.28, z - 1.62), 0.06)
				z -= 1.6
		8: # brambles, frosted along the top
			while z > END:
				var h := 0.34 + 0.2 * rnd(i, 2.0)
				a._box("briar", Vector3(x, h * 0.5, z), Vector3(0.24, h, 0.42), 0.3 * (rnd(i, 4.0) - 0.5))
				a._box("frost", Vector3(x, h + 0.015, z), Vector3(0.2, 0.04, 0.34), 0.3 * (rnd(i, 4.0) - 0.5))
				if i % 2 == 0: a._box("flower", Vector3(x - side * 0.13, h * 0.6, z + 0.08), Vector3(0.04, 0.09, 0.09))
				z -= 0.42; i += 1
		9: # the great oak's roots run along both sides
			while z > END:
				var lift := 0.14 + 0.16 * absf(sin(i * 0.9 + side))
				bar(a, "bark", Vector3(x, lift, z), Vector3(x - side * 0.08, 0.14 + 0.16 * absf(sin((i + 1) * 0.9 + side)), z - 0.95), 0.2)
				if i % 2 == 0: a._box("leaf", Vector3(x - side * 0.05, lift + 0.12, z - 0.3), Vector3(0.18, 0.05, 0.14), rnd(i) * 3.0)
				z -= 0.9; i += 1
		_: # mossy logs, end to end, with a gap here and there
			while z > END:
				var length := 1.0 + 0.7 * rnd(i, 5.0 + side)
				a._box("bark", Vector3(x, 0.07, z - length * 0.5), Vector3(0.19, 0.2, length), 0.05 * (rnd(i, 6.0) - 0.5))
				a._box("ring", Vector3(x, 0.07, z + 0.008), Vector3(0.14, 0.15, 0.02))
				a._box("moss", Vector3(x, 0.18, z - length * (0.3 + 0.4 * rnd(i, 7.0))), Vector3(0.2, 0.04, length * 0.4))
				z -= length + 0.12 + (0.5 if i % 4 == 3 else 0.0); i += 1
	# The wood itself: trunks beyond the edge, up past the roof.
	for k in 3:
		var tz := -3.4 - k * 4.4 - (0.0 if side < 0 else 1.5)
		var tx: float = side * (2.7 + 0.5 * rnd(k, 8.0 + side))
		var thick := (0.26 + 0.12 * rnd(k, 9.0)) * (1.6 if n == 9 else 1.0)
		a._box("bark", Vector3(tx, 2.1, tz), Vector3(thick, 7.8, thick), rnd(k, 10.0))
		for r in 3:
			var turn := r * 2.1 + rnd(k, 11.0)
			bar(a, "bark", Vector3(tx, 0.55, tz), Vector3(tx + cos(turn) * thick * 1.5, -0.6, tz + sin(turn) * thick * 1.5), thick * 0.42)
		bar(a, "bark", Vector3(tx, 2.5, tz), Vector3(tx + side * 0.6, 3.5, tz + 0.2), thick * 0.4)
		for c in 5:
			var at := Vector3(tx + (rnd(k * 7 + c, 12.0) - 0.45) * 1.5 * side, 3.1 + 0.5 * c * rnd(c, 13.0) + 0.3 * rnd(k, 14.0), tz + (rnd(k * 7 + c, 15.0) - 0.5) * 1.3)
			a._box("leaf" if c % 2 == 0 else "leaf_dark", at, Vector3(0.9, 0.34, 0.8), rnd(c, 16.0) * 2.0)
		if n == 8: a._box("frost", Vector3(tx, 0.66, tz), Vector3(thick * 1.15, 0.1, thick * 1.15), rnd(k, 10.0))

## A lantern hung from a crooked branch; in the cellar, toadstools that glow.
static func _nature_light(a, x: float, z: float, side: int, n: int) -> void:
	var glow: Color = NATURE[n - 1].glow
	light(a, x, z, 1.5, 0.9, glow)
	a._shadows.append(Vector3(x, z, 0.34))
	if n == 5:
		for t in [[0.0, 0.0, 0.5], [0.2, 0.16, 0.3], [-0.18, 0.12, 0.22]]:
			_toadstool(a, Vector3(x + t[0], 0, z + t[1]), t[2], "glow")
		return
	var foot := Vector3(x + side * 0.24, 0, z)
	bar(a, "bark", foot, foot + Vector3(-side * 0.05, 0.75, 0.04), 0.09)
	bar(a, "bark", foot + Vector3(-side * 0.05, 0.7, 0.04), foot + Vector3(side * 0.03, 1.36, 0), 0.075)
	bar(a, "bark", foot + Vector3(side * 0.03, 1.32, 0), foot + Vector3(-side * 0.42, 1.44, 0), 0.055)
	a._box("leaf", foot + Vector3(side * 0.02, 1.42, 0), Vector3(0.24, 0.08, 0.2), 0.5)
	var lamp := foot + Vector3(-side * 0.38, 1.14, 0)
	a._box("bark", lamp + Vector3(0, 0.2, 0), Vector3(0.015, 0.2, 0.015))
	a._box("iron", lamp + Vector3(0, 0.1, 0), Vector3(0.17, 0.035, 0.17))
	a._box("glow", lamp, Vector3(0.12, 0.16, 0.12))
	a._box("iron", lamp - Vector3(0, 0.1, 0), Vector3(0.15, 0.03, 0.15))

static func _toadstool(a, at: Vector3, h: float, under: String) -> void:
	drum(a, "stem", at, h * 0.13, h * 0.72)
	drum(a, under, at + Vector3(0, h * 0.64, 0), h * 0.42, h * 0.07)
	drum(a, "cap", at + Vector3(0, h * 0.71, 0), h * 0.5, h * 0.15)
	drum(a, "cap", at + Vector3(0, h * 0.86, 0), h * 0.36, h * 0.12)
	drum(a, "cap", at + Vector3(0, h * 0.98, 0), h * 0.18, h * 0.06)
	for s in 5: # spots
		var turn := s * 1.256 + 0.5
		a._box("spot", at + Vector3(cos(turn) * h * 0.42, h * 0.8, sin(turn) * h * 0.42), Vector3(h * 0.13, h * 0.09, h * 0.13), -turn)

static func _nature(a, x: float, z: float, side: int, k: int, n: int) -> void:
	var other := k % 4 != 1
	match n:
		1: # the trailhead: a signpost with blank boards, or an ivied stump
			if other:
				drum(a, "bark", Vector3(x, 0, z), 0.25, 0.46)
				drum(a, "ring", Vector3(x, 0.46, z), 0.21, 0.02)
				for i in 9: a._box("leaf", Vector3(x + 0.27 * cos(i * 0.7), 0.05 + 0.05 * i, z + 0.27 * sin(i * 0.7)), Vector3(0.13, 0.11, 0.13), i)
			else:
				a._box("bark", Vector3(x, 0.62, z), Vector3(0.11, 1.24, 0.11))
				a._slab("wood", Vector3(x - side * 0.12, 1.06, z + 0.07), Vector3(0.62, 0.2, 0.05), Basis(Vector3.BACK, 0.07 * side))
				a._slab("wood", Vector3(x + side * 0.08, 0.8, z + 0.07), Vector3(0.52, 0.18, 0.05), Basis(Vector3.BACK, -0.1 * side))
				for i in 8: a._box("leaf", Vector3(x + 0.08 * cos(i * 1.9), 0.06 + 0.075 * i, z + 0.08), Vector3(0.14, 0.1, 0.08), i)
		2: # great ferns: fronds that arch over and hang
			for ring in 3:
				for f in 7:
					var turn := (f + ring * 0.37) * TAU / 7.0
					var out := Vector3(cos(turn), 0, sin(turn))
					var last := Vector3(x, 0.04, z)
					for step in 4:
						var next: Vector3 = Vector3(x, 0, z) + out * [0.13, 0.32, 0.5, 0.6][step] * [1.0, 0.74, 0.4][ring] + Vector3(0, [0.24, 0.4, 0.4, 0.22][step] * [1.0, 1.5, 2.0][ring], 0)
						blade(a, "leaf" if (step + ring) % 2 == 0 else "leaf_dark", last, next, [0.06, 0.17, 0.14, 0.07][step])
						last = next
		3: # buckets and a barrel under the leaks
			if other:
				drum(a, "wood", Vector3(x, 0, z), 0.27, 0.62)
				for band in [0.12, 0.46]: drum(a, "iron", Vector3(x, band, z), 0.285, 0.05)
				drum(a, "water", Vector3(x, 0.61, z), 0.23, 0.025)
			else:
				for b in [[-0.18, 0.05, 0.19], [0.2, -0.12, 0.16]]:
					drum(a, "tin", Vector3(x + b[0], 0, z + b[1]), b[2], b[2] * 1.7)
					drum(a, "water", Vector3(x + b[0], b[2] * 1.7, z + b[1]), b[2] * 0.84, 0.015)
			for p in 3: # puddles
				a._box("water", Vector3(x + (p - 1) * 0.22, -0.05, z + 0.6 + 0.22 * (p % 2)), Vector3(0.42, 0.012, 0.26))
			for d in 4: a._box("drip", Vector3(x + 0.1 * (d - 1.5), 1.0 + 0.45 * d, z), Vector3(0.018, 0.26, 0.018))
		4: # mossy rocks with a little fall
			for r in [[0.0, 0.0, 0.2, 0.56, 0.4], [-0.24, 0.12, 0.13, 0.34, 0.3], [0.24, 0.1, 0.15, 0.36, 0.32], [0.04, -0.1, 0.52, 0.42, 0.36], [0.1, -0.12, 0.8, 0.28, 0.26]]:
				a._box("stone", Vector3(x + r[0], r[2], z + r[1]), Vector3(r[3], r[4], r[3]), r[0] * 2.0)
				a._box("moss", Vector3(x + r[0], r[2] + r[4] * 0.5 + 0.01, z + r[1]), Vector3(r[3] * 0.8, 0.045, r[3] * 0.8), r[0] * 2.0)
			a._box("water", Vector3(x - side * 0.02, 0.5, z + 0.2), Vector3(0.15, 0.62, 0.04))
			a._box("water", Vector3(x - side * 0.02, 0.18, z + 0.34), Vector3(0.17, 0.3, 0.04))
			a._box("foam", Vector3(x - side * 0.02, 0.0, z + 0.4), Vector3(0.36, 0.05, 0.16))
			a._box("foam", Vector3(x, 0.52, z + 0.225), Vector3(0.03, 0.5, 0.02))
		5: # giant toadstools
			_toadstool(a, Vector3(x, 0, z), 1.08 if not other else 0.86, "glow")
			_toadstool(a, Vector3(x + 0.27, 0, z + 0.24), 0.42, "stem")
			_toadstool(a, Vector3(x - 0.28, 0, z + 0.2), 0.32, "stem")
			light(a, x, z, 1.0, 0.5, NATURE[4].glow)
		6: # the hives: painted boxes, or a straw skep on a stool
			if other:
				a._box("wood", Vector3(x, 0.26, z), Vector3(0.6, 0.05, 0.5))
				for leg in [[-0.24, -0.18], [0.24, -0.18], [-0.24, 0.18], [0.24, 0.18]]: a._box("wood", Vector3(x + leg[0], 0.12, z + leg[1]), Vector3(0.06, 0.26, 0.06))
				for ring in 5: drum(a, "straw" if ring % 2 == 0 else "comb", Vector3(x, 0.29 + ring * 0.115, z), [0.27, 0.27, 0.24, 0.18, 0.1][ring], 0.12)
				a._box("dark", Vector3(x, 0.36, z + 0.25), Vector3(0.12, 0.1, 0.03))
			else:
				for level in 3:
					a._box("hive", Vector3(x, 0.24 + level * 0.27, z), Vector3(0.5, 0.25, 0.44))
					a._box("wood", Vector3(x, 0.375 + level * 0.27, z), Vector3(0.53, 0.02, 0.47))
					a._box("dark", Vector3(x, 0.24 + level * 0.27, z + 0.225), Vector3(0.16, 0.035, 0.01))
				a._box("wood", Vector3(x, 0.05, z), Vector3(0.42, 0.12, 0.36))
				a._box("comb", Vector3(x, 0.96, z), Vector3(0.6, 0.06, 0.54))
				a._box("comb", Vector3(x, 1.01, z), Vector3(0.36, 0.05, 0.54))
			for b in 4: a._box("bee", Vector3(x + 0.34 * cos(b * 1.7), 0.7 + 0.16 * b, z + 0.3 * sin(b * 1.7) + 0.1), Vector3(0.05, 0.035, 0.035))
		7: # apple trees, and crates of apples
			if other:
				a._box("wood", Vector3(x, 0.17, z), Vector3(0.56, 0.34, 0.42))
				a._box("dark", Vector3(x, 0.17, z + 0.212), Vector3(0.52, 0.035, 0.01))
				for b in 12: a._box("apple", Vector3(x - 0.2 + 0.135 * (b % 4), 0.39 + 0.05 * int(b in [5, 6]), z - 0.13 + 0.13 * (b / 4)), Vector3(0.12, 0.12, 0.12), b)
			else:
				bar(a, "bark", Vector3(x, 0, z), Vector3(x + 0.04, 0.72, z), 0.13)
				bar(a, "bark", Vector3(x + 0.04, 0.6, z), Vector3(x - 0.2, 0.96, z + 0.05), 0.08)
				bar(a, "bark", Vector3(x + 0.04, 0.6, z), Vector3(x + 0.24, 0.98, z - 0.05), 0.08)
				for c in [[0.0, 1.22, 0.62, "leaf"], [-0.22, 1.02, 0.42, "leaf_dark"], [0.25, 1.04, 0.42, "leaf"], [0.0, 1.46, 0.4, "leaf_dark"]]:
					a._box(c[3], Vector3(x + c[0], c[1], z), Vector3(c[2], 0.28, c[2]), c[0])
				for b in 7: a._box("apple", Vector3(x + 0.32 * cos(b * 2.4), 0.94 + 0.08 * b, z + 0.3), Vector3(0.09, 0.1, 0.09))
		8: # an arch of briar over the shoulder, white flowers and frost
			var last := Vector3(x - 0.42, 0, z)
			for i in range(1, 10):
				var turn := PI - i * PI / 9.0
				var next := Vector3(x + 0.42 * cos(turn), 0.72 + 0.62 * sin(turn), z) if i < 9 else Vector3(x + 0.42, 0, z)
				bar(a, "briar", last, next, 0.13)
				a._box("leaf", next + Vector3(0, 0.03, 0.05), Vector3(0.2, 0.13, 0.18), i)
				if i < 9: a._box("frost", next + Vector3(0, 0.1, 0.03), Vector3(0.16, 0.03, 0.15), i)
				if i % 2 == 1: a._box("flower", next + Vector3(0.03, -0.02, 0.15), Vector3(0.11, 0.11, 0.03))
				last = next
		9: # the great oak: a root breaking the floor, gold leaves, acorns and a lantern
			for r in [[-0.34, 0.24], [0.34, 0.2], [0.1, 0.42], [-0.12, -0.36]]:
				bar(a, "bark", Vector3(x, 0.5, z), Vector3(x + r[0], -0.02, z + r[1]), 0.17)
			drum(a, "bark", Vector3(x, 0.2, z), 0.17, 0.82)
			bar(a, "bark", Vector3(x, 0.95, z), Vector3(x + 0.24, 1.3, z), 0.1)
			bar(a, "bark", Vector3(x, 0.95, z), Vector3(x - 0.22, 1.36, z), 0.1)
			for c in [[-0.24, 1.44, 0.44], [0.26, 1.4, 0.46], [0.0, 1.62, 0.56], [0.04, 1.84, 0.32]]:
				a._box("leaf" if c[0] != 0.0 else "leaf_dark", Vector3(x + c[0], c[1], z), Vector3(c[2], 0.24, c[2]), c[0] * 3.0)
			for l in 7: a._box("leaf", Vector3(x + 0.4 * cos(l * 2.4), -0.04, z + 0.4 * sin(l * 2.4)), Vector3(0.13, 0.02, 0.09), l)
			a._box("glow", Vector3(x - side * 0.24, 1.12, z + 0.12), Vector3(0.11, 0.15, 0.11))
			a._box("iron", Vector3(x - side * 0.24, 1.21, z + 0.12), Vector3(0.15, 0.03, 0.15))
			light(a, x, z, 1.3, 0.7, NATURE[8].glow)

# --- Royal -------------------------------------------------------------------------

static func _royal_edge(a, side: int) -> void:
	var x: float = side * (HALF - 0.13)
	var z := 0.6
	while z > END:
		drum(a, "gilt", Vector3(x, 0, z), 0.12, 0.05)
		a._box("gilt", Vector3(x, 0.32, z), Vector3(0.055, 0.6, 0.055))
		ball(a, "gilt", Vector3(x, 0.68, z), 0.065)
		if z - 1.6 > END: sag(a, "velvet", x, z, 0.56, 1.6, 0.2, 0.065)
		z -= 1.6

static func _candelabrum(a, x: float, z: float) -> void:
	light(a, x, z, 1.5, 0.95, Color("ffcf80"))
	a._shadows.append(Vector3(x, z, 0.32))
	drum(a, "gilt", Vector3(x, 0, z), 0.16, 0.06)
	a._box("gilt", Vector3(x, 0.6, z), Vector3(0.055, 1.14, 0.055))
	ball(a, "gilt", Vector3(x, 0.66, z), 0.07)
	a._box("gilt", Vector3(x, 1.12, z), Vector3(0.46, 0.04, 0.04))
	for arm in [[-0.21, 0.0], [0.0, 0.1], [0.21, 0.0]]:
		a._box("gilt", Vector3(x + arm[0], 1.16 + arm[1], z), Vector3(0.1, 0.05, 0.1))
		a._box("wax", Vector3(x + arm[0], 1.26 + arm[1], z), Vector3(0.05, 0.16, 0.05))
		a._box("flame", Vector3(x + arm[0], 1.39 + arm[1], z), Vector3(0.045, 0.1, 0.045))

static func _crown(a, at: Vector3, w: float) -> void:
	a._box("gilt", at + Vector3(0, w * 0.13, 0), Vector3(w, w * 0.26, w))
	for p in 4:
		var turn := p * PI / 2.0
		a._box("gilt", at + Vector3(cos(turn), 0, sin(turn)) * w * 0.42 + Vector3(0, w * 0.44, 0), Vector3(w * 0.16, w * 0.4, w * 0.16))
		a._box("gem", at + Vector3(cos(turn), 0, sin(turn)) * w * 0.51 + Vector3(0, w * 0.13, 0), Vector3(w * 0.12, w * 0.12, w * 0.12))
	a._box("velvet", at + Vector3(0, w * 0.36, 0), Vector3(w * 0.62, w * 0.3, w * 0.62))
	a._box("gilt", at + Vector3(0, w * 0.68, 0), Vector3(w * 0.14, w * 0.34, w * 0.14))

static func _royal(a, x: float, z: float, side: int, k: int, n: int) -> void:
	var other := k % 4 != 1
	match n:
		1: # the gatehouse: a marble pillar with a drawn curtain and a brass lantern
			a._box("marble", Vector3(x, 0.1, z), Vector3(0.5, 0.2, 0.5))
			drum(a, "marble", Vector3(x, 0.2, z), 0.17, 1.2)
			a._box("gilt", Vector3(x, 1.43, z), Vector3(0.46, 0.08, 0.46))
			for f in 3: a._box("velvet" if f != 1 else "velvet_dark", Vector3(x + side * (0.2 + f * 0.09), 0.72, z + 0.02), Vector3(0.1, 1.36, 0.2))
			a._box("gilt", Vector3(x + side * 0.29, 0.62, z + 0.02), Vector3(0.31, 0.05, 0.23))
			a._box("flame", Vector3(x - side * 0.08, 0.98, z + 0.24), Vector3(0.1, 0.17, 0.08))
			a._box("gilt", Vector3(x - side * 0.08, 1.09, z + 0.24), Vector3(0.14, 0.04, 0.12))
		2: # the treasury: a chest of coins, or the scales on a stack of ledgers
			if other:
				for l in 3: a._box(["book_a", "book_b", "book_c"][l], Vector3(x, 0.07 + l * 0.13, z), Vector3(0.52 - l * 0.05, 0.12, 0.42), l * 0.25)
				a._box("gilt", Vector3(x, 0.72, z), Vector3(0.05, 0.66, 0.05))
				a._box("gilt", Vector3(x, 1.03, z), Vector3(0.64, 0.045, 0.045))
				for arm in [-1, 1]:
					a._box("gilt", Vector3(x + arm * 0.29, 0.88, z), Vector3(0.015, 0.28, 0.015))
					drum(a, "gilt", Vector3(x + arm * 0.29, 0.72 - arm * 0.03, z), 0.12, 0.035)
			else:
				a._box("walnut", Vector3(x, 0.2, z), Vector3(0.66, 0.4, 0.44))
				for band in [-0.24, 0.0, 0.24]: a._box("gilt", Vector3(x + band, 0.2, z + 0.225), Vector3(0.05, 0.4, 0.01))
				for i in 14: a._box("coin", Vector3(x - 0.25 + 0.085 * (i % 7), 0.41 + 0.05 * rnd(i) + (0.06 if i % 7 in [2, 3, 4] else 0.0), z - 0.09 + 0.18 * (i / 7)), Vector3(0.12, 0.05, 0.14), i)
				a._slab("walnut", Vector3(x, 0.62, z - 0.26), Vector3(0.66, 0.4, 0.08), Basis(Vector3.RIGHT, -0.35))
				for i in 5: a._box("coin", Vector3(x - 0.3 + i * 0.13, -0.02, z + 0.34 + 0.07 * (i % 2)), Vector3(0.09, 0.03, 0.09), i)
		3: # the audience chamber: a high-backed velvet chair
			_throne(a, x, z, side, 1.0, "velvet")
		4: # the portrait gallery: an easel with a gilt frame, a pin's portrait in it
			for leg in [-1, 1]: bar(a, "walnut", Vector3(x + leg * 0.27, 0, z + 0.12), Vector3(x + leg * 0.05, 1.42, z - 0.04), 0.05)
			bar(a, "walnut", Vector3(x, 0, z - 0.34), Vector3(x, 1.3, z - 0.06), 0.05)
			a._box("gilt", Vector3(x, 0.86, z + 0.1), Vector3(0.62, 0.78, 0.05))
			a._box("canvas_a" if not other else "canvas_b", Vector3(x, 0.86, z + 0.13), Vector3(0.48, 0.64, 0.02))
			if other: a._box("coin", Vector3(x, 0.96, z + 0.145), Vector3(0.2, 0.2, 0.01), 0.0)
			else: pin(a, "marble", Vector3(x, 0.6, z + 0.15), 0.5)
		5: # the herald's hall: a banner on a gilt staff, a golden pin on it
			drum(a, "gilt", Vector3(x, 0, z), 0.17, 0.07)
			a._box("gilt", Vector3(x, 0.94, z), Vector3(0.05, 1.8, 0.05))
			a._box("gilt", Vector3(x, 1.74, z + 0.04), Vector3(0.7, 0.045, 0.045))
			ball(a, "gilt", Vector3(x, 1.88, z), 0.07)
			a._box("banner", Vector3(x, 1.24, z + 0.06), Vector3(0.56, 0.96, 0.03))
			for t in [-1, 1]: a._slab("banner", Vector3(x + t * 0.15, 0.72, z + 0.06), Vector3(0.24, 0.26, 0.028), Basis(Vector3.BACK, t * 0.4))
			a._box("gilt", Vector3(x, 1.68, z + 0.07), Vector3(0.58, 0.05, 0.03))
			pin(a, "coin", Vector3(x, 0.94, z + 0.1), 0.56)
		6: # the ballroom: a tall standing mirror, or a crystal fountain
			if other:
				drum(a, "marble", Vector3(x, 0, z), 0.3, 0.16)
				drum(a, "crystal", Vector3(x, 0.16, z), 0.25, 0.03)
				drum(a, "marble", Vector3(x, 0.16, z), 0.07, 0.42)
				drum(a, "marble", Vector3(x, 0.58, z), 0.19, 0.08)
				for d in 8: a._box("crystal", Vector3(x + 0.18 * cos(d * PI / 4.0), 0.42, z + 0.18 * sin(d * PI / 4.0)), Vector3(0.025, 0.32, 0.025))
				for d in 3: a._box("crystal", Vector3(x, 0.72 + d * 0.13, z), Vector3(0.1 - d * 0.025, 0.12, 0.1 - d * 0.025), d * 0.8)
			else:
				a._box("gilt", Vector3(x, 0.86, z), Vector3(0.58, 1.36, 0.06))
				a._box("mirror", Vector3(x, 0.86, z + 0.03), Vector3(0.46, 1.22, 0.03))
				a._slab("glint", Vector3(x - 0.05, 1.04, z + 0.048), Vector3(0.06, 0.62, 0.005), Basis(Vector3.BACK, -0.4))
				a._slab("glint", Vector3(x + 0.08, 0.94, z + 0.048), Vector3(0.025, 0.5, 0.005), Basis(Vector3.BACK, -0.4))
				a._box("gilt", Vector3(x, 1.6, z), Vector3(0.26, 0.14, 0.06))
				for foot in [-1, 1]: a._box("gilt", Vector3(x + foot * 0.27, 0.08, z), Vector3(0.07, 0.17, 0.4))
		7: # the royal archive: a low bookcase, scrolls on top
			a._box("walnut", Vector3(x, 0.56, z), Vector3(0.74, 1.12, 0.3))
			for shelf in 3:
				a._box("dark", Vector3(x, 0.24 + shelf * 0.34, z + 0.152), Vector3(0.64, 0.28, 0.01))
				for b in 9:
					var tall := 0.17 + 0.09 * rnd(b + shelf * 9 + k, 20.0)
					a._box(["book_a", "book_b", "book_c"][int(rnd(b + shelf * 9, 21.0) * 2.99)], Vector3(x - 0.28 + b * 0.07, 0.1 + shelf * 0.34 + tall * 0.5, z + 0.16), Vector3(0.055, tall, 0.05))
			for s in 3: a._box("canvas_b", Vector3(x - 0.18 + s * 0.17, 1.17 + (0.1 if s == 1 else 0.0), z), Vector3(0.12, 0.11, 0.34))
			a._box("gilt", Vector3(x, 1.13, z + 0.02), Vector3(0.78, 0.035, 0.32))
		8: # the throne antechamber: a crown on its cushion, on marble
			a._box("marble", Vector3(x, 0.06, z), Vector3(0.52, 0.12, 0.52))
			a._box("marble", Vector3(x, 0.42, z), Vector3(0.38, 0.64, 0.38))
			a._box("gilt", Vector3(x, 0.76, z), Vector3(0.5, 0.05, 0.5))
			a._box("velvet", Vector3(x, 0.84, z), Vector3(0.44, 0.11, 0.44))
			for c in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: a._box("coin", Vector3(x + c[0] * 0.22, 0.81, z + c[1] * 0.22), Vector3(0.06, 0.07, 0.06))
			_crown(a, Vector3(x, 0.9, z), 0.3)
			light(a, x, z, 0.9, 0.5, Color("ffe0a0"))
		9: # the throne room: golden thrones under a sunburst
			_throne(a, x, z, side, 1.15, "gem")
			for r in 7:
				var turn := PI * (r + 0.5) / 7.0
				bar(a, "coin", Vector3(x + 0.2 * cos(turn), 1.44 + 0.2 * sin(turn), z - 0.2), Vector3(x + 0.42 * cos(turn), 1.44 + 0.46 * sin(turn), z - 0.2), 0.06, 0.03)
			_crown(a, Vector3(x, 1.4, z - 0.14), 0.24)
	if n == 9: a._box("carpet", Vector3(x, -0.052, z), Vector3(0.6, 0.012, 3.24))

static func _throne(a, x: float, z: float, _side: int, s: float, cloth: String) -> void:
	for leg in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: a._box("gilt", Vector3(x + leg[0] * 0.22 * s, 0.17 * s, z + leg[1] * 0.18 * s), Vector3(0.07, 0.34 * s, 0.07))
	a._box("gilt", Vector3(x, 0.36 * s, z), Vector3(0.54 * s, 0.07, 0.46 * s))
	a._box(cloth, Vector3(x, 0.44 * s, z + 0.02), Vector3(0.46 * s, 0.1, 0.4 * s))
	a._box("gilt", Vector3(x, 0.86 * s, z - 0.2 * s), Vector3(0.54 * s, 0.98 * s, 0.07))
	a._box(cloth, Vector3(x, 0.86 * s, z - 0.155 * s), Vector3(0.4 * s, 0.76 * s, 0.05))
	for arm in [-1, 1]:
		a._box("gilt", Vector3(x + arm * 0.25 * s, 0.64 * s, z), Vector3(0.07, 0.06, 0.42 * s))
		a._box("gilt", Vector3(x + arm * 0.25 * s, 0.52 * s, z + 0.17 * s), Vector3(0.06, 0.22 * s, 0.06))
		ball(a, "gilt", Vector3(x + arm * 0.25 * s, 1.41 * s, z - 0.2 * s), 0.065)

# --- Spectral ----------------------------------------------------------------------

static func _spectral_edge(a, side: int) -> void:
	var x: float = side * (HALF - 0.12)
	for y in [0.14, 0.56]: a._box("iron", Vector3(x, y, END * 0.5 + 0.3), Vector3(0.03, 0.035, -END + 0.6))
	var z := 0.6
	var i := 0
	while z > END:
		if i % 8 == 0:
			a._box("iron", Vector3(x, 0.42, z), Vector3(0.09, 0.84, 0.09))
			ball(a, "silver", Vector3(x, 0.9, z), 0.06)
		else:
			a._box("iron", Vector3(x, 0.34, z), Vector3(0.025, 0.68, 0.025))
			a._box("silver", Vector3(x, 0.72, z), Vector3(0.05, 0.09, 0.05), PI / 4.0)
		z -= 0.24; i += 1

## Candles in the air, at their own heights, with nothing under them.
static func _candles(a, x: float, z: float, k: int) -> void:
	light(a, x, z, 1.5, 0.9, Color("8fdcf0"))
	for c in 4:
		var at := Vector3(x + 0.27 * cos(c * 1.8 + k), 0.75 + 0.27 * c + 0.1 * rnd(c + k, 30.0), z + 0.24 * sin(c * 1.8 + k))
		a._box("wax", at, Vector3(0.065, 0.2, 0.065))
		a._box("ghost", at + Vector3(0, 0.16, 0), Vector3(0.05, 0.11, 0.05))
		a._box("wax", at + Vector3(0.03, -0.13, 0), Vector3(0.02, 0.08, 0.02))

static func _spectral(a, x: float, z: float, side: int, k: int, n: int) -> void:
	var other := k % 4 != 1
	match n:
		1: # a chair under a dust sheet, or a covered table
			if other:
				a._box("sheet", Vector3(x, 0.3, z), Vector3(0.7, 0.6, 0.46))
				for f in 5: a._box("sheet_shade", Vector3(x - 0.28 + f * 0.14, 0.26, z + 0.24), Vector3(0.05, 0.52, 0.02))
				a._box("sheet", Vector3(x + 0.05, 0.72, z), Vector3(0.22, 0.26, 0.2), 0.4)
			else:
				a._box("sheet", Vector3(x, 0.26, z + 0.04), Vector3(0.62, 0.52, 0.54))
				a._slab("sheet", Vector3(x, 0.78, z - 0.2), Vector3(0.54, 0.74, 0.17), Basis(Vector3.RIGHT, -0.1))
				a._box("sheet", Vector3(x, 1.17, z - 0.24), Vector3(0.36, 0.12, 0.15))
				for arm in [-1, 1]: a._box("sheet", Vector3(x + arm * 0.27, 0.56, z + 0.04), Vector3(0.13, 0.16, 0.46))
				for f in 5: a._box("sheet_shade", Vector3(x - 0.24 + f * 0.12, 0.2, z + 0.32), Vector3(0.045, 0.44, 0.02))
		2: # piles of books, a lamp with a cold flame on one
			for l in (8 if not other else 5):
				a._box(["book_a", "book_b", "book_c"][(l + k) % 3], Vector3(x + 0.05 * sin(l * 2.3), 0.06 + l * 0.115, z), Vector3(0.46 - 0.02 * l, 0.105, 0.36), 0.5 * sin(l * 1.9))
				a._box("page", Vector3(x + 0.05 * sin(l * 2.3), 0.06 + l * 0.115, z + 0.01), Vector3(0.43 - 0.02 * l, 0.07, 0.365), 0.5 * sin(l * 1.9))
			var y := 0.06 + (8 if not other else 5) * 0.115
			if other:
				for s in 3: a._box("page", Vector3(x + 0.27 - s * 0.1, 0.05 + (0.09 if s == 1 else 0.0), z + 0.3), Vector3(0.09, 0.09, 0.32), 0.3)
			a._box("iron", Vector3(x, y, z), Vector3(0.15, 0.04, 0.15))
			a._box("ghost", Vector3(x, y + 0.12, z), Vector3(0.1, 0.18, 0.1))
			a._box("iron", Vector3(x, y + 0.23, z), Vector3(0.14, 0.03, 0.14))
			light(a, x, z, 0.9, 0.5, Color("8fdcf0"))
		3: # tarnished mirrors, a candle's light in each
			a._slab("silver", Vector3(x, 0.8, z), Vector3(0.64, 1.44, 0.07), Basis(Vector3.UP, -side * 0.18))
			a._slab("mirror", Vector3(x, 0.8, z) + Vector3(-side * 0.01, 0, 0.04), Vector3(0.48, 1.26, 0.03), Basis(Vector3.UP, -side * 0.18))
			for g in [[-0.1, 1.04, 0.05, 0.5], [0.02, 0.98, 0.02, 0.42]]: a._slab("silver", Vector3(x + g[0], g[1], z + 0.075), Vector3(g[2], g[3], 0.006), Basis(Vector3.BACK, -0.45))
			for c in 3: a._box("ghost", Vector3(x - 0.12 + c * 0.12, 0.72 + 0.1 * (c % 2), z + 0.09), Vector3(0.03, 0.09, 0.02))
			for c in [[-1, 1.5], [1, 1.5], [-1, 0.1], [1, 0.1]]: a._box("silver", Vector3(x + c[0] * 0.3, c[1], z + 0.01), Vector3(0.15, 0.15, 0.11), PI / 4.0)
			ball(a, "silver", Vector3(x, 1.58, z), 0.1)
		4: # frozen palms
			drum(a, "slate", Vector3(x, 0, z), 0.22, 0.34)
			drum(a, "ice", Vector3(x, 0.34, z), 0.24, 0.05)
			for t in 4: drum(a, "ice_dark", Vector3(x + 0.02 * t, 0.38 + t * 0.17, z), 0.07, 0.15)
			for f in 7:
				var turn := f * TAU / 7.0
				var out := Vector3(cos(turn), 0, sin(turn))
				var top := Vector3(x + 0.06, 1.06, z)
				blade(a, "ice", top, top + out * 0.26 + Vector3(0, 0.14, 0), 0.12)
				blade(a, "ice", top + out * 0.26 + Vector3(0, 0.14, 0), top + out * 0.52 - Vector3(0, 0.1, 0), 0.15)
				a._box("ghost_dim", top + out * 0.52 - Vector3(0, 0.2, 0), Vector3(0.025, 0.16, 0.025))
		5: # a séance table and its crystal ball
			drum(a, "cloth", Vector3(x, 0, z), 0.34, 0.58)
			for f in 8: a._box("cloth_dark", Vector3(x + 0.335 * cos(f * PI / 4.0 + 0.4), 0.27, z + 0.335 * sin(f * PI / 4.0 + 0.4)), Vector3(0.05, 0.54, 0.05), f)
			drum(a, "silver", Vector3(x, 0.56, z), 0.35, 0.03)
			drum(a, "iron", Vector3(x, 0.59, z), 0.11, 0.07)
			ball(a, "ghost_dim", Vector3(x, 0.8, z), 0.15)
			a._box("ghost", Vector3(x - 0.03, 0.83, z + 0.13), Vector3(0.12, 0.12, 0.03))
			a._box("page", Vector3(x - 0.06, 0.87, z + 0.15), Vector3(0.04, 0.05, 0.01))
			for c in 3: a._box("wax", Vector3(x + 0.25 * cos(c * 2.1 + 0.6), 0.65, z + 0.25 * sin(c * 2.1 + 0.6)), Vector3(0.05, 0.13, 0.05))
			light(a, x, z, 1.1, 0.8, Color("a08cf0"))
		6: # organ pipes, or a harp under its sheet
			if other:
				bar(a, "sheet", Vector3(x - 0.24, 0.1, z), Vector3(x + 0.2, 1.3, z), 0.13)
				bar(a, "sheet", Vector3(x - 0.24, 0.1, z), Vector3(x - 0.26, 0.96, z), 0.1)
				bar(a, "sheet", Vector3(x - 0.26, 0.96, z), Vector3(x + 0.2, 1.28, z), 0.1)
				for s in 5: a._box("silver", Vector3(x - 0.17 + s * 0.07, 0.68 + s * 0.07, z), Vector3(0.012, 0.78 - s * 0.1, 0.012))
				a._box("slate", Vector3(x - 0.12, 0.05, z), Vector3(0.5, 0.1, 0.34))
			else:
				a._box("slate", Vector3(x, 0.17, z), Vector3(0.76, 0.34, 0.36))
				for p in 7:
					var tall: float = [0.62, 0.8, 1.0, 1.2, 1.0, 0.8, 0.62][p]
					drum(a, "silver", Vector3(x - 0.3 + p * 0.1, 0.34, z), 0.048, tall)
					a._box("dark", Vector3(x - 0.3 + p * 0.1, 0.46, z + 0.05), Vector3(0.05, 0.045, 0.01))
				a._box("silver", Vector3(x, 0.35, z), Vector3(0.8, 0.04, 0.4))
		7: # grandfather clocks, all stopped at midnight
			a._box("clock", Vector3(x, 0.12, z), Vector3(0.46, 0.24, 0.36))
			a._box("clock", Vector3(x, 0.62, z), Vector3(0.32, 0.8, 0.28))
			a._box("clock", Vector3(x, 1.24, z), Vector3(0.48, 0.46, 0.34))
			a._slab("clock", Vector3(x, 1.5, z), Vector3(0.3, 0.3, 0.3), Basis(Vector3.BACK, PI / 4.0))
			a._box("page", Vector3(x, 1.24, z + 0.18), Vector3(0.36, 0.26, 0.012))
			a._box("page", Vector3(x, 1.24, z + 0.18), Vector3(0.26, 0.36, 0.012))
			a._box("dark", Vector3(x, 1.3, z + 0.19), Vector3(0.025, 0.14, 0.012))
			a._box("dark", Vector3(x, 0.62, z + 0.142), Vector3(0.2, 0.62, 0.01))
			a._box("silver", Vector3(x, 0.68, z + 0.15), Vector3(0.02, 0.4, 0.012))
			a._box("silver", Vector3(x, 0.46, z + 0.152), Vector3(0.12, 0.12, 0.014))
		8: # great bells in dark timber, their clappers bound
			for post in [-1, 1]:
				a._box("clock", Vector3(x + post * 0.36, 0.7, z), Vector3(0.09, 1.4, 0.09))
				bar(a, "clock", Vector3(x + post * 0.36, 1.0, z), Vector3(x + post * 0.1, 1.36, z), 0.055)
			a._box("clock", Vector3(x, 1.4, z), Vector3(0.88, 0.1, 0.12))
			for part in [[0.6, 0.3, 0.05], [0.65, 0.26, 0.07], [0.72, 0.22, 0.1], [0.82, 0.185, 0.2], [1.02, 0.15, 0.07], [1.09, 0.09, 0.06]]: drum(a, "bronze", Vector3(x, part[0], z), part[1], part[2])
			a._box("iron", Vector3(x, 1.26, z), Vector3(0.05, 0.2, 0.05))
			ball(a, "sheet_shade", Vector3(x, 0.55, z), 0.08)
			a._box("page", Vector3(x + side * 0.26, 0.66, z + 0.1), Vector3(0.025, 1.3, 0.025))
		9: # the winter ballroom: great crystals of ice, lit from inside
			for c in [[0.0, 0.0, 1.25, 0.0, 0.2], [-0.22, 0.08, 0.78, -0.3, 0.15], [0.22, 0.05, 0.9, 0.28, 0.16], [0.08, 0.24, 0.5, 0.12, 0.12], [-0.1, 0.26, 0.4, -0.2, 0.1]]:
				var foot := Vector3(x + c[0], 0, z + c[1])
				var tip := foot + Vector3(sin(c[3]), cos(c[3]), 0) * float(c[2])
				bar(a, "ice", foot, tip, c[4])
				bar(a, "ghost", foot.lerp(tip, 0.15), foot.lerp(tip, 0.92) + Vector3(0, 0, 0.03), c[4] * 0.5, c[4] * 0.82)
				bar(a, "ice", tip, tip + Vector3(sin(c[3]), cos(c[3]), 0) * 0.12, c[4] * 0.55)
			drum(a, "frost", Vector3(x, 0, z), 0.4, 0.04)
			light(a, x, z, 1.3, 0.9, Color("a0f0f0"))

# --- Foundry -----------------------------------------------------------------------

static func _foundry_edge(a, side: int, n: int) -> void:
	var x: float = side * (HALF - 0.14)
	a._box("pipe", Vector3(x, 0.4, END * 0.5 + 0.3), Vector3(0.15, 0.15, -END + 0.6))
	a._box("pipe_low", Vector3(x + side * 0.02, 0.16, END * 0.5 + 0.3), Vector3(0.09, 0.09, -END + 0.6))
	var z := 0.5
	var i := 0
	while z > END:
		a._box("iron", Vector3(x, 0.24, z), Vector3(0.09, 0.56, 0.09))
		a._box("steel", Vector3(x, 0.4, z - 0.8), Vector3(0.2, 0.2, 0.1)) # a flange
		if i % 3 == 1: # a red valve wheel
			var hub := Vector3(x - side * 0.02, 0.7, z - 0.8)
			a._box("iron", hub - Vector3(0, 0.12, 0), Vector3(0.04, 0.28, 0.04))
			for turn in [0.0, PI / 4.0, PI / 2.0, -PI / 4.0]: a._slab("valve", hub, Vector3(0.05, 0.32, 0.045), Basis(Vector3.BACK, turn))
		z -= 1.6; i += 1
	if n == 9: # the runner: a channel of molten iron along each shoulder
		a._box("iron", Vector3(side * 1.08, -0.02, END * 0.5 + 0.3), Vector3(0.2, 0.09, -END + 0.6))
		a._box("ember", Vector3(side * 1.08, 0.028, END * 0.5 + 0.3), Vector3(0.085, 0.02, -END + 0.6))
		for s in 26: a._box("molten", Vector3(side * (1.07 + 0.02 * (s % 2)), 0.041, 0.4 - s * 0.63), Vector3(0.03, 0.01, 0.34))
	if n == 8: # hazard stripes on the pipe
		for s in 40: a._box("hazard" if s % 2 == 0 else "dark", Vector3(x, 0.482, 0.5 - s * 0.42), Vector3(0.152, 0.012, 0.42))

## A caged work lamp on the cool floors, a brazier of coals on the hot ones.
static func _foundry_light(a, x: float, z: float, n: int) -> void:
	a._shadows.append(Vector3(x, z, 0.36))
	if n in [3, 5, 7, 9]:
		light(a, x, z, 1.6, 1.1, Color("ff7a2a"))
		for leg in 3: bar(a, "iron", Vector3(x + 0.22 * cos(leg * 2.1), 0, z + 0.22 * sin(leg * 2.1)), Vector3(x, 0.5, z), 0.045)
		drum(a, "iron", Vector3(x, 0.44, z), 0.14, 0.1)
		drum(a, "iron", Vector3(x, 0.54, z), 0.21, 0.2)
		drum(a, "ember", Vector3(x, 0.72, z), 0.19, 0.05)
		for f in 4: a._box("molten" if f % 2 == 0 else "ember", Vector3(x + 0.09 * cos(f * 1.7), 0.82 + 0.05 * (f % 3), z + 0.09 * sin(f * 1.7)), Vector3(0.07, 0.16 + 0.07 * (f % 2), 0.07), f)
		return
	var glow := Color("ff4a3a") if n == 8 else Color("ffae5a")
	light(a, x, z, 1.5, 0.9, glow)
	a._box("iron", Vector3(x, 0.56, z), Vector3(0.09, 1.12, 0.09))
	a._box("steel", Vector3(x, 0.03, z), Vector3(0.24, 0.06, 0.24))
	a._box("steel", Vector3(x, 1.13, z), Vector3(0.18, 0.05, 0.18))
	a._box("alarm" if n == 8 else "lamp", Vector3(x, 1.26, z), Vector3(0.12, 0.2, 0.12))
	for c in [[-1, -1], [1, -1], [-1, 1], [1, 1]]: a._box("iron", Vector3(x + c[0] * 0.08, 1.26, z + c[1] * 0.08), Vector3(0.018, 0.24, 0.018))
	a._box("steel", Vector3(x, 1.4, z), Vector3(0.21, 0.05, 0.21))

static func _foundry(a, x: float, z: float, side: int, k: int, n: int) -> void:
	var other := k % 4 != 1
	match n:
		1: # the gatehouse: a soot-black brick pier with the time clock on it
			for course in 7:
				a._box("brick" if course % 2 == 0 else "brick_dark", Vector3(x, 0.09 + course * 0.17, z), Vector3(0.52, 0.16, 0.4))
			a._box("steel", Vector3(x, 1.24, z), Vector3(0.6, 0.08, 0.48))
			if other:
				a._box("steel", Vector3(x, 0.78, z + 0.21), Vector3(0.36, 0.5, 0.04))
				for c in 9: a._box("pale", Vector3(x - 0.11 + 0.11 * (c % 3), 0.62 + 0.15 * (c / 3), z + 0.235), Vector3(0.075, 0.11, 0.012))
			else:
				a._box("steel", Vector3(x, 0.82, z + 0.23), Vector3(0.36, 0.44, 0.08))
				a._box("pale", Vector3(x, 0.88, z + 0.275), Vector3(0.24, 0.17, 0.012))
				a._box("pale", Vector3(x, 0.88, z + 0.275), Vector3(0.17, 0.24, 0.012))
				a._box("dark", Vector3(x, 0.92, z + 0.285), Vector3(0.02, 0.09, 0.01))
				a._box("dark", Vector3(x + 0.03, 0.88, z + 0.285), Vector3(0.07, 0.02, 0.01))
		2: # the pattern shop: shelves of pale wooden pins, sand boxes below
			for post in [-1, 1]: a._box("timber", Vector3(x + post * 0.36, 0.62, z), Vector3(0.06, 1.24, 0.3))
			for shelf in [0.36, 0.8, 1.24]: a._box("timber", Vector3(x, shelf, z), Vector3(0.78, 0.05, 0.32))
			for p in 4: pin(a, "pale", Vector3(x - 0.25 + p * 0.165, 0.82, z + 0.03), 0.38)
			for p in 3: ball(a, "pale", Vector3(x - 0.2 + p * 0.2, 0.49, z + 0.04), 0.09)
			a._box("timber", Vector3(x, 0.13, z + 0.03), Vector3(0.62, 0.24, 0.32))
			a._box("sand", Vector3(x, 0.26, z + 0.03), Vector3(0.54, 0.03, 0.26))
		3: # a cupola furnace, its tap hole glowing
			drum(a, "iron", Vector3(x, 0, z), 0.31, 0.12)
			drum(a, "brick_dark", Vector3(x, 0.12, z), 0.27, 1.05)
			for band in [0.16, 0.62, 1.1]: drum(a, "steel", Vector3(x, band, z), 0.29, 0.07)
			drum(a, "brick_dark", Vector3(x, 1.17, z), 0.19, 0.42)
			drum(a, "steel", Vector3(x, 1.56, z), 0.22, 0.06)
			a._box("iron", Vector3(x, 0.4, z + 0.27), Vector3(0.26, 0.3, 0.05))
			a._box("ember", Vector3(x, 0.4, z + 0.295), Vector3(0.18, 0.21, 0.02))
			a._box("molten", Vector3(x, 0.35, z + 0.31), Vector3(0.1, 0.09, 0.01))
			light(a, x, z + 0.5, 1.2, 1.0, Color("ff7a2a"))
		4: # the rolling mill: a stand of rollers with a glowing sheet between them
			for post in [-1, 1]: a._box("steel", Vector3(x + post * 0.33, 0.58, z), Vector3(0.13, 1.16, 0.34))
			a._box("steel", Vector3(x, 1.2, z), Vector3(0.84, 0.12, 0.38))
			for r in [0.48, 0.86]:
				for turn in [0.0, PI / 4.0]: a._slab("roller", Vector3(x, r, z), Vector3(0.54, 0.24, 0.24), Basis(Vector3.RIGHT, turn))
			a._box("ember", Vector3(x, 0.67, z + 0.2), Vector3(0.4, 0.045, 0.5))
			for strip in 5: a._slab("ember" if strip % 2 == 0 else "molten", Vector3(x - 0.16 + strip * 0.08, 0.57, z + 0.52), Vector3(0.081, 0.04, 0.3), Basis(Vector3.RIGHT, 0.75))
			light(a, x, z + 0.5, 1.2, 0.9, Color("ff8a3a"))
		5: # the slag yard: a heap glowing in its cracks, or a ladle
			if other:
				for post in [-1, 1]: a._box("iron", Vector3(x + post * 0.34, 0.55, z), Vector3(0.07, 1.1, 0.07))
				a._box("iron", Vector3(x, 1.1, z), Vector3(0.78, 0.07, 0.07))
				a._box("steel", Vector3(x, 0.96, z), Vector3(0.03, 0.26, 0.03))
				for part in [[0.3, 0.17, 0.14], [0.44, 0.22, 0.2], [0.64, 0.25, 0.14]]: drum(a, "iron", Vector3(x, part[0], z), part[1], part[2])
				drum(a, "ember", Vector3(x, 0.77, z), 0.21, 0.025)
			else:
				for r in 16: # lumps, higher toward the middle
					var out := 0.4 * sqrt(rnd(r, 40.0))
					var tall := 0.74 * (1.0 - out / 0.46)
					var at := Vector3(x + out * cos(r * 2.4), 0.08 + tall * 0.7, z + out * sin(r * 2.4))
					a._box("slag", at, Vector3(0.24, 0.2, 0.24), r)
					a._box("ember" if r % 3 != 0 else "molten", at - Vector3(0, 0.03, 0), Vector3(0.27, 0.035, 0.2), r + 0.5)
				drum(a, "slag", Vector3(x, 0, z), 0.3, 0.42)
				light(a, x, z + 0.3, 1.0, 0.8, Color("ff6a1a"))
		6: # the boiler room: a riveted copper boiler, its gauge and valve
			drum(a, "iron", Vector3(x, 0, z), 0.27, 0.16)
			drum(a, "copper", Vector3(x, 0.16, z), 0.3, 0.86)
			drum(a, "copper", Vector3(x, 1.02, z), 0.22, 0.12)
			for band in [0.22, 0.58, 0.94]: drum(a, "steel", Vector3(x, band, z), 0.315, 0.045)
			a._box("copper", Vector3(x, 1.28, z), Vector3(0.1, 0.4, 0.1))
			a._box("copper", Vector3(x + side * 0.2, 1.44, z), Vector3(0.46, 0.1, 0.1))
			a._box("brass", Vector3(x, 0.77, z + 0.3), Vector3(0.24, 0.17, 0.05))
			a._box("brass", Vector3(x, 0.77, z + 0.3), Vector3(0.17, 0.24, 0.05))
			a._box("pale", Vector3(x, 0.77, z + 0.33), Vector3(0.15, 0.15, 0.012))
			a._slab("dark", Vector3(x + 0.02, 0.79, z + 0.34), Vector3(0.018, 0.09, 0.01), Basis(Vector3.BACK, -0.7))
			for turn in [0.0, PI / 4.0, PI / 2.0, -PI / 4.0]: a._slab("valve", Vector3(x, 0.4, z + 0.33), Vector3(0.04, 0.22, 0.035), Basis(Vector3.BACK, turn))
			for puff in 3: a._box("steam", Vector3(x - side * (0.1 + puff * 0.07), 1.3 + puff * 0.17, z + 0.08), Vector3(0.14 + puff * 0.05, 0.12, 0.13), puff)
		7: # the cooling floor: racks of glass pins, still glowing
			for post in [-1, 1]: a._box("iron", Vector3(x + post * 0.36, 0.68, z), Vector3(0.055, 1.36, 0.28))
			for shelf in 3:
				a._box("iron", Vector3(x, 0.08 + shelf * 0.44, z), Vector3(0.76, 0.045, 0.3))
				for p in 4: pin(a, ["molten", "ember", "glass"][shelf], Vector3(x - 0.25 + p * 0.165, 0.1 + shelf * 0.44, z + 0.03), 0.34)
			a._box("iron", Vector3(x, 1.38, z), Vector3(0.8, 0.05, 0.32))
			light(a, x, z + 0.4, 1.2, 0.8, Color("ffa040"))
		8: # the blast door bay: a riveted door leaf edged in hazard stripes, a red lamp above
			a._box("steel", Vector3(x, 0.72, z), Vector3(0.7, 1.4, 0.12))
			for s in 8:
				a._box("hazard" if s % 2 == 0 else "dark", Vector3(x - side * 0.31, 0.11 + s * 0.175, z + 0.065), Vector3(0.09, 0.175, 0.015))
				if s < 4: a._box("hazard" if s % 2 == 1 else "dark", Vector3(x - 0.26 + s * 0.175, 1.37, z + 0.065), Vector3(0.175, 0.09, 0.016))
			for bolt in 6: a._box("roller", Vector3(x - 0.13 + 0.3 * (bolt % 2), 0.3 + 0.36 * (bolt / 2), z + 0.075), Vector3(0.07, 0.07, 0.04))
			a._box("roller", Vector3(x + side * 0.02, 0.74, z + 0.09), Vector3(0.42, 0.07, 0.06))
			a._box("iron", Vector3(x, 1.45, z), Vector3(0.18, 0.06, 0.16))
			a._box("alarm", Vector3(x, 1.54, z), Vector3(0.12, 0.13, 0.12))
			light(a, x, z + 0.3, 1.0, 0.7, Color("ff3a2a"))
		9: # the casting hall: a crucible on its gantry, pouring into the channel
			for post in [-1, 1]: a._box("steel", Vector3(x + post * 0.38, 0.86, z - 0.12), Vector3(0.1, 1.72, 0.12))
			a._box("steel", Vector3(x, 1.74, z), Vector3(0.92, 0.13, 0.2))
			for c in [-1, 1]: a._box("iron", Vector3(x + c * 0.18, 1.46, z), Vector3(0.03, 0.5, 0.03))
			var tilt := Basis(Vector3.BACK, side * 0.45)
			for part in [[-0.16, 0.34], [0.0, 0.44], [0.17, 0.5]]:
				for turn in [0.0, PI / 4.0]: a._slab("iron", Vector3(x, 1.12, z) + tilt * Vector3(0, part[0], 0), Vector3(part[1], 0.18, part[1]), tilt * Basis(Vector3.UP, turn))
			a._slab("molten", Vector3(x, 1.12, z) + tilt * Vector3(0, 0.265, 0), Vector3(0.38, 0.03, 0.38), tilt)
			a._box("molten", Vector3(x - side * 0.31, 0.56, z), Vector3(0.06, 1.12, 0.07))
			a._box("ember", Vector3(x - side * 0.31, 0.56, z - 0.03), Vector3(0.11, 1.12, 0.05))
			a._box("molten", Vector3(x - side * 0.31, 0.03, z), Vector3(0.2, 0.05, 0.26))
			light(a, x, z, 1.7, 1.2, Color("ff9a3a"))

# --- What hangs from the crossbar's front beam --------------------------------------

static func _hang(a) -> void:
	var z := END + 0.3
	var y := ROOF - 0.4
	match a.league:
		"nature": # vines with leaves
			for v in 12:
				var x := -4.2 + v * 0.76
				var long := 0.5 + 0.9 * rnd(v, 50.0) + (0.5 if absf(x) > 2.4 else 0.0)
				a._box("leaf_dark", Vector3(x, y - long * 0.5, z), Vector3(0.05, long, 0.05))
				for l in 4: a._box("leaf", Vector3(x + 0.07 * (1 if l % 2 == 0 else -1), y - long * (l + 1) / 4.0, z), Vector3(0.18, 0.1, 0.06))
		"royal": # velvet swags with gold tassels
			for s in 5:
				var x := -3.44 + s * 1.72
				for i in 8:
					var u := (i + 0.5) / 8.0
					var deep := 0.24 + 0.5 * 4.0 * u * (1.0 - u)
					a._box("velvet" if i % 2 == 0 else "velvet_dark", Vector3(x - 0.86 + u * 1.72, y - deep * 0.5, z), Vector3(0.22, deep, 0.05))
				a._box("gilt", Vector3(x - 0.86, y - 0.35, z + 0.04), Vector3(0.09, 0.62, 0.07))
		"spectral": # long icicles, and candles between them
			for i in 22:
				var x := -4.2 + i * 0.4
				var long := 0.2 + 0.7 * rnd(i, 51.0)
				a._box("ice", Vector3(x, y - long * 0.5, z), Vector3(0.08, long, 0.08))
				a._box("ice", Vector3(x, y - long - 0.08, z), Vector3(0.04, 0.16, 0.04))
				if i % 4 == 2:
					a._box("wax", Vector3(x, y - 1.35 - 0.3 * rnd(i, 52.0), z + 0.2), Vector3(0.09, 0.26, 0.09))
					a._box("ghost", Vector3(x, y - 1.15 - 0.3 * rnd(i, 52.0), z + 0.2), Vector3(0.07, 0.14, 0.07))
		"foundry": # chains and hooks, and caged lamps
			for i in 7:
				var x := -3.9 + i * 1.3
				var long := 0.7 + 0.8 * rnd(i, 53.0)
				for l in int(long / 0.12): a._box("steel" if l % 2 == 0 else "iron", Vector3(x, y - 0.06 - l * 0.12, z), Vector3(0.08 if l % 2 == 0 else 0.04, 0.12, 0.04 if l % 2 == 0 else 0.08))
				if i % 2 == 0:
					a._box("steel", Vector3(x + 0.06, y - long - 0.12, z), Vector3(0.18, 0.06, 0.06))
					a._box("steel", Vector3(x + 0.13, y - long - 0.04, z), Vector3(0.05, 0.16, 0.06))
				else:
					a._box("iron", Vector3(x, y - long - 0.06, z), Vector3(0.34, 0.1, 0.34))
					a._box("lamp", Vector3(x, y - long - 0.17, z), Vector3(0.2, 0.12, 0.2))

# --- Colours -----------------------------------------------------------------------

## Nature's year: each Division's leaves, its light and its ground.
const NATURE := [
	{"leaf": "6a9a3a", "dark": "3a6a2a", "bark": "5a4028", "glow": Color("ffdc7a"), "floor": ["5a4a2a", "46401f", "6a8a34", "8a7a48"]}, # 1: the path in
	{"leaf": "7cc04a", "dark": "3f7c34", "bark": "4a3a24", "glow": Color("f0f0a0"), "floor": ["34502a", "284220", "6aa03c", "4a7030"]}, # 2: ferns
	{"leaf": "4e7a4a", "dark": "2c4e38", "bark": "3a342c", "glow": Color("c8dce0"), "floor": ["39423e", "2c3634", "4e7048", "6a8890"]}, # 3: rain
	{"leaf": "86a850", "dark": "4c6e38", "bark": "54442e", "glow": Color("ffe8a0"), "floor": ["5a5c4a", "484c40", "6c8c40", "8a8c78"]}, # 4: the creek
	{"leaf": "7a6a34", "dark": "4a4426", "bark": "3c2c22", "glow": Color("ffb050"), "floor": ["3e2e22", "30241c", "6a5a2c", "8a5c34"]}, # 5: the cellar
	{"leaf": "b8a83c", "dark": "78702a", "bark": "7a5228", "glow": Color("ffc040"), "floor": ["8a6428", "704e20", "c09a3c", "a87c30"]}, # 6: the hives
	{"leaf": "d8702a", "dark": "a8441e", "bark": "4e3424", "glow": Color("ffc070"), "floor": ["6a3e20", "54301a", "d0702a", "b8942e"]}, # 7: the orchard
	{"leaf": "8aa894", "dark": "4c6a5c", "bark": "4a4642", "glow": Color("dcecff"), "floor": ["64727e", "4e5e6a", "b8c8d4", "5c7064"]}, # 8: frost
	{"leaf": "f0b83a", "dark": "b88426", "bark": "6a4a2a", "glow": Color("ffd860"), "floor": ["6a5420", "544218", "e8b840", "a8842c"]}, # the great oak
]
## Royal's floors: [one square, the other, the line between], and its velvet.
const ROYAL := [
	[["8c8078", "5c2840", "8a6420"], "7a2446"], # 1: the gatehouse
	[["5a3a20", "44290f", "c09030"], "2a5a3a"], # 2: the treasury
	[["6a2240", "541a34", "a87828"], "8a2048"], # 3: the audience chamber
	[["5e1c24", "48141c", "9a7028"], "8f1d2c"], # 4: the gallery
	[["94886e", "24386c", "a07c30"], "2a4aa0"], # 5: the herald's hall
	[["9c958c", "66656e", "a08040"], "b8a0b0"], # 6: the ballroom
	[["6a4424", "7c5430", "3a2410"], "3a5a7a"], # 7: the archive
	[["a49c92", "7e746e", "a87c30"], "7a2446"], # 8: the antechamber
	[["581a30", "8a6a30", "d0a040"], "a02038"], # the throne room
]
## Spectral's floors: [one flag, the other, the frost between them].
const SPECTRAL := [
	["5c6470", "4a525e", "8a96a4"], # 1: dust
	["26324c", "1c2640", "46608a"], # 2: the library
	["18244a", "2c3c70", "8a9ec8"], # 3: the mirrors
	["42707c", "305a68", "90c8d0"], # 4: the conservatory
	["3c2850", "2e1e42", "6a4c8a"], # 5: the parlour
	["48505e", "3a4250", "7c8898"], # 6: the music room
	["2a3a50", "1e2c40", "9ab0c4"], # 7: the clocks
	["2c2a2e", "222024", "56606c"], # 8: the bells
	["4c848e", "60989e", "b0e0e8"], # the winter ballroom
]
## Foundry's floors: [one plate, the other, the joint, what glows or stains, its second].
const FOUNDRY := [
	["3a3436", "2c282a", "141010", "4a4246", "2a3444"], # 1: brick and night
	["6a5232", "584428", "2a2014", "8a6e44", "7a603a"], # 2: moulding sand
	["2c2628", "221c1e", "100a0a", "a83c10", "e06a1a"], # 3: the cupolas
	["4a5056", "3c4248", "16181a", "6a3a24", "b05020"], # 4: the mill
	["2a2422", "1e1a18", "0c0808", "c04a10", "ff7a1a"], # 5: slag
	["5a3a2a", "482e22", "1a100c", "8a5434", "a8683c"], # 6: the boilers
	["3c3026", "2e261e", "140e0a", "a86a24", "d8902c"], # 7: the cooling floor
	["484a4e", "3a3c40", "141414", "c89c1c", "a02a1c"], # 8: the blast doors
	["342420", "281a18", "100808", "d05a14", "ffa030"], # the casting hall
]

## The floor's look: [style, tone a, tone b, seam, grid a, grid b] (AlleyInterior's shader).
static func floor_look(league: String, n: int) -> Array:
	match league:
		"royal":
			var r: Array = ROYAL[n - 1][0]
			return [3, r[0], r[1], r[2], r[2], r[2]]
		"spectral":
			var s: Array = SPECTRAL[n - 1]
			return [4, s[0], s[1], s[2], s[2], s[0]]
		"foundry":
			var f: Array = FOUNDRY[n - 1]
			return [5, f[0], f[1], f[2], f[3], f[4]]
	var g: Array = NATURE[n - 1].floor
	return [6, g[0], g[1], g[2], g[3], NATURE[n - 1].leaf]

## Each part's colour and whether it glows (unshaded), beside the League's own structure.
static func palette(league: String, n: int) -> Dictionary:
	match league:
		"royal":
			var gilt := "f0c860" if n == 9 else "d0a848"
			var velvet := Color(ROYAL[n - 1][1])
			return {"gilt": [Color(gilt), false], "velvet": [velvet, false], "velvet_dark": [velvet.darkened(0.3), false], "wax": [Color("f4ead0"), false],
				"flame": [Color("ffd880"), true], "marble": [Color("e4dcd0"), false], "walnut": [Color("5a341c"), false], "coin": [Color("ffc83c"), false],
				"book_a": [Color("8a2c34"), false], "book_b": [Color("2c5a4a"), false], "book_c": [Color("b08a4a"), false], "dark": [Color("1e100c"), false],
				"canvas_a": [Color("27407c"), false], "canvas_b": [Color("d8c8a0"), false], "banner": [Color("2a4aa0"), false], "gem": [Color("c02440"), false],
				"crystal": [Color("d8f0ff"), true], "mirror": [Color("8a9cb4"), false], "glint": [Color("dce8f4"), true], "carpet": [Color("a02038"), false]}
		"spectral":
			return {"iron": [Color("1a2032"), false], "silver": [Color("d8e6f0") if n == 9 else Color("9aa8b8"), false], "wax": [Color("dce4ec"), false], "ghost": [Color("a8f0ff") if n != 5 else Color("c8b0ff"), true],
				"ghost_dim": [Color("70b8c8") if n != 5 else Color("8060c8"), true], "sheet": [Color("d4dae2"), false], "sheet_shade": [Color("96a0b0"), false], "page": [Color("c8ccd0"), false],
				"book_a": [Color("4a3a6a"), false], "book_b": [Color("2c4a6a"), false], "book_c": [Color("5c6a78"), false], "mirror": [Color("3a5490"), false],
				"slate": [Color("48546a"), false], "ice": [Color("a8dce8"), false], "ice_dark": [Color("5c94a4"), false], "cloth": [Color("5a3a7a"), false], "cloth_dark": [Color("3c2656"), false],
				"dark": [Color("0c1020"), false], "clock": [Color("3a2c34") if n == 8 else Color("4a3a46"), false], "bronze": [Color("8a6a44"), false], "frost": [Color("dcf4fa"), false]}
		"foundry":
			return {"pipe": [Color("a85a30") if n in [6, 9] else Color("5a4a44"), false], "pipe_low": [Color("3c3436"), false], "iron": [Color("2e2a2c"), false], "steel": [Color("6a6c72"), false],
				"valve": [Color("c0342a"), false], "molten": [Color("ffdc80"), true], "ember": [Color("ff7a1e"), true], "lamp": [Color("ffc070"), true], "alarm": [Color("ff4030"), true],
				"brick": [Color("6a3a2e"), false], "brick_dark": [Color("4c2c26"), false], "pale": [Color("dcc8a0"), false], "timber": [Color("7a5630"), false], "sand": [Color("a8804c"), false],
				"dark": [Color("141212"), false], "roller": [Color("9a9ea6"), false], "slag": [Color("5a4a44"), false], "copper": [Color("c0703a"), false], "brass": [Color("d8a848"), false],
				"steam": [Color("c8ccd0"), false], "glass": [Color("c87830"), true], "hazard": [Color("e8b828"), false]}
	var year: Dictionary = NATURE[n - 1]
	return {"bark": [Color(year.bark), false], "ring": [Color("c8a068"), false], "moss": [Color("5c8a34") if n != 8 else Color("c8d8dc"), false], "leaf": [Color(year.leaf), false], "leaf_dark": [Color(year.dark), false],
		"wood": [Color("9a7440"), false], "iron": [Color("2c2c26"), false], "tin": [Color("6a7680"), false], "glow": [year.glow, true], "stone": [Color("6c7468"), false], "water": [Color("3a7c94"), true], "foam": [Color("d0ecf0"), true],
		"drip": [Color("a0c4d0"), true], "stem": [Color("e0cfa8"), false], "cap": [Color("b8482a"), false], "spot": [Color("f4e8cc"), false], "straw": [Color("d0a040"), false], "comb": [Color("e8a828"), false],
		"hive": [Color("ece4cc"), false], "dark": [Color("20160c"), false], "bee": [Color("ffc828"), true], "apple": [Color("d02c24"), false], "briar": [Color("38502e"), false], "frost": [Color("e4f0f8"), false], "flower": [Color("ffffff"), true]}
