extends RefCounted
## STAGES (owner, 2026-12-26: "Do all of the stage lanes look about the same with
## little various? If so, that needs to be corrected."): the strip beside the lane is
## each League's own, and each room's own.
const Alley = preload("res://src/presentation/alley_interior.gd")
const Sides = preload("res://src/presentation/alley_sides.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const ALL := ["house", "neon", "salvage", "royal", "spectral", "foundry", "nature"]
const MOST_TRIANGLES := 14000 # a phone's share for the whole alley
const MOST_PIECES := 24 # one draw each

static func run() -> Array[String]:
	var failures: Array[String] = []
	var shapes := {} # league -> [each room's shape]
	for league in ALL:
		shapes[league] = []
		for room in range(1, 10):
			var at := "%s room %d" % [league, room]
			var alley = Alley.new()
			alley.build(league, mini(room, 8), room == 9)
			var points := PackedVector3Array()
			var pieces := 0
			for part in alley.get_children():
				if not part is MeshInstance3D: continue
				pieces += 1
				points.append_array(part.mesh.get_faces())
				var worn: Material = part.material_override
				var colour = worn.get_shader_parameter("albedo") if worn is ShaderMaterial else worn.albedo_color
				if colour == Color.MAGENTA: failures.append("STAGES: %s has no colour for %s" % [at, part.name])
			var gutter: float = Lane.LANE_HALF_WIDTH + Lane.GUTTER_WIDTH
			var over := 0
			for p in points:
				if not p.is_finite(): failures.append("STAGES: %s has a broken corner" % at); break
				if absf(p.x) < gutter and p.y > 0.0 and p.y < 2.0 and p.z > Sides.END: over += 1
			if over > 0 and league in Sides.LEAGUES: failures.append("STAGES: %s puts %d corners over the lane or its gutters" % [at, over])
			if league in Sides.LEAGUES:
				if points.size() / 3 > MOST_TRIANGLES: failures.append("STAGES: %s draws %d triangles (most %d)" % [at, points.size() / 3, MOST_TRIANGLES])
				if pieces > MOST_PIECES: failures.append("STAGES: %s takes %d draws (most %d)" % [at, pieces, MOST_PIECES])
				if Sides.floor_look(league, room).size() != 6: failures.append("STAGES: %s has no floor of its own" % at)
			shapes[league].append(hash(points))
			alley.free()
	for league in Sides.LEAGUES:
		var own := {}
		for shape in shapes[league]: own[shape] = true
		if own.size() != 9: failures.append("STAGES: %s has %d different rooms beside the lane, not 9" % [league, own.size()])
		var floors := {}
		for room in range(1, 10): floors[str(Sides.floor_look(league, room))] = true
		if floors.size() != 9: failures.append("STAGES: %s has %d different floors, not 9" % [league, floors.size()])
	for room in 9:
		var seen := {}
		for league in ALL: seen[shapes[league][room]] = league
		if seen.size() != ALL.size(): failures.append("STAGES: in room %d two Leagues share one lane side" % (room + 1))
	return failures
