extends "res://tests/salvage_c24_journey.gd"
## Native controls and real throws; explicit C24 equipment/practice fixture.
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
	_fixture()
	_check(lab.run.place("pin_mod.spread",0,"rack:5").is_empty(), "fixture Spread host")
	_check(lab.run.link_mod(5,9).is_empty(), "fixture Spread recipient")
	lab._build_equipment()
	lab._new_roll(false)
	print("JAVS2N fixture: practice/C24 rack, Spread 5->9, two Gold cards with Rail/Ballast; no target/unlock assertions")
	for next_mode in MODES:
		mode = next_mode
		root.size = Vector2i(1280,720) if mode == "reduced" else PORTRAIT
		await _settings()
		var start: int = lab.motion.abilities.history.size()
		for kind in [false,true]:
			strike_case = kind
			var frame := await _rule_frame([STRIKE,CLEANUP] if kind else [GUTTER,GUTTER],[0.0,0.0],mode + (" strike" if kind else " standing"))
			await _capture("s2_settings_" + mode + ("_strike" if kind else "_standing"))
			if frame.match_over:
				await _to_shop("settings controls")
				await _leave_shop()
			else: await _focus_accept(lab.next_rack)
			await _aim()
		var events: Array = lab.motion.abilities.history.slice(start).filter(func(e): return e.id in BATCH)
		for id in BATCH:
			_check(events.any(func(e): return e.id == id), "native event exists: " + mode + " / " + id)
		if mode == "muted":
			_check(events.all(func(e): return not e.audio_played), "native Mute suppresses all six sounds")
		elif mode == "skipped":
			var skipped: Array = events.filter(func(e): return e.skipped)
			_check(not skipped.is_empty() and skipped.all(func(e): return not e.audio_played), "real Skip silences skipped scoring cues")
		else:
			for id in BATCH: _check(events.any(func(e): return e.id == id and e.audio_played), "native unmuted sound: " + mode + " / " + id)
		if mode in ["unmuted","reduced","flash"]:
			for id in BATCH: _check(captures.has(mode + "_" + id), "visible native cue: " + mode + " / " + id)
	if failures.is_empty(): print("ROGUEWOOD_SALVAGE_S2_SETTINGS_OK")
	quit(0 if failures.is_empty() else 1)

func _to_arm() -> String:
	return ballast if strike_case else rail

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
		await _capture("s2_settings_paid_" + key.replace(".","_"))

func _throw(shot: Array, spin: float = 0.0, set_spin: bool = true) -> Dictionary:
	await _aim()
	var panel: Control = lab.assist_panel
	await _slide(panel.position_slider,shot[0])
	await _slide(panel.aim_slider,shot[1])
	await _slide(panel.power_slider,shot[2])
	if set_spin: await _slide(panel.spin_slider,spin)
	var count: int = lab.history.size()
	await _focus_accept(panel.throw_button)
	for tick in ROLL_FRAMES:
		if tick >= 4:
			_check(lab.motion.abilities.salvage_s2.roll_glyph.get_global_rect().position.y >= lab.hud.bar.get_global_rect().end.y + 4, "launch cue clears actual HUD edge")
			await _capture_cue(lab.motion.abilities.salvage_s2.roll_glyph)
		if mode == "effects_off": _check(not lab.motion.abilities.salvage_s2.effects_enabled, "effects-off hides live Spread/roll accents")
		if lab.history.size() == count + 1: return lab.history[-1]
		await process_frame
	_check(false,"settings throw settles")
	return {}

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
