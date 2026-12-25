extends "res://tests/scoring_journey.gd"
## ASTRA-WORLD: play a circuit through the practice lane, with a mid-spare resume and
## Astra's target 8 corner case: a nine-pin leave, then a second ball along the left
## edge that takes out the 7 pin. A gutter ball between them shows the rack carries
## with no roll cap (owner, 2026-12-21), so the board closes in 33 throws. The corner
## ball stays on the lane under either gutter line; physics_test's whole-ball checks
## are the ones that need ASTRA-GUTTER.
const LINES := [[0.10,0.0,0.7],[-0.2,0.0,0.7],[-0.5,0.0,0.7],[-0.6,0.0,0.7],[-0.45,0.0,0.7],
	[-0.8,0.0,0.7],[-0.75,0.0,0.7],[-0.7,0.0,0.7],[-0.48,2.25,0.6],[0.3,1.0,0.7]]

func _both(label: String) -> void:
	for dimensions in [PORTRAIT,Vector2i(800,450)]:
		root.size = dimensions
		for i in 8: await process_frame
		if scene.lab != null: _check(not scene.lab.panels.slip.visible, "Hide practice score slip")
		await _capture(label if dimensions==PORTRAIT else label+"_wide")
	root.size = PORTRAIT
	for i in 5: await process_frame

func _play() -> void:
	await _focus_accept(scene.puzzle_menu.play_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "Ready")
	lab = scene.lab
	lab.trial_log_path = ""
	_check(not scene.retry_button.visible and lab.run.charms.is_empty(), "No puzzle reroll or Charms")
	var place: String = root.get_node("Graphics").crash.place(scene)
	_check(place.begins_with("Around The World · Frame 1 · Roll "), "CRASH-1: the crash record names Around The World (%s)" % place)
	_check(lab.league_theme.music.playing and lab.league_theme.music.stream.resource_path == "res://assets/audio/music/puzzle.ogg", "MUSIC-2: Around The World plays the puzzle track")
	_check(lab.banner_words().get("title") == "Around The World" and lab.banner_words().get("subtitle") == lab.world.label(), "The lane-end sign names the circuit and its target")

func _bowl(line: Array, left: int) -> bool:
	var panel = lab.assist_panel
	panel.position_slider.value = line[0]
	panel.aim_slider.value = line[1]
	panel.power_slider.value = line[2]
	await _focus_accept(panel.throw_button)
	if not await _wait_for(func(): return lab.state in ["aim","division_over"],"settled",ROLL_FRAMES): return false
	var actual: Array = lab.history.back().knockdown_log.standing
	print("WORLD ",lab.world.trace," left ",actual," target ",lab.world.target)
	_check(actual.size()==left,"Expected %d left for %s" % [left,line])
	return actual.size()==left

func _choose(text: String) -> void:
	for button in lab.get_node("EndlessBoard").find_children("*","Button",true,false):
		if button.text == text:
			await _focus_accept(button)
			return
	_check(false, "Missing " + text)

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await _wait_for(func(): return scene.enter.has_focus(),"menu")
	scene.throw_settings.assist = true
	scene.throw_settings.reduced_motion = true
	scene.carousel.grab_focus()
	for i in 2:
		await _action("ui_left")
		await _wait_for(func(): return not scene.carousel.sliding(),"carousel")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.puzzle_menu != null,"selector")
	await _both("types")
	await _tap(scene.puzzle_menu.tiles_box.get_node("Type_world"))
	await _both("rules")
	root.size = PORTRAIT
	for i in 8: await process_frame
	var gaps: Vector2 = scene.puzzle_menu.world_gaps()
	print("WORLD gaps ", gaps)
	_check(gaps.x > 8.0 and absf(gaps.x - gaps.y) <= 2.0, "Equal space above and below the rules (owner, 2026-12-21): %s" % gaps)
	for label in scene.puzzle_menu.find_children("*", "Label", true, false):
		_check(not "roll cap" in label.text.to_lower(), "No roll cap notice on the rules page (owner, 2026-12-21)")
	for button in scene.puzzle_menu.find_children("*", "Button", true, false):
		_check(button.text != "Top 10", "No Top 10 without a score server (W20-17)")
	await _play()
	await _both("opening")
	var expected := 33
	for n in range(1,23):
		var leave := n if n < 10 else (20-n if n>10 and n<20 else 0)
		if n == 21: await _both("bull")
		var line: Array = LINES[leave]
		if n == 8:
			if not await _bowl(LINES[9],9):
				quit(1)
				return
			await _both("second")
			var saved: Dictionary = lab.rack.duplicate(true)
			scene.open_menu()
			await _focus_accept(scene.puzzle_select)
			await _wait_for(func(): return scene.puzzle_menu != null,"Resume target 8")
			await _play()
			_check(lab.world.target == 8 and lab.rack == saved and lab.roll_index == 2,"Resume the carried rack")
			# Owner, 2026-12-21: no roll cap. A gutter ball keeps the nine and the
			# same rack comes back for a third roll.
			if not await _bowl([-1.0,-3.0,0.7],9):
				quit(1)
				return
			_check(lab.world.target == 8 and lab.world.pending_pins == 9 and lab.roll_index == 2 and lab.history.back().knockdown_log.gutter, "A third roll on the same rack")
			line = [-0.78,-0.25,0.7]
		if not await _bowl(line,leave):
			quit(1)
			return
		if n>10 and n<20:
			if n==11:
				await _both("spare")
				var rack: Dictionary = lab.rack.duplicate(true)
				scene.open_menu()
				await _focus_accept(scene.puzzle_select)
				await _wait_for(func(): return scene.puzzle_menu != null,"resume selector")
				await _both("resume")
				var menu = scene.puzzle_menu
				_check(menu.play_button.text == "Resume" and absf(menu.back_button.size.x - menu.play_button.size.x) <= 1.0, "Back and Resume in equal halves")
				await _play()
				_check(lab.rack==rack and lab.roll_index==2 and lab.world.trace.length()==expected-20,"Resume exact leave")
			if not await _bowl([-0.1,0.0,0.7] if leave==3 else LINES[0],0):
				quit(1)
				return
		_check(lab.world.target==n+1,"Target advances")
		if n == 1: # ASTRA-WORLD-3: a dart into the 1, with its sound
			_check(lab.world_board.dart_number == 1 and lab.world_darts == 1, "A dart flies into the number just cleared")
			await _both("dart")
	await _both("finish")
	_check(lab.world.finished() and lab.world.best==expected,"Expected throw count")
	_check(lab.banner_words().get("subtitle") == "Board Closed", "The sign follows the board to its close")
	# Owner, 2026-12-22 play notes: the dart stays in the bull on the finish; "Return"
	# goes back to the menu, which then reads as a new game, with the best in a pill.
	var finish_dial = lab.get_node("EndlessBoard").find_children("*", "Control", true, false).filter(func(c): return c.get_script() == lab.world_board.get_script())
	for i in 120: await process_frame # past the dart's flight, hold and fade
	_check(finish_dial.size() == 1 and finish_dial[0].dart_number == 22 and finish_dial[0].dart_stays, "The dart stays in the bull on the finish")
	await _both("finish_dart")
	await _choose("Return")
	await _wait_for(func(): return scene.puzzle_menu != null and scene.puzzle_menu.page == "world", "Return opens Around The World")
	for i in 4: await process_frame
	var fresh = scene.puzzle_menu
	var pill: Control = fresh.detail.find_child("PillBest", true, false)
	_check(fresh.play_button.text == "Play" and fresh.circuit.target == 1 and fresh.circuit.trace.is_empty() and fresh.circuit.best == expected, "After a win the menu reads as a new game")
	_check(pill != null and (pill.get_child(0) as Label).text == "Best · %d Throws" % expected, "The best is a pill")
	await _both("after_win")
	var fresh_gaps: Vector2 = fresh.world_gaps()
	_check(absf(fresh_gaps.x - fresh_gaps.y) <= 2.0, "Equal gaps with the best pill: %s" % fresh_gaps)
	await _play()
	_check(lab.world.target==1 and lab.world.trace.is_empty() and lab.world.best==expected,"Play after a win starts a new game")
	scene.lab.settings.assist = false
	scene.lab._apply_settings()
	await _both("manual")
	var at: Vector2 = scene.lab.ball_screen_position()
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.index = 0
		touch.position = root.get_screen_transform() * at
		touch.pressed = pressed
		Input.parse_input_event(touch)
		await process_frame
		if not pressed: break
		_check(scene.lab.state=="holding", "Touch picks up the ball")
		for i in 8:
			var drag := InputEventScreenDrag.new()
			drag.index = 0
			drag.relative = Vector2(0,-24)
			at += drag.relative
			drag.position = root.get_screen_transform() * at
			Input.parse_input_event(drag)
			await process_frame
	await _wait_for(func(): return scene.lab.world.trace.length()==1,"Flick records a throw",ROLL_FRAMES)
	if failures.is_empty(): print("ROGUEWOOD_JWORLD_OK")
	quit(0 if failures.is_empty() else 1)

func _tap(control: Control) -> void:
	var at := root.get_screen_transform() * control.get_global_rect().get_center()
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = at
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
