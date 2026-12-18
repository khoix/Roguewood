extends SceneTree
## J02 throw journey (E04 straight, E05 curve/controls). Drives the real shell and
## throw lab through Input.parse_input_event touch, drag, mouse and focused-control
## actions; no lab callbacks are invoked directly. Run with --fixed-fps 60 for
## deterministic time.
const Contracts = preload("res://src/contracts/contracts.gd")
const Rules = preload("res://src/rules/frame_rules.gd")
const Lane = preload("res://src/simulation/lane_spec.gd")
const LaneWorld = preload("res://src/simulation/lane_world.gd")
const Mapper = preload("res://src/input/launch_mapper.gd")
const Ring = preload("res://src/input/target_ring.gd")
const Held = preload("res://src/input/held_ball.gd")
const ROLL_FRAMES := 1800
const PORTRAIT := Vector2i(450, 800)
const LANDSCAPE := Vector2i(800, 450)
var failures: Array[String] = []
var artifact_dir := ""
var scene: Control
var lab: Control
var trials_path := ""
var cues: Array = [] # E05-R1b throw cues in order: [id, charge]

func _initialize() -> void:
	call_deferred("_run")

func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)
		printerr("FAIL: " + label)

func _wait_for(predicate: Callable, label: String, frames: int = 240) -> bool:
	for i in frames:
		if predicate.call():
			return true
		await process_frame
	if predicate.call():
		return true
	_check(false, "Timeout: " + label)
	return false

func _capture(label: String) -> void:
	var lab_state: String = lab.state if lab else "-"
	print("J02 %s screen=%s lab=%s frame=%s roll=%s cancels=%s" % [label, scene.screen, lab_state, lab.frame_number if lab else 0, lab.roll_index if lab else 0, lab.cancels if lab else 0])
	if artifact_dir.is_empty() or DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty():
		_check(false, "No rendered image: " + label)
	elif image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot save screenshot: " + label)

func _accept() -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = "ui_accept"
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame

## Canvas position -> window position; the viewport maps it back on delivery.
func _window(canvas: Vector2) -> Vector2:
	return root.get_screen_transform() * canvas

func _touch(canvas: Vector2, pressed: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = _window(canvas)
	event.pressed = pressed
	event.canceled = canceled
	Input.parse_input_event(event)
	await process_frame

func _drag(canvas: Vector2, relative: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.index = 0
	event.position = _window(canvas)
	event.relative = relative
	Input.parse_input_event(event)
	await process_frame

## Holds the ball, slides sideways, then flicks along step; returns the release point.
## Gesture distances are written for a 720-wide layout; UI-3 lays portrait out 540
## wide, so they scale with the screen's shorter side (the model reads them so).
func _px() -> float:
	return minf(lab.size.x, lab.size.y) / 720.0

func _gesture(slide: Vector2, slide_frames: int, step: Vector2, step_frames: int, release: bool = true) -> Vector2:
	slide *= _px()
	step *= _px()
	var at: Vector2 = lab.ball_screen_position()
	await _touch(at, true)
	for i in slide_frames:
		at += slide / slide_frames
		await _drag(at, slide / slide_frames)
	for i in step_frames:
		at += step
		await _drag(at, step)
	if release:
		await _touch(at, false)
	return at

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	# Device profile: phone portrait (450x800 window -> 720x1280 canvas) in both
	# headless and rendered runs, so the same gestures mean the same thing.
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _accept()
	await _wait_for(func(): return scene.screen == "session" and scene.lab != null, "session with throw lab")
	lab = scene.lab
	lab.throw_cue.connect(func(id, charge): cues.append([id, charge]))
	# Fixture: keep the device-trial log as evidence instead of in user://.
	trials_path = artifact_dir.path_join("trials.jsonl") if not artifact_dir.is_empty() else ""
	if not trials_path.is_empty():
		DirAccess.remove_absolute(trials_path)
	lab.trial_log_path = trials_path
	# Practice (E09): this journey tests throwing, so the Division's targets are off.
	await _focus_accept(scene.options)
	lab.settings_panel.use_practice() # UI-39: a test fixture now, not a player option
	await process_frame
	# The owner's phone defaults (2026-11-08): flick sensitivity 0.4 and the flat spin
	# view. This journey's gestures are calibrated at sensitivity 1.0 and its first
	# checks are of the depth view, so it sets both through the Options controls.
	_check(is_equal_approx(lab.settings.sensitivity, 0.4) and lab.settings.spin_view == "depth" and lab.settings_panel.sensitivity.min_value == 0.25,
		"the defaults are flick sensitivity ×0.4 (slider from ×0.25) and depth spin")
	lab.settings_panel.sensitivity.value = 1.0
	lab.settings_panel.spin_view.select(1)
	lab.settings_panel.spin_view.item_selected.emit(1)
	_check(is_equal_approx(lab._flick.tuning.sensitivity, 1.0) and lab.settings.spin_view == "depth", "Options set sensitivity ×1.0 and depth spin")
	lab.settings_panel.close.grab_focus()
	await _accept()
	_check(scene.session_menu.visible and scene.settings_list.visible and scene.options.has_focus(), "UI-15: Back from Throw Settings returns to the menu's Game Settings page")
	scene.settings_back.grab_focus()
	await _accept()
	_check(scene.menu_list.visible and not scene.settings_list.visible and scene.settings_entry.has_focus(), "Game Settings' Back returns to the menu's entries")
	scene.resume.grab_focus()
	await _accept()
	_check(lab.division.practice, "practice mode via Options")
	await _wait_for(func(): return lab.state == "aim" and lab.lane.state == "ready", "aim state")
	for i in 3: await process_frame
	await _capture("aim")
	var lane_before: Node = lab.lane
	var ball_home: Vector3 = lab.lane.ball_position()
	await _cancellations(lane_before, ball_home)
	var frame := await _two_roll_frame()
	await _gutter_frame()
	await _replays(frame)
	await _curves_and_target()
	await _held_ball()
	await _spin_models()
	await _every_ball_turns()
	await _flat_spin()
	await _mouse_throw()
	await _assist_throw()
	await _landscape_throw()
	_check_trial_log()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if not failures.is_empty(): await _capture("failure")
	if failures.is_empty(): print("ROGUEWOOD_J02_OK")
	quit(0 if failures.is_empty() else 1)

func _cancellations(lane_before: Node, ball_home: Vector3) -> void:
	# UI-43 (owner, 2026-11-23): the aim hint is one line in a pill just above the
	# cards, clear of the ball, and stays until the ball is touched.
	var pill: Control = lab.toasts.hint_pill
	_check(lab.prompt.visible and pill.visible and lab.prompt.text.begins_with("Hold the ball") and not lab.prompt.text.contains("\n")
		and pill.get_global_rect().end.y <= lab.card_hand.get_global_rect().position.y and pill.get_global_rect().position.y >= lab.toasts.top_limit - 1.0,
		"UI-43: the aim hint is one line just above the cards, below the ball (%s, pill %s, ball y %.0f)" % [lab.prompt.text, str(pill.get_global_rect()), lab.ball_screen_position().y])
	# Sideways placement released without a flick.
	var entered := [0]
	var count := _watch_aim_controls(entered)
	var lifted := await _gesture(Vector2(90, 0), 6, Vector2.ZERO, 0, false)
	_check(lab.state == "holding", "touch on ball starts hold")
	_check(not lab.prompt.visible and lab.toasts.texts().is_empty(), "UI-43: touching the ball clears the hint; nothing shows over the swirl")
	_check(lab.lane.ball_position().x > ball_home.x + 0.05, "ball follows sideways drag")
	# E05-R3 (owner, 2026-11-08): below its start point the held ball follows the
	# finger back over the approach instead of stopping at the foul line.
	var resting_y: float = lab.ball_screen_position().y
	lifted += Vector2(0, 90) * _px()
	await _drag(lifted, Vector2(0, 90) * _px())
	for i in 6: await process_frame # the ball swings down after the finger (E05-R4)
	_check(lab.state == "holding" and lab.lane.aim_ball.position.z > ball_home.z + 0.05 and lab.ball_screen_position().y > resting_y + 20.0,
		"below its start the held ball follows the finger down (z %.2f -> %.2f)" % [ball_home.z, lab.lane.aim_ball.position.z])
	await _touch(lifted, false) # the finger lifts where it is (the held ball floats above it)
	node_added.disconnect(count)
	_check(entered[0] == 0, "holding and cancelling preserve the bar and hand controls (%d)" % entered[0])
	_check(lab.state == "aim" and lab.cancels == 1 and lab.last_cancel == "short", "sideways-only release cancels")
	_check(not lab.prompt.visible and not lab.toasts.texts().is_empty() and String(lab.toasts.texts()[0]).begins_with("No throw (short)"),
		"UI-43: a cancel is a brief toast; the hint stays away once the ball was touched (%s)" % str(lab.toasts.texts()))
	# Slow upward drag, then an OS-cancelled touch.
	await _gesture(Vector2.ZERO, 0, Vector2(0, -8), 30)
	_check(lab.cancels == 2 and lab.last_cancel == "slow", "slow drag cancels")
	await _gesture(Vector2.ZERO, 0, Vector2(0, -40), 3, false)
	await _touch(lab.ball_screen_position(), false, true)
	_check(lab.cancels == 3 and lab.last_cancel == "touch_canceled", "OS touch cancel cancels")
	# Touching the lane away from the ball moves the target and never throws.
	var target_before: float = lab.target_x
	await _touch(Vector2(60, 400), true)
	await _touch(Vector2(60, 300), false)
	_check(lab.state == "aim" and lab.cancels == 3 and lab.history.is_empty(), "touch off the ball does not throw")
	_check(lab.target_x < target_before, "tap on the lane moves the target")
	_check(lab.lane == lane_before and lab.lane.state == "ready" and lab.lane.launch.is_empty(), "cancellations consume no launch")
	_check(lab.history.is_empty() and lab.roll_index == 1 and lab.frame_number == 1, "cancellations consume no roll")
	_check(lab.lane.ball_position().is_equal_approx(ball_home), "ball returned after cancel")
	await _capture("cancelled")

## Throws until a frame needs a second roll (a strike ends a frame at once).
func _two_roll_frame() -> Array:
	for attempt in 3:
		var launch_index: int = lab.history.size()
		await _gesture(Vector2(attempt * 24, 0), 4, Vector2(0, -32), 8)
		_check(lab.state == "rolling", "straight flick commits a roll")
		_check(not lab.prompt.visible and lab.toasts.texts().is_empty(), "UI-43: no text over the lane while the ball rolls")
		var launch: Dictionary = lab.lane.launch.duplicate(true)
		_check(launch.launch_id == "lab-%d" % (launch_index + 1), "launch ids ignore cancelled gestures")
		_check(launch.roll_index == 1 and launch.spin == 0.0 and launch.direction_x == 0.0, "straight first-roll launch")
		# UI-33 (owner, 2026-11-20): the rolling ball visibly turns. The physics ball
		# carries the grip and the roll spots, and its basis turns as it rolls.
		var ball: Node3D = lab.lane.ball
		var spots: Array = ball.get_children().filter(func(c): return String(c.name).begins_with("RollSpot") or String(c.name).begins_with("FingerHole"))
		var turned_from: Basis = ball.global_transform.basis
		for i in 40: await process_frame
		var turned: float = rad_to_deg(turned_from.get_rotation_quaternion().angle_to(ball.global_transform.basis.get_rotation_quaternion()))
		_check(spots.size() >= 7 and turned > 90.0, "the rolling ball turns as it rolls (%.0f° in 40 frames) and carries its grip and roll spots (%d)" % [turned, spots.size()])
		await _capture("rolling")
		if not await _wait_for(func(): return lab.state == "result", "roll 1 settles", ROLL_FRAMES): return []
		await _capture("roll1")
		var first: Dictionary = lab.history[-1]
		_check_report(first, Lane.fresh_rack())
		_check(not first.knockdown_log.gutter and not first.roll_result.fallen_positions.is_empty(), "straight throw reaches the rack")
		if first.knockdown_log.standing.is_empty():
			await _wait_for(func(): return lab.state == "frame_done", "strike ends frame", ROLL_FRAMES)
			_check(lab.roll_index == 1, "strike has no second roll")
			await _accept()
			continue
		await _wait_for(func(): return lab.state == "aim" and lab.roll_index == 2, "second roll ready")
		var racked: Array = lab.lane.pins.keys()
		racked.sort()
		_check(racked == first.knockdown_log.standing, "only survivors respotted for roll 2")
		_check(not lab.status.text.contains("No throw"), "committed throw clears the cancel note")
		_check(lab.prompt.visible and lab.prompt.text.begins_with("Hold the ball"), "UI-43: the next aim shows the hint again")
		var slip: Button = lab.panels.second_roll
		_check(slip.is_visible_in_tree() and not lab.panels.slip_card.visible and slip.preview.get("standing") == racked,
			"roll two replaces the prior bank with the exact survivors")
		_check(not slip.preview.get("leave", {}).is_empty(), "the slip estimates leaving this rack")
		await _capture("roll2_aim")
		var point: Vector2 = lab.get_global_transform() * lab.screen_point(lab.aim_magnifier.target_point())
		await _touch(point, true)
		await _focus_accept(slip)
		_check(lab._target_touch != -1 and not lab.roll_details.visible, "review cannot capture a target drag")
		await _touch(point, false)
		_check(lab._target_touch == -1, "reticle release is still received")
		var before := [lab.target_x, lab.history.size(), lab.total_score]
		await _focus_accept(slip)
		var details = lab.roll_details
		var bright: Array = []
		for row in details.rack_map.get_children():
			for spot in row.get_children():
				if spot.modulate.a > 0.9: bright.append(int(String(spot.name).get_slice("_", 1)))
		bright.sort()
		_check(details.visible and details.miss_total.text == "%d" % int(slip.preview.leave.score)
			and (slip.preview.spare.is_empty() or details.spare_total.text == "%d" % int(slip.preview.spare.score))
			and bright == racked and details.title_box.get_child_count() == 2,
			"the slip opens score details: the ROLL 2 plaque, the standing rack's tiles and the Miss and Spare tallies")
		await _capture("roll2_details")
		await _ui("ui_focus_next", 1)
		_check(lab.roll_details.body.has_focus(), "Tab stays inside the breakdown")
		await _focus_accept(lab.roll_details.close_button)
		_check(not lab.roll_details.visible and slip.has_focus() and lab.state == "aim" and before == [lab.target_x, lab.history.size(), lab.total_score],
			"checking the leave does not change the target, spend a throw or bank points")
		# Line up on the lowest standing pin using the lab's own camera projection.
		var target: int = first.knockdown_log.standing[0]
		var aim: Vector2 = lab.get_global_transform() * lab._screen(Lane.world(Lane.spot(target).x, Lane.BALL_START_F, Lane.BALL_RADIUS))
		await _gesture(Vector2(aim.x - lab.ball_screen_position().x, 0), 4, Vector2(0, -32), 8)
		_check(lab.state == "rolling" and lab.lane.launch.roll_index == 2, "second roll commits")
		_check(not slip.visible and lab.panels.slip_card.visible, "committing roll two restores the normal slip")
		if not await _wait_for(func(): return lab.state == "result", "roll 2 settles", ROLL_FRAMES): return []
		var second: Dictionary = lab.history[-1]
		_check_report(second, first.rack_after)
		for position in second.roll_result.fallen_positions:
			_check(position in first.knockdown_log.standing and position not in first.roll_result.fallen_positions, "no pin credited in both rolls")
		var wood: Array = []
		for position in range(1, 11):
			wood.append({"position": position, "item_id": "pin.wood", "effects": []})
		var rolls: Array = []
		for report in [first, second]:
			rolls.append(report.roll_result.duplicate(true).merged({"effects": []}))
		for roll in rolls:
			roll.erase("schema_version")
			roll.erase("launch_id")
		var frame := {"schema_version": 1, "pins": wood, "rolls": rolls, "charms": []}
		_check(Rules.validate(frame).is_empty(), "two-roll frame accepted by E02 frame rules")
		await _wait_for(func(): return lab.state == "frame_done", "frame completes", ROLL_FRAMES)
		await _capture("frame")
		return [first, second]
	_check(false, "three consecutive strikes; second roll not exercised")
	return []

func _gutter_frame() -> void:
	if lab.state == "frame_done":
		await _accept()
	await _wait_for(func(): return lab.state == "aim" and lab.roll_index == 1 and lab.lane.pins.size() == 10, "fresh rack after Next Rack")
	_check_slip("after a banked frame", false)
	await _gesture(Vector2(260, 0), 6, Vector2(10, -30), 8)
	_check(lab.state == "rolling" and lab.lane.launch.direction_x > 0.0, "angled flick commits")
	if not await _wait_for(func(): return lab.state == "result", "gutter roll settles", ROLL_FRAMES): return
	await _capture("gutter")
	var report: Dictionary = lab.history[-1]
	_check_report(report, Lane.fresh_rack())
	_check(report.knockdown_log.gutter and report.roll_result.fallen_positions.is_empty(), "gutter ball credits no pinfall")
	_check(report.rack_after.standing.size() == 10, "gutter respots the full rack")
	await _wait_for(func(): return lab.state == "aim" and lab.roll_index == 2 and lab.lane.pins.size() == 10, "roll 2 after gutter keeps ten pins")
	await _focus_accept(lab.panels.second_roll)
	var details = lab.roll_details
	_check(details.banked != null and details.banked.text == "%d BANKED" % int(lab.scored_frames[-1].banked)
		and details.last_log.get_child_count() == lab.scored_frames[-1].steps.size(),
		"the prior frame breakdown remains accessible from the ten-pin leave: its banked plate and score chain")
	await _capture("roll2_details_last")
	await _focus_accept(lab.roll_details.close_button)

## Committed records replay to identical outcomes in fresh worlds (E10 basis).
func _replays(frame: Array) -> void:
	if frame.is_empty(): return
	var racks: Array = [Lane.fresh_rack(), JSON.parse_string(JSON.stringify(frame[0].rack_after, "", true, true))]
	for index in 2:
		var viewport := SubViewport.new()
		viewport.own_world_3d = true
		root.add_child(viewport)
		var world: Node3D = LaneWorld.new()
		viewport.add_child(world)
		world.setup(racks[index])
		_check(world.commit(frame[index].launch).is_empty(), "replay launch accepted")
		await _wait_for(func(): return world.state == "finished", "replay settles", ROLL_FRAMES)
		for key in ["roll_result", "knockdown_log", "final_state", "rack_after"]:
			# Compared as JSON: a replay seeded from a JSON rack reports untouched pins'
			# positions as floats (7.0) where the live world has ints (7).
			_check(JSON.stringify(JSON.parse_string(JSON.stringify(world.report.get(key)))) == JSON.stringify(JSON.parse_string(JSON.stringify(frame[index][key]))), "replay roll %d identical %s" % [index + 1, key])
		viewport.queue_free()
	print("J02 replay rolls=2 checked")

func _check_report(report: Dictionary, rack_in: Dictionary) -> void:
	_check(Contracts.validate_result_for_launch(report.launch, report.roll_result).is_empty(), "result matches launch contract")
	_check(Contracts.validate_log_for_result(report.roll_result, report.knockdown_log).is_empty(), "knockdown log matches result")
	var racked: Array = rack_in.standing.map(func(entry): return int(entry.position))
	var accounted: Array = report.roll_result.fallen_positions + report.knockdown_log.standing
	accounted.sort()
	racked.sort()
	_check(accounted == racked, "every racked pin is either credited once or standing")
	_check(report.rack_after.standing.map(func(entry): return int(entry.position)) == report.knockdown_log.standing, "rack after matches standing")
	print("J02 report launch=%s roll=%d fallen=%s standing=%s gutter=%s accuracy=%s settle=%s ticks=%d" % [report.launch.launch_id, report.launch.roll_index,
		str(report.roll_result.fallen_positions), str(report.knockdown_log.standing), str(report.knockdown_log.gutter), report.roll_result.accuracy,
		report.knockdown_log.settle, report.knockdown_log.ticks])

## Waits for the next throwable aim state, pressing Next Rack when a frame is done
## and Next Match in the shop.
func _ready_to_throw() -> void:
	await _wait_for(func(): return lab.state in ["aim", "frame_done"], "aim or frame done", ROLL_FRAMES)
	if lab.state == "frame_done":
		lab.next_rack.grab_focus()
		await _accept()
	if lab.state == "shop": # match end (E08): leave the Pro Shop without buying
		lab.shop_panel.continue_button.grab_focus()
		await _accept()
	await _wait_for(func(): return lab.state == "aim" and lab.lane.state == "ready", "aim before throw")

## Holds the ball, circles sweep_deg (clockwise positive on screen) starting at the
## circle's bottom (the ball), then flicks straight up. Captures mid-hold if asked.
func _circle_throw(sweep_deg: float, hold_capture: String = "") -> void:
	var radius := 40.0 * _px() # a brisk swirl: 21 degrees a frame is 3.5 turns a second (E05-R4)
	var at: Vector2 = lab.ball_screen_position()
	var center := at + Vector2(0.0, -radius)
	await _touch(at, true)
	for i in int(absf(sweep_deg) / 21.0):
		var angle := deg_to_rad(90.0 + signf(sweep_deg) * 21.0 * (i + 1))
		var next := center + Vector2(cos(angle), sin(angle)) * radius
		await _drag(next, next - at)
		at = next
	if not hold_capture.is_empty():
		_check(lab.curve_ready() and lab.charged_spin() == lab.held_charge(), "after a brisk swing the held ball is curve-ready (sparkle state)")
		_check(lab._flick.orbit_radius > 0.5 * float(lab._flick.tuning.orbit_cap), "the held ball swings out on its tether (radius %.3f)" % lab._flick.orbit_radius)
		var tether: float = lab._flick.ball.distance_to(lab._flick.pivot)
		_check(lab._flick.swirling and tether <= float(lab._flick.tuning.orbit_cap) * float(lab._flick.tuning.tether_stretch) + 1e-4 and tether > 0.0,
			"the ball orbits the touch point inside its own radius (%.3f of cap %.3f)" % [tether, lab._flick.tuning.orbit_cap])
		await _capture(hold_capture)
	for i in 8:
		at += Vector2(0, -32) * _px()
		await _drag(at, Vector2(0, -32) * _px())
	await _touch(at, false)

func _await_result(label: String) -> Dictionary:
	if not await _wait_for(func(): return lab.state == "result", label + " settles", ROLL_FRAMES):
		return {}
	var report: Dictionary = lab.history[-1]
	_check_report(report, lab.rack)
	var crossed: bool = report.knockdown_log.target_crossed
	var grade := Lane.grade_accuracy(crossed, report.knockdown_log.target_offset - report.launch.target_x, report.launch.ring_radius)
	_check(grade == report.roll_result.accuracy, label + " accuracy uses the frozen ring and target")
	return report

func _curves_and_target() -> void:
	await _ready_to_throw()
	# Move the target to just right of the head pin by tapping the lane there.
	var pocket := 0.08
	var tap: Vector2 = lab.get_global_transform() * lab.screen_point(Lane.world(pocket, Lane.TARGET_PLANE_F, 0.0))
	await _touch(tap, true)
	await _touch(tap, false)
	_check(absf(lab.target_x - pocket / Lane.LANE_HALF_WIDTH) < 0.01, "tap moves the target ring under the finger")
	await _capture("target")
	await _magnifier(tap)
	# Short flick: too little travel to throw.
	var cancels: int = lab.cancels
	await _gesture(Vector2.ZERO, 0, Vector2(0, -6), 3)
	_check(lab.cancels == cancels + 1 and lab.last_cancel == "short", "short flick cancels")
	var aimed_in: int = lab.frame_number
	var aimed_roll: int = lab.roll_index
	for sweep in [1260.0, -1260.0]: # a second of brisk swirling each way
		await _ready_to_throw()
		if lab.frame_number != aimed_in:
			# UI-52 (owner, 2026-11-25): each frame starts with the reticle back at the start.
			_check(is_equal_approx(lab.target_x, Ring.default_target(lab._handedness)), "UI-52: a new frame's first ball aims from the start again (%.2f)" % lab.target_x)
			await _touch(tap, true)
			await _touch(tap, false)
			aimed_in = lab.frame_number
		elif lab.roll_index != aimed_roll:
			_check(absf(lab.target_x - pocket / Lane.LANE_HALF_WIDTH) < 0.01, "UI-52: a spare ball keeps the frame's aim")
		cues.clear()
		var label := "curve_right" if sweep > 0.0 else "curve_left"
		await _circle_throw(sweep, label + "_hold" if sweep > 0.0 else "")
		_check(lab.state == "rolling", label + " commits")
		var launch: Dictionary = lab.lane.launch
		_check(signf(launch.spin) == signf(sweep) and Lane.is_curved(launch.spin) and absf(launch.spin) > 0.6 and launch.spin == lab._last_input.charge,
			"%s: a brisk swing charges matching held spin (%+.2f)" % [label, launch.spin])
		_check(cues.map(func(c): return c[0]).slice(0, 2) == ["throw.charge", "throw.curve_ready"] and signf(cues[1][1]) == signf(sweep),
			label + " fires the charge and curve-ready cues in order")
		_check(absf(launch.direction_x) < 0.15, label + " circle barely steers the flick (%.3f)" % launch.direction_x)
		_check(absf(launch.target_x - pocket / Lane.LANE_HALF_WIDTH) < 0.01, label + " launch carries the moved target")
		_check(launch.ring_radius < Ring.RING_MAX and launch.ring_radius >= Ring.RING_MIN, label + " ring contracted while held and froze at release")
		for i in 50: await process_frame
		await _capture(label)
		var report := await _await_result(label)
		if report.is_empty(): return
		var hook := Lane.hook_at_target(report.launch, report.knockdown_log)
		_check(not is_nan(hook) and signf(hook) == signf(sweep) and absf(hook) > 0.05, "%s hooks %+.3f m the matching way" % [label, hook])
		print("J02 %s spin=%+.3f hook_m=%+.3f ring=%.3f accuracy=%s fallen=%s" % [label, launch.spin, hook, launch.ring_radius, report.roll_result.accuracy, str(report.roll_result.fallen_positions)])

func _watch_aim_controls(entered: Array) -> Callable:
	var count := func(node: Node) -> void:
		if lab.hud.is_ancestor_of(node) or lab.card_hand.is_ancestor_of(node):
			entered[0] += 1
	node_added.connect(count)
	return count

## UI-14 (owner, 2026-11-18): dragging the reticle turns the top bar into a magnifier
## of the pin deck around the target; it follows the drag and is gone on release.
func _magnifier(at: Vector2, capture := "magnifier") -> void:
	var mag = lab.aim_magnifier
	var home := at
	_check(not mag.visible and mag.alpha == 0.0 and mag.view.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"%s: before the reticle is moved the magnifier is hidden and renders nothing (a quick tap does not open it)" % capture)
	await _touch(at, true)
	for i in 3: await process_frame
	_check(not mag.visible, "%s: a touch on the lane does not open it at once" % capture)
	for i in 12: await process_frame
	_check(mag.visible and mag.alpha > 0.0, "%s: a touch held on the lane opens it, before any drag" % capture)
	for i in 4:
		at += Vector2(4, 0) * _px()
		await _drag(at, Vector2(4, 0) * _px())
	for i in 10: await process_frame
	var bar: Rect2 = lab.hud.bar.get_global_rect()
	var rect: Rect2 = mag.get_global_rect()
	var portrait: bool = lab.size.y > lab.size.x
	_check(mag.visible and mag.alpha >= 0.99 and mag.view.render_target_update_mode == SubViewport.UPDATE_ALWAYS
		and rect.position.is_equal_approx(bar.position) and rect.size.y >= bar.size.y - 0.5
		and rect.size.x <= bar.size.x + 0.5 and absf(rect.size.x / rect.size.y - mag.ASPECT) < 0.05,
		"%s: while the reticle is dragged the top HUD is a magnifier (%s over the bar %s)" % [capture, str(rect), str(bar)])
	if portrait:
		_check(absf(rect.size.x - bar.size.x) < 1.0, "portrait: the magnifier spans the top bar")
	else:
		var head: Vector2 = lab.get_global_transform() * lab.screen_point(Lane.world(0.0, Lane.HEAD_PIN_F, 0.0))
		_check(not rect.has_point(head), "landscape: the magnifier leaves the pins in view (%s, head pin at %s)" % [str(rect), str(head)])
	_check(mag.view.world_3d == lab._viewport.world_3d, "the magnifier shows the lab's own lane")
	var local := Rect2(Vector2.ZERO, rect.size)
	var head_base: Vector2 = mag.lane_position(Lane.world(0.0, Lane.HEAD_PIN_F, 0.0))
	var head_top: Vector2 = mag.lane_position(Lane.world(0.0, Lane.HEAD_PIN_F, Lane.PIN_HEIGHT))
	var left: Vector2 = mag.lane_position(Lane.world(-Lane.LANE_HALF_WIDTH, Lane.TARGET_PLANE_F, 0.0))
	var right: Vector2 = mag.lane_position(Lane.world(Lane.LANE_HALF_WIDTH, Lane.TARGET_PLANE_F, 0.0))
	var reticle: Vector2 = mag.reticle_position()
	_check(local.has_point(head_base) and local.has_point(head_top) and local.has_point(reticle) and left.x >= 0.0 and right.x <= rect.size.x,
		"%s: the view holds the head pin, base to top, the reticle and the lane's width (pin %s..%s, reticle %s, lane %.0f..%.0f in %s)" % [capture, str(head_base), str(head_top), str(reticle), left.x, right.x, str(rect.size)])
	var on_lane: float = (lab.screen_point(Lane.world(Lane.LANE_HALF_WIDTH, Lane.TARGET_PLANE_F, 0.0)) - lab.screen_point(Lane.world(-Lane.LANE_HALF_WIDTH, Lane.TARGET_PLANE_F, 0.0))).length()
	_check(right.x - left.x >= 4.0 * on_lane, "%s: the magnifier is zoomed in (the lane %.0f px across, against %.0f px on the lane)" % [capture, right.x - left.x, on_lane])
	print("J02 %s magnifier=%s lane_px=%.0f main_lane_px=%.0f zoom=%.1f" % [capture, str(rect.size), right.x - left.x, on_lane, (right.x - left.x) / on_lane])
	_check(mag.camera.global_transform.is_equal_approx(lab._camera.global_transform),
		"%s: the magnifier looks from the player's own camera" % capture)
	var seen: Vector2 = mag.lane_position(mag.target_point())
	_check(reticle.distance_to(seen) < 2.0, "%s: the zoomed ring sits where the zoomed lane shows the target (%s, %s)" % [capture, str(reticle), str(seen)])
	var before: float = lab.target_x
	# W19-12b (G18): moving the target re-lays out nothing: no control of the bar or
	# the hand leaves and re-enters the tree (each move reattached five before).
	var entered := [0]
	var count := _watch_aim_controls(entered)
	# A hand refresh replaces the card descriptions even when the buttons are reused.
	var descriptions: Dictionary = lab.card_hand.card_data.duplicate()
	var step := Vector2(-0.8, 0) * _px()
	for i in 60:
		at += step
		await _drag(at, step)
	await process_frame
	node_added.disconnect(count)
	_check(entered[0] == 0, "%s: 60 target moves reattach no control of the bar or the hand (%d)" % [capture, entered[0]])
	_check(not descriptions.is_empty() and descriptions.keys().all(func(uid): return is_same(descriptions[uid], lab.card_hand.card_data.get(uid))),
		"%s: the drag keeps the same card descriptions" % capture)
	var moved: Vector2 = mag.reticle_position()
	_check(lab.target_x < before and moved.x < reticle.x - 4.0 and local.has_point(moved),
		"%s: the reticle moves across the magnifier with the target (%.0f to %.0f px)" % [capture, reticle.x, moved.x])
	await _drag(home, home - at) # back near the head pin for the capture
	for i in 2: await process_frame
	await _capture(capture)
	await _touch(home, false)
	for i in 15: await process_frame
	_check(not mag.visible and mag.view.render_target_update_mode == SubViewport.UPDATE_DISABLED, "on release the magnifier is gone and stops rendering")
	await _touch(home, true) # the target back where the throws expect it
	await _touch(home, false)
	for i in 3: await process_frame
	_check(not mag.visible, "%s: the restoring tap does not open it" % capture)

func _mouse_button(canvas: Vector2, pressed: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	event.position = _window(canvas)
	event.global_position = event.position
	Input.parse_input_event(event)
	await process_frame

func _mouse_move(canvas: Vector2, relative: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	event.position = _window(canvas)
	event.global_position = event.position
	event.relative = relative
	Input.parse_input_event(event)
	await process_frame

## A desktop mouse drives the same gesture through touch emulation.
## E05-R1b: a swing too weak to sparkle throws straight; the lab-only tuning page
## changes the live model and resets it.
func _held_ball() -> void:
	await _ready_to_throw()
	cues.clear()
	var at: Vector2 = lab.ball_screen_position()
	var center := at + Vector2(0.0, -60.0)
	await _touch(at, true)
	for i in 150: # a slow full circle, 0.4 turns a second: the ball only sways (E05-R4)
		var angle := deg_to_rad(90.0 + 2.4 * (i + 1))
		var next := center + Vector2(cos(angle), sin(angle)) * 60.0
		await _drag(next, next - at)
		at = next
	var weak: float = lab.held_charge()
	_check(weak < 0.25 and not lab.curve_ready() and lab.charged_spin() == 0.0, "a weak swing sways the ball without charging a curve (%.2f)" % weak)
	for i in 8:
		at += Vector2(0, -32) * _px()
		await _drag(at, Vector2(0, -32) * _px())
	await _touch(at, false)
	_check(lab.state == "rolling" and lab.lane.launch.spin == 0.0, "below the sparkle threshold the throw is exactly straight")
	_check(not cues.any(func(c): return c[0] == "throw.curve_ready"), "no curve-ready cue for a weak swing")
	await _await_result("weak swing")
	await _ready_to_throw()
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.tuning_button)
	_check(lab.settings_panel.tuning_box.visible, "Throw tuning opens its page")
	var gain: HSlider = lab.settings_panel.tuning_box.get_node("Tune_full_charge_speed")
	gain.grab_focus()
	await _ui("ui_left", 5)
	var want := snappedf(Held.DEFAULTS.full_charge_speed, 0.5) - 2.5
	_check(absf(lab._flick.tuning.full_charge_speed - want) < 1e-3 and absf(lab.settings.throw_tuning.full_charge_speed - want) < 1e-3, "the tuning slider changes the live full-charge swirl speed")
	await _capture("tuning")
	await _focus_accept(lab.settings_panel.tuning_box.get_node("ResetTuning"))
	_check(lab._flick.tuning.full_charge_speed == Held.DEFAULTS.full_charge_speed and lab.settings.throw_tuning.is_empty(), "Reset restores the default tuning")
	await _focus_accept(lab.settings_panel.tuning_box.get_node("CloseTuning"))
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(not lab.settings_panel.visible, "settings close after tuning")

## E05-R5 (owner, 2026-11-15): the flywheel. Swing + flywheel (A) is the default: a
## brisk swirl winds the ball's own spin up, and it carries through a pause, so the
## player can wind up, stop, then flick a curve. Spin in place (B), chosen on the
## tuning page, keeps the ball under the finger and charges the same way.
func _spin_models() -> void:
	await _ready_to_throw()
	_check(lab._flick.flywheel() and int(lab._flick.tuning.spin_model) == 1, "swing + flywheel (A) is the default spin model")
	var radius := 40.0 * _px()
	var at: Vector2 = lab.ball_screen_position()
	var center := at + Vector2(0.0, -radius)
	await _touch(at, true)
	for i in 60:
		var angle := deg_to_rad(90.0 + 21.0 * (i + 1))
		var next := center + Vector2(cos(angle), sin(angle)) * radius
		await _drag(next, next - at)
		at = next
	var wound: float = lab.held_charge()
	for i in 18: await process_frame # the finger rests 0.3 s
	var carried: float = lab.held_charge()
	_check(wound > 0.6 and carried > 0.5 * wound and carried < wound and lab.curve_ready(), "a wound-up spin carries through a pause (%.2f to %.2f)" % [wound, carried])
	for i in 8:
		at += Vector2(0, -32) * _px()
		await _drag(at, Vector2(0, -32) * _px())
	await _touch(at, false)
	_check(lab.state == "rolling" and Lane.is_curved(lab.lane.launch.spin) and lab.lane.launch.spin > 0.0, "the flick after the pause curves (spin %+.2f)" % lab.lane.launch.spin)
	await _await_result("wound-up curve")
	await _ready_to_throw()
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.tuning_button)
	var model: HSlider = lab.settings_panel.tuning_box.get_node("Tune_spin_model")
	model.grab_focus()
	await _ui("ui_right", 1)
	_check(int(lab._flick.tuning.spin_model) == 2 and lab.settings_panel._tuning_labels.spin_model.text.contains("Spin in place (B)"), "the tuning page switches to spin in place (B)")
	await _focus_accept(lab.settings_panel.tuning_box.get_node("CloseTuning"))
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	await _ready_to_throw()
	at = lab.ball_screen_position()
	center = at + Vector2(0.0, -radius)
	await _touch(at, true)
	var drift := 0.0
	for i in 60:
		var angle := deg_to_rad(90.0 + 21.0 * (i + 1))
		var next := center + Vector2(cos(angle), sin(angle)) * radius
		await _drag(next, next - at)
		at = next
		drift = maxf(drift, lab._flick.ball.distance_to(lab._flick.pivot))
	_check(drift < 0.001 and lab.curve_ready(), "B: the ball spins under the finger, curve-ready (offset %.4f)" % drift)
	await _capture("spin_in_place")
	for i in 8:
		at += Vector2(0, -32) * _px()
		await _drag(at, Vector2(0, -32) * _px())
	await _touch(at, false)
	_check(lab.state == "rolling" and absf(lab.lane.launch.spin) > 0.6, "B: the flick curves (spin %+.2f)" % lab.lane.launch.spin)
	await _await_result("spin in place")
	await _ready_to_throw()
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.tuning_button)
	await _focus_accept(lab.settings_panel.tuning_box.get_node("ResetTuning"))
	_check(int(lab._flick.tuning.spin_model) == 1, "Reset returns to swing + flywheel (A)")
	await _focus_accept(lab.settings_panel.tuning_box.get_node("CloseTuning"))
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)

## UI-33b (owner, 2026-11-20): "check all ball types and make sure they are actually
## spinning appropriately." Rendered only: every ball's own surface, its grip and roll
## spots hidden, must look different after a 50° turn about the roll axis and
## after one about the spin axis (a pattern fixed to the world, as the Spare Ball's
## stripe was, or one that a turn maps onto itself, fails).
func _every_ball_turns() -> void:
	if DisplayServer.get_name() == "headless": return
	await _ready_to_throw()
	var Assets = preload("res://src/presentation/item_assets.gd")
	var ball: Node3D = lab.lane.aim_ball
	var marks: Array = ball.get_children().filter(func(c): return String(c.name).begins_with("FingerHole") or String(c.name).begins_with("RollSpot"))
	for mark in marks: mark.visible = false
	var body: MeshInstance3D = ball.get_children().filter(func(c): return c is MeshInstance3D)[0]
	var original: Material = body.material_override
	var rest: Basis = ball.basis
	var ids: Array = Contracts.read_json("res://content/catalogue.json").items.filter(func(i): return i.category == "ball").map(func(i): return String(i.id))
	var still: Array = []
	var seen: Array = []
	var sheet: Array = [] # a contact sheet: each ball at rest, rolled and spun
	for id in ids:
		var material := Assets.slot(id, "in_play") as Material
		body.material_override = material if material != null else original # no art yet: the default ball
		var shots: Array = []
		for turn in [Basis.IDENTITY, Basis(Vector3.RIGHT, deg_to_rad(50.0)), Basis(Vector3.FORWARD, deg_to_rad(50.0))]: # 50°: no symmetry hides a turn
			ball.basis = rest * turn
			await RenderingServer.frame_post_draw
			shots.append(_ball_crop())
		sheet.append(shots)
		var roll := _changed(shots[0], shots[1])
		var spin := _changed(shots[0], shots[2])
		seen.append("%s %.2f/%.2f" % [id, roll, spin])
		if roll < 0.05 or spin < 0.05: still.append(id)
	print("J02 ball turns (changed share, rolled/spun 50°): " + ", ".join(seen))
	var cell := 96
	var contact := Image.create(cell * 3 + 8, (cell + 4) * sheet.size(), false, Image.FORMAT_RGB8)
	contact.fill(Color(0.06, 0.07, 0.09))
	for row in sheet.size():
		for col in 3:
			var crop: Image = sheet[row][col].duplicate()
			crop.convert(Image.FORMAT_RGB8)
			crop.resize(cell, cell, Image.INTERPOLATE_NEAREST)
			contact.blit_rect(crop, Rect2i(0, 0, cell, cell), Vector2i(col * (cell + 4), row * (cell + 4)))
	if not artifact_dir.is_empty(): contact.save_png(artifact_dir.path_join("ball_turns.png"))
	ball.basis = rest
	body.material_override = original
	for mark in marks: mark.visible = true
	_check(ids.size() >= 10 and still.is_empty(), "every ball's surface turns with it, rolled and spun (%s)%s" % [", ".join(seen), "; still: " + ", ".join(still) if not still.is_empty() else ""])

## The ball's square on the lane view, from the lane's own render.
func _ball_crop() -> Image:
	var view: Image = lab._viewport.get_texture().get_image()
	var at: Vector2 = lab._camera.unproject_position(lab.lane.aim_ball.global_position)
	var edge: Vector2 = lab._camera.unproject_position(lab.lane.aim_ball.global_position + lab._camera.global_transform.basis.x * Lane.BALL_RADIUS * lab.lane.ball_scale())
	var r: float = at.distance_to(edge) * 0.8 # inside the outline: the surface only
	return view.get_region(Rect2i(Vector2i(at - Vector2(r, r)), Vector2i(int(r * 2.0), int(r * 2.0))))

## The share of pixels that changed noticeably between two crops.
func _changed(a: Image, b: Image) -> float:
	var changed := 0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			if absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.12: changed += 1
	return float(changed) / maxf(1.0, a.get_width() * a.get_height())

## Flat spin (owner, 2026-11-08): the held ball never changes size on screen while
## it swirls, nor when the finger goes well below its start, and turns about the line
## of sight. It is drawn nearer the camera than any of the lane, scaled to match.
func _flat_spin() -> void:
	await _ready_to_throw()
	lab.settings_panel.spin_view.select(0)
	lab.settings_panel.spin_view.item_selected.emit(0)
	_check(lab.settings.spin_view == "flat", "Options switch to flat spin")
	var cam: Transform3D = lab._camera.global_transform
	var depth := func() -> float: return -(cam.affine_inverse() * lab.lane.aim_ball.global_position).z
	var at: Vector2 = lab.ball_screen_position()
	var resting_y: float = at.y
	var resting_radius: float = lab._ball_screen_radius()
	await _touch(at, true)
	var radii: Array = []
	var depths: Array = []
	var radius := 30.0 * _px()
	var center := at + Vector2(0.0, -radius)
	for i in 72: # two brisk turns, 12 degrees a frame (2 turns a second at 60 fps)
		var angle := deg_to_rad(90.0 + 12.0 * (i + 1))
		var next := center + Vector2(cos(angle), sin(angle)) * radius
		await _drag(next, next - at)
		at = next
		radii.append(lab._ball_screen_radius())
		depths.append(depth.call())
	# UI-33: the grip faces the bowler and turns with the held spin.
	var held: Node3D = lab.lane.aim_ball
	var holes: Array = held.get_children().filter(func(c): return String(c.name).begins_with("FingerHole"))
	var camera: Vector3 = lab._camera.global_position
	var facing: bool = holes.size() == 3 and holes.all(func(h): return h.global_position.distance_to(camera) < held.global_position.distance_to(camera))
	var grip_before: Vector2 = lab._camera.unproject_position(holes[0].global_position) - lab._camera.unproject_position(held.global_position) if holes.size() == 3 else Vector2.ZERO
	for i in 6:
		var swirl := deg_to_rad(90.0 + 12.0 * 72) + 0.21 * (i + 1) # the same brisk swirl, carried on
		var turn := center + Vector2(cos(swirl), sin(swirl)) * radius
		await _drag(turn, turn - at)
		at = turn
	var grip_after: Vector2 = lab._camera.unproject_position(holes[0].global_position) - lab._camera.unproject_position(held.global_position) if holes.size() == 3 else Vector2.ZERO
	_check(facing and absf(rad_to_deg(grip_before.angle_to(grip_after))) > 20.0,
		"the grip faces the bowler and turns on screen with the held spin (%.0f°)" % rad_to_deg(grip_before.angle_to(grip_after)))
	await _capture("flat_spin")
	for i in 12: # then well below its start, toward the bottom of the screen
		at += Vector2(0, 15) * _px()
		await _drag(at, Vector2(0, 15) * _px())
		radii.append(lab._ball_screen_radius())
		depths.append(depth.call())
	for i in 6: await process_frame
	radii.append(lab._ball_screen_radius())
	depths.append(depth.call())
	await _capture("flat_spin_low")
	var size_spread: float = (radii.max() - radii.min()) / resting_radius
	print("J02 flat spin: screen radius %.1f..%.1f px (resting %.1f), drawn depth %.3f..%.3f m, nearest lane %.3f m, ball %.0f px below its start" % [radii.min(), radii.max(), resting_radius,
		depths.min(), depths.max(), lab._nearest_lane_depth(), lab.ball_screen_position().y - resting_y])
	# UI-11 (owner, 2026-11-16): held in flat spin, the ball is drawn FLAT_ZOOM times
	# bigger, as if held closer, and keeps that size through the swirl.
	_check(lab.state == "holding" and size_spread < 0.02 * lab.FLAT_ZOOM and absf(radii[0] - resting_radius * lab.FLAT_ZOOM) / (resting_radius * lab.FLAT_ZOOM) < 0.02,
		"the flat-spun ball is %.1fx bigger and keeps its size through the swirl and below its start (spread %.1f%%)" % [lab.FLAT_ZOOM, size_spread * 100.0])
	_check(depths.max() - depths.min() < 0.002 and depths.max() < lab._nearest_lane_depth(), "it is drawn at one depth, in front of every part of the lane")
	_check(lab.ball_screen_position().y > resting_y + 60.0, "below its start it follows the finger down")
	var view := -cam.basis.z.normalized()
	var basis: Basis = lab.lane.aim_ball.basis.orthonormalized()
	_check(not basis.is_equal_approx(Basis.IDENTITY) and (basis * view).distance_to(view) < 1e-3, "the ball turns about the line of sight")
	await _touch(at, false)
	_check(lab.state == "aim" and lab.last_cancel in ["short", "not_forward", "slow"], "letting go without a flick cancels (%s)" % lab.last_cancel)
	_check(lab.lane.ball_scale() == 1.0 and absf(lab._ball_screen_radius() - resting_radius) < 0.5, "a cancelled hold puts the ball back at full size on the approach")

func _mouse_throw() -> void:
	await _ready_to_throw()
	var at: Vector2 = lab.ball_screen_position()
	await _mouse_button(at, true)
	_check(lab.state == "holding", "mouse press on the ball holds it")
	for i in 8:
		at += Vector2(0, -32) * _px()
		await _mouse_move(at, Vector2(0, -32) * _px())
	await _mouse_button(at, false)
	_check(lab.state == "rolling" and lab.last_source == "mouse", "mouse flick commits a throw")
	await _await_result("mouse")

## UI-5: what a player does first to reach a control that sits behind another:
## open the session menu or the shop's Sell sheet, or close a sheet that is in the way.
func _reach(control: Control) -> void:
	if scene == null: return
	if scene.session_menu.is_ancestor_of(control) and not scene.session_menu.visible:
		scene.menu_button.grab_focus()
		await _accept()
	# Play notes (2026-12-18): Throw Settings and Graphics sit on the menu's Game
	# Settings page, as in the Clubhouse; a player taps through to them and back.
	if scene.settings_list.is_ancestor_of(control) and not scene.settings_list.visible:
		scene.settings_entry.grab_focus()
		await _accept()
	elif scene.menu_list.is_ancestor_of(control) and scene.settings_list.visible:
		scene.settings_back.grab_focus()
		await _accept()
	var shop: Control = scene.lab.shop_panel if scene.lab != null else null
	if shop == null or not shop.is_visible_in_tree(): return
	if shop.sell_sheet.is_ancestor_of(control):
		if not shop.sell_sheet.visible:
			shop.sell_open.grab_focus()
			await _accept()
			await process_frame
	elif shop.sell_sheet.visible and not shop.sell_confirm_sheet.is_ancestor_of(control):
		shop.sell_close.grab_focus()
		await _accept()
	if shop.offer_sheet.visible and not shop.offer_sheet.is_ancestor_of(control):
		shop.offer_back.grab_focus()
		await _accept()

## UI-5b: a tapped offer opens large; a player then presses Buy (or Back when it
## cannot be bought).
func _confirm(control) -> void: # untyped: a pressed row may already be freed
	if scene == null or scene.lab == null or not is_instance_valid(control): return
	var shop: Control = scene.lab.shop_panel
	if shop.offer_sheet.visible and control in shop.offer_buttons:
		(shop.offer_back if shop.buy_button.disabled else shop.buy_button).grab_focus()
		await _accept()
	# UI-12: a tap on a placement or Sell tile selects it; its Confirm finishes the tap.
	var pending: Button = shop.pending_confirm(control)
	if pending != null:
		pending.grab_focus()
		await _accept()

func _focus_accept(control: Control) -> void:
	await _reach(control)
	control.grab_focus()
	await _accept()
	await _confirm(control)

func _ui(action: String, times: int) -> void:
	for i in times:
		for pressed in [true, false]:
			var event := InputEventAction.new()
			event.action = action
			event.pressed = pressed
			Input.parse_input_event(event)
			await process_frame

## Settings through focused controls, then a throw with no gesture at all.
func _assist_throw() -> void:
	await _ready_to_throw()
	await _focus_accept(scene.options)
	_check(lab.settings_panel.visible, "Options opens throw settings")
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	lab.settings_panel.handedness.select(1)
	lab.settings_panel.handedness.item_selected.emit(1)
	_check(lab.settings.reduced_motion and lab.settings.assist and lab.assist_panel.visible, "settings toggle reduced motion and assist controls")
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(not lab.settings_panel.visible, "settings close")
	var panel: Control = lab.assist_panel
	_check(lab.target_x < 0 and is_equal_approx(lab.target_x, panel.target_slider.value), "left-handed assist starts at the displayed target")
	var entered := [0]
	var count := _watch_aim_controls(entered)
	panel.target_slider.grab_focus()
	await _ui("ui_right", 4)
	_check(lab.target_x > 0 and is_equal_approx(lab.target_x, panel.target_slider.value)
		and lab.status.text.contains("Target %+.2f" % lab.target_x), "assist slider updates the ring and status together")
	# Tap between slider steps. The ring must already show the target Throw will use.
	var tap: Vector2 = lab.get_global_transform() * lab.screen_point(Lane.world(0.32 * Lane.LANE_HALF_WIDTH, Lane.TARGET_PLANE_F, 0.0))
	await _touch(tap, true)
	await _touch(tap, false)
	node_added.disconnect(count)
	var displayed: float = lab.target_x
	_check(displayed > 0.2 and is_equal_approx(displayed, panel.target_slider.value)
		and lab.status.text.contains("Target %+.2f" % displayed), "assist lane tap shows the same target as the slider")
	_check(entered[0] == 0, "assist targeting reattaches no HUD or hand control (%d)" % entered[0])
	panel.spin_slider.grab_focus()
	await _ui("ui_right", 2)
	panel.position_slider.grab_focus()
	await _ui("ui_left", 4)
	panel.aim_slider.grab_focus()
	await _ui("ui_right", 1)
	var controls: Dictionary = panel.values()
	_check(controls.spin == 0.5 and absf(controls.start_x + 0.2) < 1e-6 and controls.angle_deg == 0.25, "keyboard adjusts assist sliders")
	_check(absf(lab.lane.ball_position().x + 0.2 * Lane.LANE_HALF_WIDTH) < 1e-4, "assist position previews the ball")
	await _capture("assist")
	await _focus_accept(panel.throw_button)
	_check(lab.state == "rolling" and lab.last_source == "assist", "assist Throw commits")
	_check(lab._compact and is_equal_approx(lab.lane.launch.target_x, displayed), "the compact roll uses the target shown before Throw")
	var expected := Mapper.from_controls(controls, lab.lane.launch.launch_id, lab.lane.launch.roll_index, controls.target_x, Ring.RING_MAX)
	_check(lab.lane.launch == expected, "assist launch equals the gesture-equivalent record (steady ring under reduced motion)")
	var report := await _await_result("assist")
	if not report.is_empty():
		_check(Lane.hook_at_target(report.launch, report.knockdown_log) > 0.05, "assist spin hooks right")
	# Back to gestures for the remaining checks.
	await _ready_to_throw()
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.assist)
	lab.settings_panel.handedness.select(0)
	lab.settings_panel.handedness.item_selected.emit(0)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.close);await _focus_accept(scene.resume)
	_check(not lab.settings.assist and not lab.assist_panel.visible, "assist controls turn off")

## Rotating to landscape keeps hit-testing and gesture units correct.
func _landscape_throw() -> void:
	await _ready_to_throw()
	root.size = LANDSCAPE
	for i in 4: await process_frame
	_check(lab.size.x > lab.size.y, "lab fills a landscape viewport")
	_check_slip("landscape", true)
	var at: Vector2 = lab.ball_screen_position()
	_check(Rect2(Vector2.ZERO, lab.size).has_point(at - lab.get_global_transform().origin), "ball visible after resize")
	var aim: Vector2 = lab.get_global_transform() * lab.screen_point(Lane.world(lab.target_x * Lane.LANE_HALF_WIDTH, Lane.TARGET_PLANE_F, 0.0))
	await _magnifier(aim, "magnifier_landscape")
	await _gesture(Vector2.ZERO, 0, Vector2(0, -40), 8)
	_check(lab.state == "rolling" and lab.lane.launch.power > 0.0, "flick works after resize")
	for i in 30: await process_frame
	await _capture("landscape")
	await _await_result("landscape")
	root.size = PORTRAIT
	for i in 4: await process_frame
	_check(lab.size.y > lab.size.x, "back to portrait")
	_check_slip("back in portrait", false)

## W19-13 (owner's phone check, 2026-12-17): the slip shows the run score so far and
## the current match's frame boxes (each banked frame's mark and points, the rest
## numbered), inside its frame, laid out for the orientation it is drawn in.
func _check_slip(where: String, landscape: bool) -> void:
	var panels = lab.panels
	if panels.second_roll.visible:
		_check(not panels.slip_card.visible, "%s: a second roll's preview takes the slip's place" % where)
		return
	var boxes: Array = panels.slip_frames.get_children().filter(func(b): return b.visible)
	var marks: Array = lab.division.match_marks
	var points: Array = lab.division.match_points
	var shown: Array = []
	var expected: Array = []
	for i in boxes.size():
		shown.append([boxes[i].get_node("Column/Mark").text, boxes[i].get_node("Column/Points").text])
		expected.append([String(marks[i]), str(points[i])] if i < marks.size() else [str(i + 1), ""])
	var card: Rect2 = panels.slip_card.get_global_rect()
	var frame: Rect2 = panels.slip.get_global_rect().grow(0.5)
	# A hidden slip (the roll view) is laid out again when it shows; its fit is checked then.
	var fits: bool = not panels.slip.is_visible_in_tree() or (frame.encloses(card) and is_equal_approx(panels.slip.size.y, lab.regions.slip.size.y))
	_check(panels.slip_card.visible and panels.slip_total.text == str(lab.total_score) and boxes.size() == lab.division.frames_per_match()
		and shown == expected and panels.slip_card.vertical == landscape and fits,
		"%s: the slip shows the run score %s and this match's frames %s inside its frame (%s in %s, %s)" % [where, panels.slip_total.text, str(shown), str(card), str(frame), "stacked" if landscape else "side by side"])

func _check_trial_log() -> void:
	_check(lab.trials.size() == lab.history.size(), "one trial entry per committed roll")
	if trials_path.is_empty():
		return
	var lines := FileAccess.get_file_as_string(trials_path).strip_edges().split("\n")
	_check(lines.size() == lab.history.size(), "trial log file has one line per roll")
	var sources := {}
	for line in lines:
		var entry = JSON.parse_string(line)
		_check(entry is Dictionary and entry.has("launch") and entry.has("input") and entry.has("fallen"), "trial log line is a complete record")
		if entry is Dictionary:
			sources[entry.input.get("source", "?")] = true
			if entry.input.get("source", "") in ["touch", "mouse"]:
				_check(entry.input.get("model", "") == "held" and entry.input.has("charge") and entry.input.has("tuning"), "gesture trials record the held-ball charge and tuning")
	for source in ["touch", "mouse", "assist"]:
		_check(sources.has(source), "trial log records %s throws" % source)
	print("J02 trials=%d sources=%s" % [lines.size(), str(sources.keys())])
