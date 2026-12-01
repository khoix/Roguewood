extends "res://tests/salvage_c23_journey.gd"
## AV-S1 native Mute/Skip with real throws; logged practice/rack fixture.
const CHECK_IDS := ["pin.chain", "pin.polished", "pin_mod.copper_coating", "charm.carbon_copy"]
var skip_score := false
func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _action("ui_accept")
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "throw lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	_check(lab.content.id == "salvage_c20", "C20 fixture loaded")
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.assist)
	lab.settings_panel.use_practice() # logged fixture: keep three control throws in one match
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)

	print("JAVS1N fixture: practice plus C23 rack; no target/unlock assertions")
	_fixture_rack()
	lab._new_roll(false)
	await _aim()
	await _mute(true)
	for mode in ["muted", "skipped", "unmuted"]:
		skip_score = mode == "skipped"
		var start: int = lab.motion.abilities.history.size()
		await _rule_frame([STRIKE, CLEANUP], [0.0, 0.0], mode)
		var events: Array = lab.motion.abilities.history.slice(start).filter(func(e): return e.id in CHECK_IDS)
		for id in CHECK_IDS:
			_check(events.any(func(e): return e.id == id), "native paid event exists: " + mode + " / " + id)
		if mode == "muted":
			_check(events.all(func(e): return not e.audio_played), "native Mute suppresses all four item sounds")
		elif mode == "skipped":
			var skipped: Array = events.filter(func(e): return e.skipped)
			_check(not skipped.is_empty() and skipped.all(func(e): return not e.audio_played), "real scoring Skip suppresses remaining item sounds")
		else:
			for id in CHECK_IDS:
				_check(events.any(func(e): return e.id == id and e.audio_played and not e.skipped), "unmuted native positive control: " + id)
		await _capture("s1_native_" + mode)
		if mode != "unmuted":
			await _focus_accept(lab.next_rack)
			await _aim()
			if mode == "muted": await _mute(false)
	if failures.is_empty(): print("ROGUEWOOD_SALVAGE_S1_NEGATIVE_OK")
	quit(0 if failures.is_empty() else 1)

func _mute(value: bool) -> void:
	if lab.motion.sound.muted == value: return
	await _focus_accept(scene.sound_entry)
	await _focus_accept(lab.motion.sound.mute_button)
	await _focus_accept(lab.motion.sound.back_button)
	await _focus_accept(scene.resume)
	_check(lab.motion.sound.muted == value and lab.settings.sound_muted == value, "native Mute setting applies")

func _scored() -> Dictionary:
	await _wait_for(func(): return lab.state == "scoring", "score reveal", ROLL_FRAMES)
	if skip_score: await _focus_accept(lab.score_panel)
	for tick in ROLL_FRAMES * 4:
		OS.delay_msec(16) # Dummy mixer progresses on wall time
		if lab.state == "frame_done": return lab.scored_frames[-1]
		await process_frame
	_check(false, "score reveal finishes")
	return lab.scored_frames[-1]
