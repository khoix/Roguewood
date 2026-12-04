extends "res://tests/slice_journey.gd"
## JSEED (owner, 2026-11-19): every new run gets its own seed and the next run
## number, as the real game does (`random_runs`, which journeys otherwise leave off
## for reproducible shops). Two engine processes share one save directory:
##   1 a fresh Career: Enter League is run 1 with a fresh seed; back to the
##     Clubhouse, Enter League again is run 2 with a different seed; Restart Run
##     is run 3 with another; leave run 3 saved. UI-67: leaving and Restart Run ask
##     in a pop-up over the menu: Cancel and Escape change nothing;
##   2 restart: Continue resumes run 3 with its own saved seed (the shop and deck
##     streams follow it), and the Tutorial still uses its fixed seed.
var stage := 1

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
		if arg.begins_with("--stage="): stage = int(arg.trim_prefix("--stage="))
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	scene.random_runs = true # the real game's setting
	await _wait_for(func(): return scene.screen == "menu", "menu")
	if stage == 1: await _stage_one()
	else: await _stage_two()
	if failures.is_empty(): print("ROGUEWOOD_JSEED_OK" if stage == 2 else "ROGUEWOOD_JSEED_STAGE%d_OK" % stage)
	quit(0 if failures.is_empty() else 1)

func _enter() -> Dictionary:
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "the run starts", ROLL_FRAMES)
	lab = scene.lab
	return {"attempt": int(scene.session.attempt), "seed": int(scene.session.seed), "lab_seed": int(lab.equipment_seed), "shop": int(lab.shop.rng_seed)}

## Presses a control as a player does, without answering a pop-up it opens.
func _press(control: Control) -> void:
	await _reach(control)
	control.grab_focus()
	await _action("ui_accept")

func _on_screen(control: Control) -> bool:
	return control.is_visible_in_tree() and scene.get_viewport_rect().encloses(control.get_global_rect())

func _stage_one() -> void:
	_check(not scene.continue_button.visible, "a fresh Career has no run to continue")
	await _focus_accept(scene.enter)
	var first := await _enter()
	_check(first.attempt == 1 and first.seed == first.lab_seed and first.seed != 1, "Enter League is run 1 with its own seed (%d)" % first.seed)
	# UI-67: the menu's Clubhouse asks in a pop-up. Cancel keeps the run, and the menu.
	await _press(scene.back)
	_check(scene.confirm.visible and scene.confirm.heading.text == "Leave This Run?" and scene.confirm.cancel_button.has_focus() and scene.session_menu.visible,
		"Clubhouse asks in a pop-up over the menu, Cancel focused ('%s')" % scene.confirm.heading.text)
	_check(_on_screen(scene.confirm.confirm_button) and _on_screen(scene.confirm.cancel_button), "the pop-up's buttons are on screen")
	await _capture("jseed_leave_popup")
	await _press(scene.confirm.cancel_button)
	_check(not scene.confirm.visible and scene.screen == "session" and scene.session_menu.visible and scene.back.has_focus(), "Cancel keeps the run and the menu")
	await _press(scene.back)
	await _action("ui_cancel")
	_check(not scene.confirm.visible and scene.screen == "session" and scene.session_menu.visible, "Escape cancels the pop-up, not the menu")
	await _focus_accept(scene.back) # then Leave
	await _wait_for(func(): return scene.screen == "menu", "back in the Clubhouse")
	await _focus_accept(scene.enter)
	var second := await _enter()
	_check(second.attempt == 2 and second.seed != first.seed and second.shop != first.shop,
		"Enter League again is run 2 with a different seed (%d, then %d) and a different shop stream" % [first.seed, second.seed])
	await _press(scene.reset)
	_check(scene.confirm.visible and scene.confirm.heading.text == "Restart Run?" and scene.reset.text == "Restart Run" and int(scene.session.attempt) == 2,
		"Restart Run asks in a pop-up; its button is unchanged ('%s')" % scene.confirm.heading.text)
	await _capture("jseed_restart_popup")
	await _press(scene.confirm.confirm_button)
	var third := await _enter()
	_check(third.attempt == 3 and third.seed not in [first.seed, second.seed], "Restart Run is run 3 with another seed (%d)" % third.seed)
	print("JSEED runs %s" % str([first, second, third]))
	# UI-59 (owner, 2026-12-03): throw settings outlast a restart. Set two in the
	# match's own Throw Settings; the shell saves them within half a second.
	lab.settings_panel.sensitivity.value = 1.25
	lab.settings_panel.reduced_flash.button_pressed = true
	for i in 40: await process_frame
	var saved = JSON.parse_string(FileAccess.get_file_as_string(scene._settings_dir.path_join("settings.json")))
	_check(saved is Dictionary and is_equal_approx(float(saved.get("sensitivity", 0.0)), 1.25) and bool(saved.get("reduced_flash", false)) and not saved.has("practice"),
		"UI-59: the changed throw settings are saved (%s)" % str(saved))

func _stage_two() -> void:
	await _wait_for(func(): return scene.continue_button.visible, "the saved run is offered")
	_check(is_equal_approx(float(scene.throw_settings.sensitivity), 1.25) and bool(scene.throw_settings.reduced_flash),
		"UI-59: after a restart the throw settings are as they were left (%s)" % str(scene.throw_settings))
	var saved: Dictionary = scene._saved_attempt()
	_check(saved.ok and int(saved.payload.attempt) == 3 and scene.continue_button.text.contains("Run 3"), "Continue offers run 3 (%s)" % scene.continue_button.text)
	await _focus_accept(scene.continue_button)
	var resumed := await _enter()
	_check(resumed.attempt == 3 and resumed.seed == int(saved.payload.seed) and resumed.lab_seed == resumed.seed,
		"the resumed run keeps its own saved seed (%d)" % resumed.seed)
	_check(is_equal_approx(lab.settings_panel.sensitivity.value, 1.25) and lab.settings_panel.reduced_flash.button_pressed,
		"UI-59: the match's Throw Settings show the saved values")
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu", "back in the Clubhouse")
	scene.start_tutorial()
	await _wait_for(func(): return scene.lab != null and scene.content.id == "tutorial", "the tutorial starts", ROLL_FRAMES)
	_check(int(scene.lab.equipment_seed) == scene.TUTORIAL_SEED, "the tutorial keeps its fixed seed")
