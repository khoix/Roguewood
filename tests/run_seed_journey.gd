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
## SEED-SAVE (owner, 2026-12-24: "A game crashed while I was trying a seed, and I was given no
## opportunity to resume the game after restart."): stage 1 ends in the middle of a run
## started with Try Seed, with no way out taken, as a crash would. Stage 2 finds both runs:
## the seed run goes on from its next throw, is left and continued again with run 3 gone,
## and is no longer offered once it is lost. The Career and run 3 never change.
const RunCode = preload("res://src/rules/run_code.gd")
const PHONE := Vector2i(390, 844)
const LANDSCAPE := Vector2i(800, 450)
const KEPT := "seed_run_expected.json" # what stage 1 left, beside the saves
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
	await _crash_in_a_seed_run()

func _own_files() -> Array:
	return ["attempt", "career"].map(func(kind): return FileAccess.get_sha256(scene.store.path(kind)))

func _shot(label: String) -> void:
	for view in [[PORTRAIT, "portrait"], [PHONE, "phone"], [LANDSCAPE, "landscape"]]:
		root.size = view[0]
		for i in 8: await process_frame
		var page: ScrollContainer = scene.clubhouse.pages.board.get_parent()
		page.ensure_control_visible(scene.seed_button)
		for i in 4: await process_frame
		for button in [scene.seed_button, scene.enter]:
			var words: Vector2 = button.get_theme_font("font").get_multiline_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button.get_theme_font_size("font_size"))
			_check(words.x <= button.size.x - 20.0 and button.size.x <= scene.play_box.size.x and button.size.y >= 68.0 and (scene.seed_button.get_parent() != scene.run_actions or button.size.y == scene.enter.size.y), "%s: %s holds its words, %s (%s in %s)" % [label, button.name, view[1], words, button.size])
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(artifact_dir.path_join("%s_%s.png" % [label, view[1]])) == OK, "save " + label)
	root.size = PORTRAIT
	for i in 8: await process_frame

func _crash_in_a_seed_run() -> void:
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu", "run 3 is left")
	_check(not scene.seed_button.visible, "no seed run to continue yet")
	var own := _own_files()
	await _tap(scene.club_menu_button)
	await _tap(scene.club_menu_list.get_node("ClubTrySeed"))
	scene.scores._pasted(RunCode.format_code({"league": "neon", "kit": "kit.afterglow", "seed": 123, "pool": "3000000", "opens": "b", "build": "abcdef1"}))
	await _focus_accept(scene.scores.try_button)
	var seeded := await _enter()
	_check(seeded.seed == 123 and lab.content.id == "neon", "the code's run")
	if not lab.settings_panel.assist.button_pressed: await _toggle_assist()
	await _throw(LEAVE)
	await _aim()
	_check(lab.roll_index == 2, "between two rolls")
	var place: String = root.get_node("Graphics").crash.place(scene)
	_check(place == "Seed Run · Neon League · Division 1 · Match 1 · Frame 1 · Roll 2 · Aim", "CRASH-1: the crash record names a seed run (%s)" % place)
	_check(_own_files() == own, "a seed run writes neither the player's own run nor the Career")
	var file := FileAccess.open(scene.store.directory.path_join(KEPT), FileAccess.WRITE)
	file.store_string(JSON.stringify({"own": own, "hand": lab.equipment.options(), "standing": lab.rack, "unlocked": lab.shop.unlocked, "open": lab.shop.open_leagues}))

func _stage_two() -> void:
	await _wait_for(func(): return scene.continue_button.visible, "the saved run is offered")
	_check(is_equal_approx(float(scene.throw_settings.sensitivity), 1.25) and bool(scene.throw_settings.reduced_flash),
		"UI-59: after a restart the throw settings are as they were left (%s)" % str(scene.throw_settings))
	var saved: Dictionary = scene._saved_attempt()
	_check(saved.ok and int(saved.payload.attempt) == 3 and scene.continue_button.text.contains("Run 3"), "Continue offers run 3 (%s)" % scene.continue_button.text)
	await _continue_the_seed_run()
	saved = scene._saved_attempt()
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

func _is_the_seed_run() -> void:
	_check(lab.content.id == "neon" and lab.content.kit.id == "kit.afterglow" and lab.equipment_seed == 123 and int(lab.shared.get("seed", 0)) == 123, "the code's League, kit and seed")
	_check(lab.roll_index == 2 and lab.career != scene.career, "at its second roll, on a Career of its own")

func _continue_the_seed_run() -> void:
	var kept: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(scene.store.directory.path_join(KEPT)))
	var career: Dictionary = scene.career.duplicate(true)
	_check(scene.seed_button.visible and scene.seed_button.text == "Continue Seed Run\nNeon · Match 1", "the seed run is offered after the crash (%s)" % scene.seed_button.text)
	_check(scene.seed_button.get_parent() == scene.play_box and scene.continue_button.has_focus() and scene.enter.text == "New Run", "under the player's own, which comes first")
	await _shot("seed_and_own")
	await _focus_accept(scene.seed_button)
	await _enter()
	_is_the_seed_run()
	var now = JSON.parse_string(JSON.stringify({"hand": lab.equipment.options(), "standing": lab.rack}))
	_check(now.hand == kept.hand and now.standing == kept.standing, "the same hand and pins as before the crash (%s, %s)" % [now, kept])
	_check(lab.shop.unlocked == kept.unlocked and lab.shop.open_leagues == kept.open, "and the code's shop items")
	await _press(scene.back)
	_check(scene.confirm.message.text == "This seed run is saved. Continue it from the Clubhouse.", "leaving says it is kept (%s)" % scene.confirm.message.text)
	await _press(scene.confirm.confirm_button)
	await _wait_for(func(): return scene.screen == "menu", "the seed run is left")
	_check(scene.content.id == "house" and _own_files() == kept.own and scene.career == career, "the board, the Career and run 3 are as they were")
	# With no run of the player's own, it stands where Continue Run does, and comes first.
	var own: Dictionary = scene.store.read("attempt").payload
	scene.store.clear("attempt")
	scene._show_menu()
	_check(not scene.continue_button.visible and scene.seed_button.get_parent() == scene.run_actions and scene.seed_button.get_index() == 0 and scene.seed_button.has_focus() and scene.enter.text == "Start Run", "in Continue Run's place")
	await _shot("seed_only")
	scene.carousel.grab_focus()
	await _action("ui_left") # the Endless Tour's card
	await _wait_for(func(): return not scene.carousel.sliding(), "carousel")
	_check(scene.on_tour_card() and not scene.seed_button.visible, "not on the Tour's card")
	await _action("ui_right")
	await _wait_for(func(): return not scene.carousel.sliding(), "carousel")
	await _focus_accept(scene.seed_button)
	await _enter()
	_is_the_seed_run()
	# Lost for real: nothing left to continue.
	if not lab.settings_panel.assist.button_pressed: await _toggle_assist()
	await _throw(GUTTER)
	await _scored()
	await _focus_accept(lab.next_rack)
	for roll in 2: await _throw(GUTTER)
	await _scored()
	await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "League's End", ROLL_FRAMES)
	_check(lab.SHARED_NOTE in lab._result_view.sections.notes and not lab.awards_pending() and lab.career.totals.is_empty(), "still a seed run at its end")
	await _focus_accept(lab.hud.menu_button)
	await _wait_for(func(): return scene.screen == "menu", "the Clubhouse", 600)
	_check(not scene.seed_button.visible and scene.enter.has_focus() and scene.career == career, "a finished seed run is not offered, and the Career is as it was")
	scene.store.write("attempt", own)
	scene._show_menu()
