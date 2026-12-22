extends "res://tests/slice_journey.gd"
## JTOP10. tools/test_scores.py supplies a private server and save directory.
## A saved House run survives a visit to the leader's Neon seed. Continue the
## original run, lose the opener through real throws and opt in to post it.
const LANDSCAPE := Vector2i(800, 450)
const TOP_CODE := "RW1-NEON-NEON-123-0000000000-NATIVE"

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "Clubhouse")
	await _focus_accept(scene.enter)
	await _enter_lane()
	_check(lab.content.id == "house" and lab.equipment_seed == 1, "the original House run")
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu" and scene.continue_button.visible, "the run is saved")
	await _try_leader()
	if failures.is_empty(): await _post_house_result()
	if failures.is_empty(): print("ROGUEWOOD_JTOP10_OK")
	quit(0 if failures.is_empty() else 1)

func _enter_lane() -> void:
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "the alley opens", ROLL_FRAMES)
	lab = scene.lab
	lab.trial_log_path = ""

func _snap(label: String) -> void:
	for size in [PORTRAIT, LANDSCAPE]:
		root.size = size
		for i in 6: await process_frame
		var board: Control = scene.scores
		_check(scene.get_viewport_rect().encloses(board.sheet.get_global_rect()), "score sheet fits %s (%s inside %s)" % [size, board.sheet.get_global_rect(), scene.get_viewport_rect()])
		_check(board.board_scroll.size.y >= 73, "a full score fits %s" % size)
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			var image := root.get_texture().get_image()
			var name := label + ("_portrait.png" if size == PORTRAIT else "_landscape.png")
			_check(image.save_png(artifact_dir.path_join(name)) == OK, "save " + name)
	root.size = PORTRAIT
	for i in 6: await process_frame

func _saves() -> Array:
	return [FileAccess.get_sha256(scene.store.path("attempt")), FileAccess.get_sha256(scene.store.path("career"))]

func _try_leader() -> void:
	var before := _saves()
	_check("" not in before, "both the attempt and Career are on disk")
	var career: Dictionary = scene.career.duplicate(true)
	await _focus_accept(scene.club_menu_button)
	await _focus_accept(scene.club_menu_list.get_node("ClubGameSettings"))
	await _focus_accept(scene.club_settings_list.get_node("ClubScores"))
	var board: Control = scene.scores
	if not await _wait_for(func(): return board.visible and board.rows.get_child_count() == 10, "ten scores from the server", ROLL_FRAMES): return
	_check(not board.submit_button.is_visible_in_tree() and board.play_button.disabled, "no post or empty replay")
	var first: Button = board.rows.get_node("Rank1")
	_check(first.accessibility_name.contains("ABC") and first.accessibility_name.contains("Seed 123"), "the first row identifies the player and seed")
	for i in 6: await process_frame
	await _tap(first)
	_check(board.code.text == TOP_CODE and not board.play_button.disabled, "select the leader’s complete code (%s)" % board.code.text)
	await _snap("top10")
	await _focus_accept(board.copy_button)
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		_check(DisplayServer.clipboard_get() == TOP_CODE, "Copy code puts the same seed on the clipboard")
	if board.play_button.disabled: return
	await _tap(board.play_button)
	await _enter_lane()
	_check(lab.content.id == "neon" and lab.content.kit.id == "kit.neon" and lab.equipment_seed == 123
		and lab.shop.rng_seed == hash([123, "shop"]) and lab.shop.unlocked.is_empty(), "shared League, kit, seed and shop")
	_check(lab.save_store == null and lab.equipment.MODEL == "deck", "an isolated run with the standard deck")
	var hand: Array = lab.equipment.options()
	await _focus_accept(scene.reset)
	await _enter_lane()
	_check(lab.equipment_seed == 123 and lab.save_store == null and lab.equipment.options() == hand, "restart repeats the shared hand")
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu" and scene.continue_button.visible, "back at the saved run")
	_check(scene.content.id == "house" and scene.career == career and _saves() == before, "no change to League, Career or save files")

func _post_house_result() -> void:
	await _focus_accept(scene.continue_button)
	await _enter_lane()
	_check(lab.content.id == "house" and lab.equipment_seed == 1 and lab.save_store != null, "resume the same House run")
	await _toggle_assist()
	for frame in 2:
		await _throw(LEAVE if frame == 0 else GUTTER)
		await _throw(GUTTER)
		await _scored()
		await _focus_accept(lab.next_rack)
	if not await _wait_for(func(): return lab.hud.result.visible, "League result"): return
	_check(lab.division.outcome == "lost" and lab.total_score > 1, "two open frames bank a ranked loss")
	await _focus_accept(lab.hud.scores_button)
	var board: Control = scene.scores
	if not await _wait_for(func(): return board.visible and board.rows.get_child_count() == 10, "results board", ROLL_FRAMES): return
	_check(board.code.text == "RW1-HOUSE-HOUSE-1-0000000000-NATIVE" and not board.play_button.visible, "the result has its own code")
	_check(board.submit_button.is_visible_in_tree() and board.submit_button.disabled, "posting needs initials")
	board.initials.text = "xxx"
	board.initials.text_changed.emit(board.initials.text)
	await _tap(board.submit_button)
	if not await _wait_for(func(): return board.status.text == "Choose different initials.", "initials rejected", ROLL_FRAMES): return
	_check(not board.submit_button.disabled and board.rows.get_child_count() == 10, "retry without losing the board")
	await _snap("initials")
	board.initials.clear()
	board.initials.grab_focus()
	for ch in "ace":
		for pressed in [true, false]:
			var key := InputEventKey.new()
			key.keycode = ch.to_upper().unicode_at(0)
			key.unicode = ch.unicode_at(0)
			key.pressed = pressed
			Input.parse_input_event(key)
			await process_frame
	await process_frame
	_check(not board.submit_button.disabled, "three initials enable posting (%s)" % board.initials.text)
	await _snap("post")
	await _tap(board.submit_button)
	if not await _wait_for(func(): return not board.refresh_button.disabled, "the server replies", ROLL_FRAMES): return
	_check(board.submit_button.disabled and board.status.text.contains("placed"), "successful POST: " + board.status.text)
	var mine: Array = board.rows.get_children().filter(func(row): return row.accessibility_name.contains("ACE"))
	_check(mine.size() == 1 and mine[0].accessibility_name.contains("%d points" % lab.total_score), "one entry matches the real result")
	print("JTOP10 ACE score=%d code=%s status=%s" % [lab.total_score, board.code.text, board.status.text])
	await _action("ui_cancel")
	_check(not board.visible and lab.hud.result.visible, "Back restores the result")
