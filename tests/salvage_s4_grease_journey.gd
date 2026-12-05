extends "res://tests/salvage_c27_journey.gd"
## Native C27 heavy throw and independent bank oracle, including quiet re-arming.
const ID = "consumable.elbow_grease"
var mode := "normal"
var captured := false
func _run() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--grease-mode="): mode = arg.trim_prefix("--grease-mode=")
	print("JAVS4 grease mode: "+mode)
	await super._run()
func _deal(item_id: String) -> String:
	var uid := await super._deal(item_id)
	if item_id != ID: return uid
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
	var art = lab.motion.abilities.salvage_grease
	_check(art.history.is_empty() and art.trail.is_empty(),"ordinary throws emit no Grease art/audio")
	var before: String = JSON.stringify(lab.run.to_dict())
	await _tap(lab.card_hand.button_for(uid))
	for i in 3: await process_frame
	_check(art.armed_icon.get_parent() == lab.card_hand.status_row and art.armed_icon.visible == (mode != "effects_off"),"armed icon follows effects in status row")
	await _capture("grease_armed")
	await _tap(lab.card_hand.button_for(uid))
	for i in 3: await process_frame
	_check(lab.armed_tactical.is_empty() and not art.armed_icon.visible and art.history.is_empty() and JSON.stringify(lab.run.to_dict()) == before,"disarm is quiet and keeps card/run")
	await _capture("grease_quiet")
	return uid
func _throw(shot: Array, spin: float = 0.0, set_spin: bool = true) -> Dictionary:
	await _aim()
	var panel: Control = lab.assist_panel
	await _slide(panel.position_slider,shot[0]); await _slide(panel.aim_slider,shot[1]); await _slide(panel.power_slider,shot[2])
	if set_spin: await _slide(panel.spin_slider,spin)
	var count: int = lab.history.size()
	var grease: bool = not lab.armed_tactical.is_empty() and lab._item_of(lab.armed_tactical) == ID
	await _focus_accept(panel.throw_button)
	_check(lab.state == "rolling","native Throw commits")
	if grease:
		var art = lab.motion.abilities.salvage_grease
		for i in 30: await process_frame
		_check(art.history.size() == 1 and art.history[0].audio == (mode != "muted"),"one committed Grease sound, follows mute")
		_check(art.glyph.is_visible_in_tree() == (mode != "effects_off"),"committed cue visible outside hidden hand")
		_check(art.glyph.still == (mode in ["reduced","flash"]) and art.glyph.enabled == (mode != "effects_off"),"static/effects settings")
		_check((art.trail.size() > 2) == (mode not in ["reduced","flash","effects_off"]),"bounded heavy trail only in full effects")
		_check(art.trail.size() <= 64 and not art.armed_icon.visible,"trail bounded, armed icon clears")
		await _capture("grease_roll")
		captured = true
	await _wait_for(func(): return lab.history.size() == count+1,"roll settles",ROLL_FRAMES)
	return lab.history[-1]
func _grease() -> void:
	await super._grease()
	var art = lab.motion.abilities.salvage_grease
	_check(captured and art.history.size() == 1 and art.trail.is_empty(),"spent card produces one cue; trail clears and Skip replays nothing")
	if mode != "normal": return
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu","saved Clubhouse")
	await _focus_accept(scene.continue_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state in ["aim","frame_done"],"Continue")
	lab = scene.lab
	for i in 8: await process_frame
	_check(lab.motion.abilities.salvage_grease.history.is_empty() and lab.motion.abilities.salvage_grease.trail.is_empty(),"Continue replays no spent Grease cue/audio")
	await _capture("grease_restored")
