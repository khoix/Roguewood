extends SceneTree
## W20-21 (owner, 2026-12-18): the Puzzle Challenge solver. Searches real Jolt rolls
## (the game's own LaneWorld, House Ball, the practice lane's rules) for throw lines
## that leave exactly a pattern of pins standing, on a rack that is not reset between
## rolls (Pattern Recognition) or in one frame (Last Man Standing). Read-only: it
## never touches saves or content, and the game never loads it.
##
## Run with fixed steps, so the physics advances as fast as the CPU allows:
##   godot --headless --fixed-fps 60 --path . -s tools/puzzle_solver.gd -- \
##     --pattern=10 --rack=10:pin.anchor --rolls=2 [--beam=6] [--grid=coarse] [--workers=12] [--out=path]
## --rack lists spot:pin pairs (the rest are Wood); several racks: --rack=… --rack=…
## --min-rolls=N keeps searching to N rolls after a first solve (for forgiving lines).
## --charms=a,b scores lines with those Charms; --finish-frame throws a frame's second
## ball into the gutter (Last Man Standing). --replay="x,aim,power,spin;…" replays one
## line and scores it; with --around it counts how many one-step nudges of the line's
## last throw still leave --pattern (docs/handoffs/W20-21.md).
## A throw is the Assist panel's own controls (position, aim, power, spin), so every
## line it prints can be entered by a player.
const Lane = preload("res://src/simulation/lane_spec.gd")
const World = preload("res://src/simulation/lane_world.gd")
const Profiles = preload("res://src/simulation/item_physics.gd")
const Mapper = preload("res://src/input/launch_mapper.gd")
const ContentSet = preload("res://src/rules/content_set.gd")
const FrameBuilder = preload("res://src/rules/frame_builder.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const MAX_TICKS := 4000

var catalogue: Dictionary
var min_rolls := 1 # keep searching to this depth after a first solution, for more forgiving lines
var workers := 12
var active := 0
var simulated := 0
var _serial := 0

func _initialize() -> void:
	call_deferred("_run")

## The Assist panel's grid: position in 0.05 steps, aim in 0.25°, power in 0.05, spin in 0.25.
static func grid(name: String) -> Array:
	var xs: Array = []
	var angles: Array = [0.0]
	var spins: Array = [0.0]
	var powers: Array = [0.8]
	match name:
		"coarse":
			for i in range(-16, 17, 2): xs.append(i * 0.05)
			angles = [-2.0, 0.0, 2.0]
			spins = [-1.0, -0.5, 0.0, 0.5, 1.0]
			powers = [0.6, 1.0]
		"medium":
			for i in range(-16, 17, 2): xs.append(i * 0.05)
			angles = [-2.0, 0.0, 2.0]
			spins = [-1.0, 0.0, 1.0]
			powers = [0.6, 1.0]
		"fine":
			for i in range(-16, 17): xs.append(i * 0.05)
			angles = [-3.0, -1.5, 0.0, 1.5, 3.0]
			spins = [-1.0, -0.5, 0.0, 0.5, 1.0]
			powers = [0.5, 0.75, 1.0]
		_:
			for i in range(-16, 17, 4): xs.append(i * 0.05)
	var out: Array = []
	for x in xs:
		for a in angles:
			for s in spins:
				for p in powers:
					out.append({"start_x": snappedf(x, 0.01), "angle_deg": a, "power": p, "spin": s})
	return out

func _run() -> void:
	catalogue = ContentSet.load_set("practice").catalogue
	var pattern: Array = []
	var racks: Array = []
	var rolls := 2
	var beam := 6
	var grid_name := "coarse"
	var out_path := ""
	var replay: Array = []
	var around := false
	for arg in OS.get_cmdline_user_args():
		var key := arg.get_slice("=", 0)
		var value := arg.trim_prefix(key + "=")
		match key:
			"--pattern": pattern = Array(value.split(",")).map(func(s): return int(s))
			"--rack":
				var pins := {}
				for i in range(1, 11): pins[i] = "pin.wood"
				for pair in value.split(",", false):
					pins[int(pair.get_slice(":", 0))] = pair.get_slice(":", 1)
				racks.append(pins)
			"--rolls": rolls = int(value)
			"--beam": beam = int(value)
			"--grid": grid_name = value
			"--workers": workers = int(value)
			"--out": out_path = value
			"--finish-frame": finish_frame = true
			"--around": around = true
			"--min-rolls": min_rolls = int(value)
			"--charms": charms = Array(value.split(",", false))
			"--replay": replay = Array(value.split(";")).map(func(t):
				var v: PackedStringArray = t.split(",")
				return {"start_x": float(v[0]), "angle_deg": float(v[1]), "power": float(v[2]), "spin": float(v[3])})
	if racks.is_empty():
		var wood := {}
		for i in range(1, 11): wood[i] = "pin.wood"
		racks.append(wood)
	pattern.sort()
	if not replay.is_empty() and around:
		print("PUZZLE_AROUND ", JSON.stringify(await tolerance(racks[0], pattern, replay)))
		quit()
		return
	if not replay.is_empty():
		var profiles := Profiles.profiles(catalogue, racks[0])
		var rack := Lane.fresh_rack()
		for i in replay.size():
			var into: Array = [null]
			_roll(rack, profiles, replay[i], i + 1, into, 0)
			while active > 0: await physics_frame
			print("PUZZLE_REPLAY roll=%d standing=%s knockdowns=%s gutter=%s" % [i + 1, str(into[0].knockdown_log.standing), JSON.stringify(into[0].knockdown_log.knockdowns), str(into[0].knockdown_log.gutter)])
			rack = into[0].rack_after
		print("PUZZLE_REPLAY scores=", await score_line(racks[0], replay))
		quit()
		return
	var started := Time.get_ticks_msec()
	var results: Array = []
	for pins in racks:
		var result: Dictionary = await solve(pins, pattern, rolls, beam, grid(grid_name))
		results.append(result)
		print("PUZZLE_RESULT ", JSON.stringify(result))
	print("PUZZLE_SOLVER pattern=%s rolls=%d sims=%d seconds=%.1f" % [str(pattern), rolls, simulated, (Time.get_ticks_msec() - started) / 1000.0])
	if not out_path.is_empty():
		var file := FileAccess.open(out_path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"pattern": pattern, "rolls": rolls, "grid": grid_name, "beam": beam, "results": results}, "  "))
	quit()

## Beam search over rack states. A state's survivors carry into the next roll as the
## game carries them (rack_after); a state that has lost a pattern pin is dropped.
func solve(pins: Dictionary, pattern: Array, rolls: int, beam: int, launches: Array) -> Dictionary:
	var rack_name := {}
	for spot in pins:
		if pins[spot] != "pin.wood": rack_name[str(spot)] = pins[spot]
	var states: Array = [{"rack": Lane.fresh_rack(), "path": [], "standing": range(1, 11)}]
	var solutions: Array = []
	var depth_found := 0
	for depth in range(1, rolls + 1):
		var jobs: Array = []
		for state in states:
			for controls in launches:
				jobs.append({"state": state, "controls": controls})
		var reports: Array = await _batch(jobs, pins, depth)
		var children := {}
		for i in jobs.size():
			var report: Dictionary = reports[i]
			if report.is_empty(): continue
			var standing: Array = report.knockdown_log.standing.duplicate()
			standing.sort()
			if bool(report.knockdown_log.gutter): continue
			if pattern.any(func(spot): return spot not in standing): continue
			var path: Array = jobs[i].state.path.duplicate()
			path.append(jobs[i].controls)
			if standing == pattern:
				solutions.append(path)
				continue
			var key := str(standing)
			if not children.has(key):
				children[key] = {"rack": report.rack_after, "path": path, "standing": standing, "ways": 0}
			children[key].ways += 1
		if not solutions.is_empty() and depth_found == 0:
			depth_found = depth
		if depth_found > 0 and depth >= min_rolls:
			break
		var ranked: Array = children.values()
		# Fewest extra pins first; among equals, the leave the most throws reach.
		ranked.sort_custom(func(a, b): return a.standing.size() < b.standing.size() or (a.standing.size() == b.standing.size() and a.ways > b.ways))
		states = ranked.slice(0, beam)
		if states.is_empty(): break
	var closest: Array = [] if states.is_empty() else states[0].standing
	var scores := {}
	if not solutions.is_empty():
		scores = await score_line(pins, solutions[0])
	return {"scores": scores, "rack": rack_name, "pattern": pattern, "solved": not solutions.is_empty(), "rolls_needed": depth_found,
		"lines": solutions.size(), "first": solutions[0] if not solutions.is_empty() else [], "closest": closest,
		"all": solutions.slice(0, 60)}

## Replays a line and scores it frame by frame (two rolls a frame) as the game would,
## with the Charms given, at the best release grade (the player sets the target where
## the ball crosses) and at a clean one. A line that solves on a frame's first roll in
## Last Man Standing still throws that frame's second ball: here, into the gutter.
var charms: Array = []
const GUTTER := {"start_x": -0.8, "angle_deg": -4.0, "power": 0.5, "spin": 0.0}
var finish_frame := false # Last Man Standing: a frame's second ball is always thrown
func score_line(pins: Dictionary, line: Array) -> Dictionary:
	var throws: Array = line.duplicate()
	if finish_frame and throws.size() % 2 == 1: throws.append(GUTTER)
	var profiles := Profiles.profiles(catalogue, pins)
	var rack := Lane.fresh_rack()
	var reports: Array = []
	for i in throws.size():
		var into: Array = [null]
		_roll(rack, profiles, throws[i], 1 + i % 2, into, 0)
		while active > 0: await physics_frame
		reports.append(into[0])
		rack = into[0].rack_after
	var out := {"standing": reports[-1].knockdown_log.standing}
	for grade in ["perfect", "sweet", "clean", "miss"]:
		var total := 0
		var i := 0
		while i < reports.size():
			var frame: Array = reports.slice(i, i + 2).map(func(r): return r.duplicate(true))
			for r in frame:
				if not bool(r.knockdown_log.gutter): r.roll_result.accuracy = grade
			var single: bool = frame.size() == 1 and frame[0].roll_result.fallen_positions.size() < 10
			var built := FrameBuilder.build({"pins": pins, "charms": charms}, catalogue, frame, {}, {"match_frame": 1 + i / 2, "match_score": total, "single_roll": single})
			var result: Dictionary = Rules.resolve(built.frame) if built.ok else {"ok": false, "errors": built.errors}
			if not result.get("ok", false):
				push_warning("Could not score: " + str(result.get("errors", [])))
				total = -1
				break
			total += int(result.score)
			i += 2
		out[grade] = total
	return out

## How forgiving a line is: its last throw nudged by one step of each Assist control
## (position 0.01 and 0.05, aim 0.25°, power 0.05, spin 0.25), each way. Returns how
## many of the nudged throws still leave exactly the pattern.
func tolerance(pins: Dictionary, pattern: Array, line: Array) -> Dictionary:
	var profiles := Profiles.profiles(catalogue, pins)
	var rack := Lane.fresh_rack()
	for i in line.size() - 1:
		var into: Array = [null]
		_roll(rack, profiles, line[i], 1 + i % 2, into, 0)
		while active > 0: await physics_frame
		rack = into[0].rack_after
	var last: Dictionary = line[-1]
	var nudges := {"start_x": [0.01, 0.05], "angle_deg": [0.25], "power": [0.05], "spin": [0.25]}
	var jobs: Array = []
	var names: Array = []
	for key in nudges:
		for step in nudges[key]:
			for sign in [-1.0, 1.0]:
				var t: Dictionary = last.duplicate()
				t[key] = float(t[key]) + sign * step
				jobs.append({"state": {"rack": rack}, "controls": t})
				names.append("%s%+.2f" % [key, sign * step])
	var reports: Array = await _batch(jobs, pins, line.size())
	var held: Array = []
	for i in reports.size():
		var standing: Array = reports[i].knockdown_log.standing.duplicate() if not reports[i].is_empty() else []
		standing.sort()
		if standing == pattern: held.append(names[i])
	return {"pattern": pattern, "nudged": jobs.size(), "held": held.size(), "which": held}

func _batch(jobs: Array, pins: Dictionary, roll_index: int) -> Array:
	var reports: Array = []
	reports.resize(jobs.size())
	var profiles := Profiles.profiles(catalogue, pins)
	for i in jobs.size():
		while active >= workers: await physics_frame
		_roll(jobs[i].state.rack, profiles, jobs[i].controls, roll_index, reports, i)
	while active > 0: await physics_frame
	return reports

func _roll(rack: Dictionary, profiles: Dictionary, controls: Dictionary, roll_index: int, into: Array, index: int) -> void:
	active += 1
	_serial += 1
	var view := SubViewport.new()
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	root.add_child(view)
	var world := World.new()
	view.add_child(world)
	world.rules = Profiles.roll_rules(catalogue.get("ball.house", {}), {}, false, {}, roll_index)
	world.setup(rack.duplicate(true), null, profiles)
	world.commit(Mapper.from_controls(controls, "solver-%d" % _serial, roll_index))
	for i in MAX_TICKS:
		if world.state == "finished": break
		await physics_frame
	into[index] = world.report.duplicate(true) if world.state == "finished" else {}
	view.queue_free()
	simulated += 1
	active -= 1
