extends "res://tests/salvage_c23_journey.gd"
## AV-S1 native Mute/Skip with real throws; logged practice/rack fixture.
const CHECK_IDS := ["pin.chain", "pin.polished", "pin_mod.copper_coating", "charm.carbon_copy", "ball.rebuilt", "ball_mod.title_weld"]
var skip_score := false
var capture_mode := ""
var paid_captures := {}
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
	await _focus_accept(lab.settings_panel.assist)
	lab.settings_panel.use_practice() # logged fixture: keep three control throws in one match
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)

	print("JAVS1N fixture: practice plus C23 rack; no target/unlock assertions")
	_fixture_rack()
	# The same logged two-modification history as J03C23, before the first throw.
	lab.run.cards.clear()
	_check(lab.run.place("ball.rebuilt", 0, "card:new").is_empty(), "fixture Rebuilt card")
	rebuilt = lab.run.cards.keys()[0]
	_check(lab.run.place("ball_mod.bumper_guard", 0, "card:" + rebuilt).is_empty(), "fixture first modification")
	lab.run.cards[rebuilt].mod = ""
	_check(lab.run.place("ball_mod.title_weld", 0, "card:" + rebuilt).is_empty() and lab.run.cards[rebuilt].growth == 2, "fixture Title Weld and two carried modifications")
	print("JAVS1N fixture: sole Rebuilt card with two carried modifications and Title Weld")
	lab._build_equipment()
	lab._new_roll(false)
	await _aim()
	await _mute(true)
	for mode in ["muted", "skipped", "unmuted", "reduced", "effects_off"]:
		capture_mode = mode
		if mode == "reduced": await _reduced()
		if mode == "effects_off": await _effects_off()
		skip_score = mode == "skipped"
		var start: int = lab.motion.abilities.history.size()
		var frame := await _rule_frame([STRIKE, CLEANUP], [0.0, 0.0], mode)
		var events: Array = lab.motion.abilities.history.slice(start).filter(func(e): return e.id in CHECK_IDS)
		for id in CHECK_IDS:
			_check(events.any(func(e): return e.id == id), "native paid event exists: " + mode + " / " + id)
		if mode == "muted":
			_check(events.all(func(e): return not e.audio_played), "native Mute suppresses all six item sounds")
		elif mode == "skipped":
			var skipped: Array = events.filter(func(e): return e.skipped)
			_check(not skipped.is_empty() and skipped.all(func(e): return not e.audio_played), "real scoring Skip suppresses remaining item sounds")
		else:
			for id in CHECK_IDS:
				_check(events.any(func(e): return e.id == id and e.audio_played and not e.skipped), "unmuted native positive control: " + id)
		if mode in ["unmuted", "reduced"]:
			for id in CHECK_IDS:
				_check(paid_captures.has(mode + "_" + id), "paid activation captured: " + mode + " / " + id)
		if mode == "effects_off":
			_check(not lab.motion.abilities.glyph.enabled and lab.motion.abilities.salvage_s1.copy_path.is_empty(), "native effects-off hides glyph and copy link during paid frame")
		await _capture("s1_native_" + mode)
		if mode != "effects_off":
			if frame.match_over:
				await _to_shop("control frames")
				await _leave_shop()
			else:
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

func _reduced() -> void:
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	_check(lab.settings.reduced_motion, "native reduced setting on")

func _effects_off() -> void:
	await _focus_accept(scene.sound_entry)
	await _focus_accept(lab.motion.sound.effects_button)
	await _focus_accept(lab.motion.sound.back_button)
	await _focus_accept(scene.resume)
	_check(not lab.motion.sound.enabled, "native effects setting off")

func _scored() -> Dictionary:
	await _wait_for(func(): return lab.state == "scoring", "score reveal", ROLL_FRAMES)
	if skip_score: await _focus_accept(lab.score_panel)
	for tick in ROLL_FRAMES * 4:
		OS.delay_msec(16) # Dummy mixer progresses on wall time
		var glyph = lab.motion.abilities.glyph
		if capture_mode == "effects_off": _check(not glyph.enabled, "paid glyph remains disabled")
		if capture_mode in ["unmuted", "reduced"] and glyph.style != null and glyph.age < glyph.style.duration and glyph.style.item_id in CHECK_IDS:
			var id: String = glyph.style.item_id
			var key := capture_mode + "_" + id
			var eligible: bool = id != "pin.chain" or glyph.details.get("per", "") == "fallen_neighbours"
			if eligible and not paid_captures.has(key):
				_check(glyph.identity == preload("res://src/presentation/item_assets.gd").slot(id, "icon"), "paid cue uses the actual item icon: " + id)
				_check(glyph.still == (capture_mode == "reduced"), "paid mode follows actual setting: " + id)
				_check(glyph.details.get("amount", 0) > 0, "positive resolver amount: " + id)
				paid_captures[key] = true
				await _capture("s1_paid_" + capture_mode + "_" + id.replace(".", "_"))
		if lab.state == "frame_done": return lab.scored_frames[-1]
		await process_frame
	_check(false, "score reveal finishes")
	return lab.scored_frames[-1]
