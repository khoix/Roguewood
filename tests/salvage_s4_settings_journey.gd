extends "res://tests/salvage_c26_journey.gd"
## Same C26 repair oracle, with real settings and native saved-run Continue.
const IDS = ["pin.patched","pin_mod.patch"]
var mode := "normal"
var configured := false
var quiet := false
var captured := {}
var quick_seen := false
func _run() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--repair-mode="): mode = arg.trim_prefix("--repair-mode=")
	print("JAVS4 settings mode: "+mode)
	await super._run()
func _configure() -> void:
	root.size = Vector2i(1280,720) if mode == "reduced" else PORTRAIT
	for i in 8: await process_frame
	await _focus_accept(scene.sound_entry)
	if lab.motion.sound.muted != (mode == "muted"): await _focus_accept(lab.motion.sound.mute_button)
	if lab.motion.sound.enabled != (mode != "effects_off"): await _focus_accept(lab.motion.sound.effects_button)
	await _focus_accept(lab.motion.sound.back_button); await _focus_accept(scene.resume)
	await _focus_accept(scene.options)
	if lab.settings.reduced_motion != (mode == "reduced"): await _focus_accept(lab.settings_panel.reduced_motion)
	if lab.settings.reduced_flash != (mode == "flash"): await _focus_accept(lab.settings_panel.reduced_flash)
	await _focus_accept(lab.settings_panel.close); await _focus_accept(scene.resume)
	configured = true
	_check(lab.motion.sound.muted == (mode == "muted") and lab.motion.sound.enabled == (mode != "effects_off"),"native sound settings")
	_check(lab.settings.reduced_motion == (mode == "reduced") and lab.settings.reduced_flash == (mode == "flash"),"native motion settings")
func _rule_frame(shots: Array, spins: Array, label: String) -> Dictionary:
	if not configured:
		await _configure()
		_check(not lab.motion.abilities.salvage_s4.quick_status.visible,"no Quick Fix status before use")
		_check(lab.motion.abilities.salvage_s4.states.is_empty(),"no Rust protection marks without Rust")
		await _close_views()
		var start: int = lab.motion.abilities.history.size()
		quiet = true
		await super._rule_frame([GUTTER,GUTTER],[0.0,0.0],"repair quiet gutter")
		quiet = false
		_check(not lab.motion.abilities.history.slice(start).any(func(e): return e.id in IDS),"standing repair pieces emit no paid effect/audio")
		await _capture("s4_settings_quiet")
		await _focus_accept(lab.next_rack)
	if lab.match_mended and not quick_seen:
		quick_seen = true
		var tactical = lab.motion.tacticals
		_check(tactical.played.has("consumable.quick_fix") and tactical.audio_events[-1] == (mode != "muted"),"native Quick Fix sound follows mute")
		_check(tactical.glyph.style.item_id == "consumable.quick_fix" and tactical.glyph.still == (mode in ["reduced","flash"]),"Quick Fix motion setting")
		_check(tactical.glyph.enabled == (mode != "effects_off"),"Quick Fix effects toggle")
		_check(lab.motion.abilities.salvage_s4.quick_status.visible == (mode != "effects_off"),"Quick Fix status effects toggle")
		await _capture("s4_settings_quick_fix")
		if mode == "normal":
			await _focus_accept(scene.back)
			await _wait_for(func(): return scene.screen == "menu", "saved run in Clubhouse")
			await _focus_accept(scene.continue_button)
			await _wait_for(func(): return scene.lab != null and scene.lab.state == "aim", "Continue restores aim")
			lab = scene.lab
			for i in 8: await process_frame
			_check(lab.match_mended and lab.motion.abilities.salvage_s4.quick_status.visible,"Continue restores Quick Fix status")
			_check(lab.motion.tacticals.played.is_empty() and lab.motion.tacticals.audio_events.is_empty(),"restored state replays no Quick Fix sound")
			await _capture("s4_settings_restored")
	var start: int = lab.motion.abilities.history.size()
	var result := await super._rule_frame(shots,spins,label)
	var events: Array = lab.motion.abilities.history.slice(start).filter(func(e): return e.id in IDS)
	if mode == "muted": _check(events.all(func(e): return not e.audio_played),"Mute suppresses scoring sounds")
	elif mode == "skipped":
		var skipped: Array = events.filter(func(e): return e.skipped)
		_check(not skipped.is_empty() and skipped.all(func(e): return not e.audio_played),"Skip suppresses skipped repair sounds")
	else:
		for id in IDS: _check(events.any(func(e): return e.id == id and e.audio_played),"paid sound dispatch: "+id)
	return result
func _scored() -> Dictionary:
	await _wait_for(func(): return lab.state == "scoring", "scoring", ROLL_FRAMES)
	if not configured or mode == "skipped": await _focus_accept(lab.score_panel)
	for tick in ROLL_FRAMES * 4:
		OS.delay_msec(8)
		var glyph = lab.motion.abilities.glyph
		if configured and not quiet and glyph.style != null and glyph.age < glyph.style.duration and glyph.style.item_id in IDS:
			_check(glyph.enabled == (mode != "effects_off"),"scoring glyph effects toggle")
			_check(glyph.still == (mode in ["reduced","flash"]),"scoring glyph motion setting")
			var id: String = glyph.style.item_id
			if mode != "skipped" and not captured.has(id):
				captured[id] = true
				await _capture("s4_settings_paid_"+id.replace(".","_"))
		if lab.state == "frame_done": return lab.scored_frames[-1]
		await process_frame
	_check(false,"score finishes")
	return lab.scored_frames[-1]
func _close_views() -> void:
	if mode != "normal": return
	var transform: Transform3D = lab._camera.transform
	var assist_visible: bool = lab.assist_panel.visible
	lab.assist_panel.hide(); lab.set_process(false)
	for position in [1,6]:
		var pin = lab.lane.pins[position]
		var mass: float = pin.mass
		var shapes: Array = pin.find_children("*","CollisionShape3D",false,false)
		var focus: Vector3 = pin.global_position+Vector3(0,.16,0)
		lab._camera.position = focus+Vector3(.18,.13,.52)
		lab._camera.look_at(focus)
		await _capture("s4_settings_detail_%d" % position)
		_check(pin.mass == mass and pin.find_children("*","CollisionShape3D",false,false) == shapes,"close view changes no physics")
	lab._camera.transform = transform; lab.set_process(true); lab.assist_panel.visible = assist_visible
func _champion() -> void:
	await super._champion()
	_check(quick_seen,"native Quick Fix was exercised")
	_check(not lab.motion.abilities.salvage_s4.quick_status.visible,"status hidden after completed match")
	if mode != "skipped":
		for id in IDS: _check(captured.has(id),"mode paid capture: "+id)
	await _capture("s4_settings_finished")
