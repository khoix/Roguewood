extends "res://tests/salvage_c23_journey.gd"
## Native controls and real throws; explicit three-material C20/practice fixture.
const BATCH = ["charm.tin_tally", "charm.rubber_band", "charm.cast_iron"]
const MODES = ["muted", "skipped", "unmuted", "reduced", "flash", "effects_off"]
var mode := ""
var strike_case := false
var captures := {}
func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--artifact-dir="): artifact_dir = arg.trim_prefix("--artifact-dir=")
	root.size = PORTRAIT
	scene = load("res://src/bootstrap/bootstrap.tscn").instantiate()
	root.add_child(scene)
	await process_frame
	await _wait_for(func(): return scene.enter.has_focus(), "menu focus")
	await _action("ui_accept")
	await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "lab ready")
	lab = scene.lab
	lab.trial_log_path = ""
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.assist)
	lab.settings_panel.use_practice() # logged fixture; target-free repeat matches
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	for position in range(1,11):
		lab.run.rack[position] = {"item_id":"pin.iron" if position == 1 else "pin.rubber" if position == 2 else "pin.tin" if position in [7,10] else "pin.wood", "paid":4, "mod":"", "mod_paid":0, "growth":0}
	lab.run.charms = BATCH.map(func(id): return {"item_id":id,"paid":4,"mod":"","mod_paid":0,"growth":0})
	lab._build_equipment()
	lab._new_roll(false)
	print("JAVS3N fixture: practice/C20, Iron 1, Rubber 2, Tin 7/10, three material Charms; no target/unlock assertions")
	for next_mode in MODES:
		mode = next_mode
		root.size = Vector2i(1280,720) if mode == "reduced" else PORTRAIT
		await _settings()
		var start: int = lab.motion.abilities.history.size()
		for kind in [false,true]:
			strike_case = kind
			var frame_start: int = lab.motion.abilities.history.size()
			var frame := await _rule_frame([STRIKE,CLEANUP] if kind else [GUTTER,GUTTER],[0.0,0.0],mode + (" strike" if kind else " standing"))
			var frame_events: Array = lab.motion.abilities.history.slice(frame_start).filter(func(e): return e.id in BATCH)
			if not kind:
				_check(frame.reports[-1].knockdown_log.standing.size() == 10, "gutters leave all material pins standing")
				_check(frame_events.is_empty(), "standing material pins produce no success glyph or sound")
			else:
				for id in BATCH: _check(frame_events.any(func(e): return e.id == id and e.details.amount > 0), "paid material event: " + mode + " / " + id)
			await _capture("s3_settings_" + mode + ("_strike" if kind else "_standing"))
			if frame.match_over:
				await _to_shop("settings controls")
				await _leave_shop()
			else: await _focus_accept(lab.next_rack)
			await _aim()
		var events: Array = lab.motion.abilities.history.slice(start).filter(func(e): return e.id in BATCH)
		for id in BATCH:
			_check(events.any(func(e): return e.id == id), "native event exists: " + mode + " / " + id)
		if mode == "muted":
			_check(events.all(func(e): return not e.audio_played), "native Mute suppresses all three sounds")
		elif mode == "skipped":
			var skipped: Array = events.filter(func(e): return e.skipped)
			_check(not skipped.is_empty() and skipped.all(func(e): return not e.audio_played), "real Skip silences skipped scoring cues")
		else:
			for id in BATCH: _check(events.any(func(e): return e.id == id and e.audio_played), "native unmuted sound: " + mode + " / " + id)
		if mode in ["unmuted","reduced","flash"]:
			for id in BATCH: _check(captures.has(mode + "_" + id), "visible native cue: " + mode + " / " + id)
	if failures.is_empty(): print("ROGUEWOOD_SALVAGE_S3_SETTINGS_OK")
	quit(0 if failures.is_empty() else 1)

func _to_arm() -> String:
	return ""

func _settings() -> void:
	await _focus_accept(scene.sound_entry)
	if lab.motion.sound.muted != (mode == "muted"): await _focus_accept(lab.motion.sound.mute_button)
	if lab.motion.sound.enabled != (mode != "effects_off"): await _focus_accept(lab.motion.sound.effects_button)
	await _focus_accept(lab.motion.sound.back_button)
	await _focus_accept(scene.resume)
	await _focus_accept(scene.options)
	if lab.settings.reduced_motion != (mode == "reduced"): await _focus_accept(lab.settings_panel.reduced_motion)
	if lab.settings.reduced_flash != (mode == "flash"): await _focus_accept(lab.settings_panel.reduced_flash)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	_check(lab.settings.sound_muted == (mode == "muted") and lab.settings.get("ability_effects",true) == (mode != "effects_off"), "native sound/effects settings applied")
	_check(lab.settings.reduced_motion == (mode == "reduced") and lab.settings.reduced_flash == (mode == "flash"), "native motion/flash settings applied")

func _observe(glyph: Control) -> void:
	if mode == "effects_off":
		_check(not glyph.enabled, "effects-off disables live cue")
		return
	if mode not in ["unmuted","reduced","flash"] or glyph.style == null or glyph.age >= glyph.style.duration: return
	var id: String = glyph.style.item_id
	if id not in BATCH: return
	_check(glyph.still == (mode in ["reduced","flash"]), "cue follows actual accessibility setting: " + id)
	_check(glyph.identity == preload("res://src/presentation/item_assets.gd").slot(id,"icon"), "resolved cue identity: " + id)

func _capture_cue(glyph: Control) -> void:
	_observe(glyph)
	if mode not in ["unmuted","reduced","flash"] or glyph.style == null or glyph.age >= glyph.style.duration: return
	var id: String = glyph.style.item_id
	if id not in BATCH: return
	var key := mode + "_" + id
	if not captures.has(key):
		captures[key] = true
		await _capture("s3_settings_paid_" + key.replace(".","_"))

func _scored() -> Dictionary:
	await _wait_for(func(): return lab.state == "scoring", "score reveal", ROLL_FRAMES)
	if mode == "skipped": await _focus_accept(lab.score_panel)
	for tick in ROLL_FRAMES * 4:
		OS.delay_msec(16)
		await _capture_cue(lab.motion.abilities.glyph)
		if lab.state == "frame_done": return lab.scored_frames[-1]
		await process_frame
	_check(false,"settings score reveal finishes")
	return lab.scored_frames[-1]
