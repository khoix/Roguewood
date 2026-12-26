extends "res://tests/slice_journey.gd"
## JDATA (DATA-1, owner 2026-12-04: "a way to export/import player data between
## games"): the Clubhouse menu's Player Data page, in the real game. Three engine
## processes share one save directory; the export file is kept in the artifacts.
##   1 a fresh Career plays into run 1 and back to the Clubhouse (a run saved), with
##     a throw setting changed; Menu > Player Data > Export to File, through the
##     file dialog: the file holds the Career, the run and the settings;
##   2 "another game": its saves are removed before it starts (a logged fixture
##     step). Import from File refuses a file that is not player data and changes
##     nothing; then the export: the page says what it holds and waits; Cancel
##     changes nothing; Import again and Replace My Data: the Career, the run
##     (Continue Run 1) and the setting are this game's;
##   3 restart: the imported Career, run and setting are still there. UI-67: Reset
##     My Data asks in a pop-up (it fits in landscape); Cancel changes nothing;
##     Reset deletes the Career, the run and the settings (pressed in the resumed
##     run's own menu, which leaves the run first);
##   4 restart: still a fresh Career, no run, default settings.
## The Web's download and file picker are the browser's (src/platform/data_files.gd).
var stage := 1

func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
		if arg.begins_with("--stage="): stage = int(arg.trim_prefix("--stage="))
	if stage == 2: _wipe_saves()
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.screen == "menu", "menu")
	if stage == 1: await _stage_one()
	elif stage == 2: await _stage_two()
	elif stage == 3: await _stage_three()
	else: await _stage_four()
	if "--inject-failure" in OS.get_cmdline_user_args(): _check(false, "Injected diagnostic failure")
	if failures.is_empty(): print("ROGUEWOOD_JDATA_OK" if stage == 4 else "ROGUEWOOD_JDATA_STAGE%d_OK" % stage)
	quit(0 if failures.is_empty() else 1)

## The Clubhouse's captures: no match to describe.
func _capture(label: String) -> void:
	print("JDATA %s screen=%s career_runs=%d status='%s'" % [label, scene.screen, int(scene.career.attempts), scene.data_status.text if scene.data_status else ""])
	if DisplayServer.get_name() == "headless" or artifact_dir.is_empty(): return
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if image == null or image.is_empty() or image.save_png(artifact_dir.path_join(label + ".png")) != OK:
		_check(false, "Cannot capture " + label)

func _export_path() -> String:
	return artifact_dir.path_join("player-data.json")

func _save_dir() -> String:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save-dir="): return arg.trim_prefix("--save-dir=")
	return "user://saves"

func _wipe_saves() -> void:
	var dir := _save_dir()
	for file in ["career.json", "career.json.bak", "attempt.json", "attempt.json.bak", "settings.json"]:
		if FileAccess.file_exists(dir.path_join(file)): DirAccess.remove_absolute(dir.path_join(file))
	print("JDATA fixture: another game, its saves removed")

func _open_page() -> void:
	await _tap(scene.club_menu_button)
	await _wait_for(func(): return scene.club_menu.visible, "the Clubhouse menu")
	await _tap(scene.club_menu_list.get_node("ClubGameSettings")) # W19-13h: under Game Settings
	await _wait_for(func(): return scene.club_settings_list.visible, "the Game Settings page")
	var entry: Button = scene.club_settings_list.get_node("ClubPlayerData")
	_check(entry.is_visible_in_tree() and entry.text == "Manage Data" and scene.get_viewport_rect().encloses(entry.get_global_rect()), "Manage Data is in Game Settings, on screen (%s)" % str(entry.get_global_rect()))
	await _tap(entry)
	await _wait_for(func(): return scene.club_data_list.visible, "the Player Data page")

## A player in the file dialog: goes to the folder, types the name, presses OK.
func _choose(path: String) -> void:
	await _wait_for(func(): return scene.data_files.dialog != null and scene.data_files.dialog.visible, "the file dialog")
	var dialog: FileDialog = scene.data_files.dialog
	dialog.current_dir = path.get_base_dir()
	await process_frame
	await process_frame
	if dialog.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		dialog.get_line_edit().text = path.get_file() # types the name
	else:
		var row := _list_row(dialog, path.get_file()) # picks it in the list, as a tap does
		_check(not row.is_empty(), "the dialog lists %s" % path.get_file())
		if not row.is_empty():
			row[0].select(row[1])
			row[0].item_selected.emit(row[1])
	await process_frame
	dialog.get_ok_button().grab_focus()
	await _action("ui_accept")
	for i in 3: await process_frame

## The dialog's file list (an ItemList in Godot 4.5) and the row named `file_name`:
## [list, index], or [] if it is not listed.
func _list_row(node: Node, file_name: String) -> Array:
	for child in node.get_children(true):
		if child is ItemList and child.is_visible_in_tree():
			for i in child.item_count:
				if child.get_item_text(i) == file_name: return [child, i]
		var found := _list_row(child, file_name)
		if not found.is_empty(): return found
	return []

func _stage_one() -> void:
	await _focus_accept(scene.enter)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "run 1", ROLL_FRAMES)
	lab = scene.lab
	lab.settings_panel.sensitivity.value = 1.3
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu" and scene.continue_button.visible, "back in the Clubhouse, run 1 saved")
	lab = null # freed with the run
	for i in 40: await process_frame # the settings save within half a second
	# Old Careers recorded lifetime Fading spares without granting Last Light.
	print("JDATA fixture: a pre-fix Career with six Fading spares and no Last Light")
	scene.career.totals["fading_spares"] = 6
	scene._save_career()
	scene.store.write("boards", {"world": [{"initials": "ACE", "throws": 40}]}) # TOP10-LOCAL: this device's Top 10
	scene.store.write("passes", {"world": {"board": "world", "start": {}, "token": "t"}}) # TOP10-TOKEN
	scene.unsent.add("world", {"trace": "0", "pass": {"board": "world", "start": {}, "token": "t"}}, "ACE") # TOP10-LATER
	await _open_page()
	await _capture("jdata_page")
	if FileAccess.file_exists(_export_path()): DirAccess.remove_absolute(_export_path())
	await _tap(scene.club_data_list.get_node("ExportPlayerData"))
	await _capture("jdata_export_dialog")
	await _choose(_export_path())
	_check(FileAccess.file_exists(_export_path()) and scene.data_status.visible and scene.data_status.text.contains("player-data.json"),
		"Export writes the file and says so: '%s'" % scene.data_status.text)
	var data = JSON.parse_string(FileAccess.get_file_as_string(_export_path()))
	_check(data is Dictionary and data.format == "roguewood-player-data" and int(data.career.payload.attempts) == 1
		and int(data.attempt.payload.attempt) == 1 and is_equal_approx(float(data.settings.sensitivity), 1.3),
		"the file holds the Career (1 run), run 1 and the changed setting")
	await _capture("jdata_exported")

func _stage_two() -> void:
	_check(not scene.continue_button.visible and int(scene.career.attempts) == 0, "another game: a fresh Career, no run")
	await _open_page()
	# Not player data: refused, nothing changes.
	var junk := artifact_dir.path_join("not-player-data.json")
	var file := FileAccess.open(junk, FileAccess.WRITE)
	file.store_string("{\"hello\": 1}")
	file.close()
	await _tap(scene.data_import)
	await _choose(junk)
	_check(scene.data_status.visible and scene.data_status.text.contains("not a Roguewood player data file") and scene.data_import.text == "Import from File"
		and int(scene.career.attempts) == 0, "a file that is not player data is refused: '%s'" % scene.data_status.text)
	await _capture("jdata_refused")
	# The export: described, then Cancel.
	await _tap(scene.data_import)
	await _choose(_export_path())
	_check(scene.data_status.text.contains("1 run") and scene.data_status.text.contains("a run in progress, and its own Top 10") and scene.data_status.text.contains("run, Top 10 and settings") and scene.data_import.text == "Replace My Data"
		and scene.data_cancel.visible and int(scene.career.attempts) == 0, "the page says what the file holds and waits: '%s'" % scene.data_status.text)
	await _capture("jdata_confirm")
	await _tap(scene.data_cancel)
	_check(scene.data_import.text == "Import from File" and not scene.data_cancel.visible and not scene.continue_button.visible, "Cancel changes nothing")
	# Import and replace.
	await _tap(scene.data_import)
	await _choose(_export_path())
	await _tap(scene.data_import)
	await _wait_for(func(): return not scene.club_menu.visible and scene.continue_button.visible, "the imported run is offered")
	_check(scene.career.mastery.get("mastery.last_light", {}).get("career_attempt", -1) == 0
		and scene.store.read("career").payload.unlocked.count("gate.mastery_last_light") == 1,
		"import immediately credits and saves prior Fading spares without attributing the award to this run")
	_check(int(scene.career.attempts) == 1 and scene.continue_button.text.contains("Run 1") and is_equal_approx(float(scene.throw_settings.sensitivity), 1.3)
		and scene.notice.text.contains("imported"), "Replace My Data: the Career, run 1 and the setting are this game's (%s; %s)" % [scene.continue_button.text, scene.notice.text])
	_check(scene.scores.device.read("world").rows.size() == 1, "the file's Top 10 is this device's")
	await _capture("jdata_imported")

func _stage_three() -> void:
	_check(int(scene.career.attempts) == 1 and scene.continue_button.visible and scene.continue_button.text.contains("Run 1")
		and is_equal_approx(float(scene.throw_settings.sensitivity), 1.3), "after a restart the imported Career, run and setting remain")
	await _focus_accept(scene.continue_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "the imported run resumes", ROLL_FRAMES)
	_check(int(scene.session.attempt) == 1, "Continue resumes the imported run 1")
	_check(scene.career.unlocked.count("gate.mastery_last_light") == 1 and int(scene.career.totals.fading_spares) == 6
		and "gate.mastery_last_light" not in scene.lab.shop.unlocked,
		"after restarting, Last Light is held once and the resumed shop keeps its original pool")
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu", "back in the Clubhouse")
	# Landscape: the menu with Player Data, and its page, fit the screen.
	root.size = Vector2i(844, 390)
	for i in 6: await process_frame
	await _open_page()
	var screen: Rect2 = scene.get_viewport_rect()
	var buttons: Array = [scene.club_data_list.get_node("ExportPlayerData"), scene.data_import, scene.club_data_list.get_node("PlayerDataBack")]
	for i in 4: await process_frame
	var about: Control = scene.club_data_list.get_node("PlayerDataAbout")
	_check(buttons.all(func(b): return screen.encloses(b.get_global_rect())) and about.get_global_rect().end.y <= buttons[0].get_global_rect().position.y,
		"landscape: the Player Data page fits, its note above the buttons (%s; %s)" % [str(about.get_global_rect()), str(buttons.map(func(b): return b.get_global_rect()))])
	await _capture("jdata_landscape")
	# Play notes (owner, 2026-12-22: "Make the hamburger menu consistent throughout the
	# whole game. For example, About and Manage Data aren't here in puzzle challenge."):
	# a run's menu holds Manage Data too; its reset leaves the run, and nothing of the
	# run is written after the data are gone.
	scene.close_club_menu()
	await _focus_accept(scene.continue_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "the run resumes for its own menu", ROLL_FRAMES)
	lab = scene.lab
	await _focus_accept(scene.menu_button)
	await _focus_accept(scene.settings_entry)
	await _focus_accept(scene.data_entry)
	_check(scene.club_data_list.is_visible_in_tree() and scene._menu_sheet.is_ancestor_of(scene.club_data_list) and lab.input_paused,
		"Play notes: Manage Data opens in the run's menu, over the paused lane")
	await _capture("jdata_run_page")
	await _reset_data()
	_check(scene.lab == null and scene.session.is_empty() and not scene.session_menu.visible, "Play notes: the reset in a run leaves the run first")

## UI-67: Reset My Data, asked in a pop-up over the page.
func _reset_data() -> void:
	var reset: Button = scene.club_data_list.get_node("ResetPlayerData")
	var screen: Rect2 = scene.get_viewport_rect()
	_check(screen.encloses(reset.get_global_rect()), "Reset My Data is on the page, on screen (%s)" % str(reset.get_global_rect()))
	await _tap(reset)
	var popup = scene.confirm
	_check(popup.visible and popup.heading.text == "Reset Player Data?" and popup.cancel_button.has_focus()
		and screen.encloses(popup.confirm_button.get_global_rect()) and screen.encloses(popup.message.get_global_rect()),
		"Reset My Data asks in a pop-up that fits the landscape screen ('%s'; %s)" % [popup.heading.text, str(popup.card.get_global_rect())])
	await _capture("jdata_reset_popup")
	await _tap(popup.cancel_button)
	_check(not popup.visible and scene.club_data_list.visible and int(scene.career.attempts) == 1 and scene.store.read("attempt").ok, "Cancel changes nothing")
	scene.store.write("seed", scene.store.read("attempt").payload) # SEED-SAVE: a run code's run goes too
	scene.store.write("score", {"score": 90}) # CASE-SCORE: and a score still to be asked about
	await _tap(reset)
	await _tap(popup.confirm_button)
	await _wait_for(func(): return not scene.club_menu.visible and scene.screen == "menu", "back in the Clubhouse after the reset")
	_check(int(scene.career.attempts) == 0 and not scene.continue_button.visible and not scene.store.read("career").ok and not scene.store.read("attempt").ok and not scene.store.read("seed").ok and not scene.store.exists("score") and not scene.store.exists("boards") and not scene.store.exists("passes") and not scene.store.exists("unsent")
		and is_equal_approx(float(scene.throw_settings.sensitivity), 0.4) and scene.notice.text.contains("reset"),
		"Reset: a fresh Career, no run, default settings (%s; %s)" % [scene.notice.text, str(scene.throw_settings.sensitivity)])
	await _capture("jdata_reset")

func _stage_four() -> void:
	_check(int(scene.career.attempts) == 0 and not scene.continue_button.visible and is_equal_approx(float(scene.throw_settings.sensitivity), 0.4),
		"after a restart the reset holds: a fresh Career, no run, default settings")
