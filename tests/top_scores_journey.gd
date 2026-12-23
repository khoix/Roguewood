extends "res://tests/slice_journey.gd"
## JTOP10 (W20-17): run codes, Try Seed and the two boards, against a private server that
## tools/test_scores.py starts and fills. Stage 1, with the server:
##   a House run is saved, then the Clubhouse's Top 10 shows ten runs; the leader's code
##   is chosen, copied and tried: a Neon run with its kit, seed, unlocks and open Leagues,
##   which restarts to the same hand and leaves no mark on the Career or the saved run;
##   the House run goes on, is lost through real throws, and posts with letter-wheel
##   initials (refused ones first); a circuit is closed and posted to the other board.
## Stage 2, with no server (the GitHub preview): Run Codes, paste and Try Seed only.
const LANDSCAPE := Vector2i(800, 450)
const PHONE := Vector2i(390, 844)
const RunCode = preload("res://src/rules/run_code.gd")
const Circuit = preload("res://src/rules/around_world.gd")
const NOTHING_NEW := "This run is a shared seed: your Career is unchanged."
var stage := 1

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
		if arg.begins_with("--stage="): stage = int(arg.trim_prefix("--stage="))
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus() or scene.continue_button.has_focus(), "Clubhouse")
	if stage == 1:
		await _focus_accept(scene.enter)
		await _enter_lane()
		_check(lab.content.id == "house" and lab.equipment_seed == 1, "the player's own House run")
		await _focus_accept(scene.back)
		await _wait_for(func(): return scene.screen == "menu" and scene.continue_button.visible, "the run is saved")
		await _try_leader()
		if failures.is_empty(): await _post_result()
		if failures.is_empty(): await _post_circuit()
	else:
		await _codes_only()
	if failures.is_empty(): print("ROGUEWOOD_JTOP10_OK" if stage == 2 else "ROGUEWOOD_JTOP10_STAGE1_OK")
	quit(0 if failures.is_empty() else 1)

func _enter_lane() -> void:
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "the alley opens", ROLL_FRAMES)
	lab = scene.lab
	lab.trial_log_path = ""

## Every size the sheet must fit, with a capture of each.
func _snap(label: String) -> void:
	var sheet: Control = scene.scores
	for view in [[PORTRAIT, "portrait"], [PHONE, "phone"], [LANDSCAPE, "landscape"]]:
		root.size = view[0]
		for i in 8: await process_frame
		var screen: Rect2 = scene.get_viewport_rect()
		_check(screen.encloses(sheet.card.get_global_rect()), "%s: the sheet fits %s (%s in %s)" % [label, view[1], sheet.card.get_global_rect(), screen])
		for button in sheet.find_children("*", "Button", true, false) + sheet.wheels:
			if not button.is_visible_in_tree() or sheet.rows.is_ancestor_of(button): continue
			_check(sheet.card.get_global_rect().encloses(button.get_global_rect()), "%s: %s is inside the sheet, %s" % [label, button.name, view[1]])
			_check(button.size.y >= 44.0, "%s: %s is tall enough to tap, %s (%d)" % [label, button.name, view[1], button.size.y])
		if sheet.row_buttons().size() > 0:
			_check(sheet.scroll.size.y >= 3 * sheet.row_buttons()[0].size.y, "%s: at least three places show, %s (%d)" % [label, view[1], sheet.scroll.size.y])
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			_check(root.get_texture().get_image().save_png(artifact_dir.path_join("%s_%s.png" % [label, view[1]])) == OK, "save " + label)
	root.size = PORTRAIT
	for i in 8: await process_frame

func _saves() -> Array:
	return ["attempt", "career"].map(func(kind): return FileAccess.get_sha256(scene.store.path(kind)))

func _open_from_menu(label: String) -> Control:
	await _focus_accept(scene.club_menu_button)
	var entry: Button = scene.club_menu_list.get_node("ClubScores")
	_check(entry.text == label, "the menu names it %s, not %s" % [label, entry.text])
	await _focus_accept(entry)
	await _wait_for(func(): return scene.scores.visible, "the sheet opens")
	return scene.scores

func _try_leader() -> void:
	var before := _saves()
	_check("" not in before, "both the run and the Career are on disk")
	var career: Dictionary = scene.career.duplicate(true)
	var sheet := await _open_from_menu("Top 10")
	if not await _wait_for(func(): return sheet.row_buttons().size() == 10, "ten runs from the server", ROLL_FRAMES): return
	_check(not sheet.post_button.is_visible_in_tree() and sheet.try_button.disabled and sheet.copy_button.disabled, "nothing to post, copy or try yet")
	var first: Button = sheet.row_buttons()[0]
	_check(first.accessibility_name == "Place 1. ABC. 199 points. Neon League. Seed 123.", "the first row says who, what and where (%s)" % first.accessibility_name)
	await _snap("top10")
	await _tap(first)
	var code: String = RunCode.format_code({"league": "neon", "kit": "kit.afterglow", "seed": 123, "pool": "3000000", "opens": "b", "build": "abcdef1"})
	_check(sheet.code_text.text == code, "the leader's code (%s)" % sheet.code_text.text)
	_check(sheet.note.text == "Made on another version: some cards may differ.", "says it is from another build (%s)" % sheet.note.text)
	await _snap("chosen")
	await _focus_accept(sheet.copy_button)
	_check(sheet.note.text == "Code copied.", "Copy Code answers (%s)" % sheet.note.text)
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD): _check(DisplayServer.clipboard_get() == code, "the code is on the clipboard")
	await _tap(sheet.try_button)
	await _enter_lane()
	_check(lab.content.id == "neon" and lab.content.kit.id == "kit.afterglow" and lab.equipment_seed == 123 and lab.shop.rng_seed == hash([123, "shop"]), "the code's League, kit, seed and shop")
	_check(lab.shop.unlocked == ["gate.neon_champion", "gate.neon_champion_cleared"] and lab.shop.open_leagues == ["house", "neon", "royal"], "the code's shop items (%s, %s)" % [lab.shop.unlocked, lab.shop.open_leagues])
	_check(lab.save_store == null and lab.career != scene.career, "a run of its own")
	var hand: Array = lab.equipment.options()
	scene.open_menu()
	_check(scene.reset.text == "Restart Run", "the match menu is the same (%s)" % scene.reset.text)
	await _capture("seed_run_menu")
	await _focus_accept(scene.reset)
	await _enter_lane()
	_check(lab.equipment_seed == 123 and lab.save_store == null and lab.equipment.options() == hand and lab.content.kit.id == "kit.afterglow", "Restart deals the same hand")
	await _lose()
	var sections: Dictionary = lab._result_view.sections
	_check(NOTHING_NEW in sections.notes and sections.rivals.is_empty() and not lab.awards_pending(), "the result promises nothing (%s)" % str(sections.notes))
	_check(lab.career.totals.is_empty() and lab.career.unlocked.is_empty(), "its frames count toward no goal, even on its own Career (%s)" % str(lab.career.totals))
	await _capture("seed_run_result")
	await _focus_accept(lab.hud.scores_button)
	await _wait_for(func(): return scene.scores.row_buttons().size() == 10, "the board from a seed run", ROLL_FRAMES)
	_check(not scene.scores.post_button.is_visible_in_tree() and scene.scores.code_text.text.begins_with("RW2-NEON-AFTERGLOW-123-3000000-B-"), "a seed run cannot post, its code can be copied")
	await _action("ui_cancel")
	await _focus_accept(lab.hud.menu_button)
	await _wait_for(func(): return scene.screen == "menu" and scene.continue_button.visible, "back at the saved run", 600)
	_check(scene.content.id == "house" and scene.career == career and _saves() == before, "no change to the League, the Career or either file")

## Two open frames: the opener is lost with a small score.
func _lose() -> void:
	if not lab.settings_panel.assist.button_pressed: await _toggle_assist()
	for frame in 2:
		await _throw(LEAVE if frame == 0 else GUTTER)
		await _throw(GUTTER)
		await _scored()
		await _focus_accept(lab.next_rack)
	await _wait_for(func(): return lab.hud.result.visible, "League's End", ROLL_FRAMES)

func _post_result() -> void:
	await _focus_accept(scene.continue_button)
	await _enter_lane()
	_check(lab.content.id == "house" and lab.equipment_seed == 1 and lab.save_store != null, "the same House run")
	await _lose()
	_check(lab.division.outcome == "lost" and lab.total_score > 1, "a real, small score")
	await _capture("result")
	await _focus_accept(lab.hud.scores_button)
	var sheet: Control = scene.scores
	if not await _wait_for(func(): return sheet.visible and sheet.row_buttons().size() == 10, "the board from the result", ROLL_FRAMES): return
	_check(sheet.code_text.text.begins_with("RW2-HOUSE-HOUSE-1-0-7-"), "the run has its own code (%s)" % sheet.code_text.text)
	_check(not sheet.try_button.is_visible_in_tree() and not sheet.paste_button.is_visible_in_tree() and sheet.score_plate.text == str(lab.total_score), "a result shows its score, not another run's buttons")
	for ch in "xxx": await _key(ch)
	_check(sheet.initials() == "XXX", "typed initials turn the wheels (%s)" % sheet.initials())
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text == "Choose different initials.", "blocked initials", ROLL_FRAMES): return
	_check(not sheet.post_button.disabled and sheet.row_buttons().size() == 10, "the player can choose again")
	# A finger: a tap at the drum's foot turns it on by one; a drag turns it back.
	await _touch_at(sheet.wheels[0], Vector2(0.5, 0.9))
	_check(sheet.initials() == "YXX", "a tap below the letter brings the next (%s)" % sheet.initials())
	_check(sheet.note.text == sheet.POSTING.league, "new initials take the refusal away (%s)" % sheet.note.text)
	await _touch_at(sheet.wheels[0], Vector2(0.5, 0.1))
	_check(sheet.initials() == "XXX", "a tap above it brings the last (%s)" % sheet.initials())
	sheet.wheels[0].grab_focus()
	for ch in "ace": await _key(ch)
	await _snap("post")
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text.begins_with("You placed"), "the server places it", ROLL_FRAMES): return
	var mine: Array = sheet.row_buttons().filter(func(row): return row.accessibility_name.contains("ACE"))
	_check(mine.size() == 1 and mine[0].accessibility_name.contains(". %d points." % lab.total_score), "one row holds the real result")
	_check(sheet.post_button.disabled and sheet.note.text == "You placed number %d." % (sheet.row_buttons().find(mine[0]) + 1), "posted once (%s)" % sheet.note.text)
	_check(scene.throw_settings.get("initials") == "ACE", "the initials are kept for next time")
	await _snap("posted")
	print("JTOP10 ACE score=%d code=%s note=%s" % [lab.total_score, sheet.code_text.text, sheet.note.text])
	await _action("ui_cancel")
	_check(not sheet.visible and lab.hud.result.visible, "Back returns to the result")
	await _focus_accept(lab.hud.menu_button)
	await _through_awards()
	await _wait_for(func(): return scene.screen == "menu", "the Clubhouse", 600)

## The circuit's last throw, for real, then its own board.
func _post_circuit() -> void:
	var almost := Circuit.new()
	almost.path = scene.store.directory.path_join(Circuit.FILE)
	for symbol in "123456789090807060504030201000": almost._record(Circuit.COUNTS.find(symbol))
	_check(almost.target == 22 and not almost.finished(), "one strike from the end")
	almost.save()
	scene.throw_settings.assist = true
	scene.carousel.grab_focus()
	for i in 2:
		await _action("ui_left")
		await _wait_for(func(): return not scene.carousel.sliding(), "carousel")
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.puzzle_menu != null, "Puzzle Challenge")
	await _tap(scene.puzzle_menu.tiles_box.get_node("Type_world"))
	await _focus_accept(scene.puzzle_menu.play_button)
	await _enter_lane()
	var panel = lab.assist_panel
	panel.position_slider.value = 0.10
	panel.aim_slider.value = 0.0
	panel.power_slider.value = 0.7
	await _focus_accept(panel.throw_button)
	if not await _wait_for(func(): return lab.state == "division_over", "the board closes", ROLL_FRAMES): return
	var done: Control = lab.get_node("EndlessBoard")
	await _capture("world_result")
	await _focus_accept(done.find_child("WorldTop10", true, false))
	var sheet: Control = scene.scores
	if not await _wait_for(func(): return sheet.visible and sheet.row_buttons().size() == 3, "the circuits from the server", ROLL_FRAMES): return
	_check(sheet.title.text == "Around The World" and sheet.initials() == "ACE" and sheet.score_plate.text == "31" and not sheet.code_text.is_visible_in_tree(), "a circuit posts its throws, and has no run code")
	await _tap(sheet.post_button)
	if not await _wait_for(func(): return sheet.note.text == "You placed number 1.", "the perfect circuit leads", ROLL_FRAMES): return
	await _snap("world")
	await _action("ui_cancel")
	_check(not sheet.visible and is_instance_valid(done) and done.visible, "Back returns to the closed board")
	await _focus_accept(lab.get_node("EndlessBoard").find_child("WorldActions", true, false).get_child(1))
	await _wait_for(func(): return scene.puzzle_menu != null, "Puzzle Challenge again")
	await _focus_accept(scene.puzzle_menu.back_button)
	await _wait_for(func(): return scene.puzzle_menu == null or not is_instance_valid(scene.puzzle_menu) or not scene.puzzle_menu.is_inside_tree() or scene.puzzle_menu.page != "world", "back out")
	if scene.puzzle_menu != null and is_instance_valid(scene.puzzle_menu): await _focus_accept(scene.puzzle_menu.back_button)
	sheet = await _open_from_menu("Top 10")
	await _focus_accept(sheet.tabs["world"])
	_check(await _wait_for(func(): return sheet.row_buttons().size() == 4 and sheet.row_buttons()[0].accessibility_name == "Place 1. ACE. 31 throws.", "the other tab shows the circuits", ROLL_FRAMES), "both boards from the Clubhouse")
	await _action("ui_cancel")

func _codes_only() -> void:
	var sheet := await _open_from_menu("Run Codes")
	_check(not sheet.scroll.is_visible_in_tree() and not sheet.tabs["world"].is_visible_in_tree() and sheet.paste_button.has_focus(), "codes alone, with no board")
	_check(sheet.title.text == "Run Codes", "the sheet is named for what it has")
	for text in [["hello, this is not a code", "That is not a run code."], ["RW1-NEON-NEON-123-0000000000-NATIVE", "That code is from an older version of the game."], ["", "Copy a run code first, then paste it here."]]:
		sheet.clip.pasted.emit(text[0])
		_check(sheet.note.text == text[1] and sheet.try_button.disabled and sheet.code_text.text.is_empty(), "%s: %s" % text)
	await _snap("codes_empty")
	sheet.clip.pasted.emit("  rw2-foundry-forge-57063-0-3f-native ")
	_check(sheet.code_text.text == "RW2-FOUNDRY-FORGE-57063-0-3F-NATIVE" and not sheet.try_button.disabled and sheet.note.text.is_empty(), "a pasted code is read (%s, %s)" % [sheet.code_text.text, sheet.note.text])
	await _snap("codes")
	await _focus_accept(sheet.try_button)
	await _enter_lane()
	_check(lab.content.id == "foundry" and lab.content.kit.id == "kit.forge" and lab.equipment_seed == 57063 and lab.shop.open_leagues == RunCode.LEAGUES, "a League and kit this Career has not opened")
	scene.open_menu()
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu", "the Clubhouse")

func _key(ch: String) -> void:
	for pressed in [true, false]:
		var key := InputEventKey.new()
		key.keycode = ch.to_upper().unicode_at(0)
		key.unicode = ch.unicode_at(0)
		key.pressed = pressed
		Input.parse_input_event(key)
		await process_frame

func _touch_at(control: Control, where: Vector2) -> void:
	var rect := control.get_global_rect()
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = root.get_screen_transform() * (rect.position + rect.size * where)
		event.pressed = pressed
		Input.parse_input_event(event)
		await process_frame
	await process_frame
