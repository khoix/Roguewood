extends "res://tests/salvage_c27_journey.gd"
## C27's native transfer and bank oracle, with cancellation, modes and Continue.
const ID = "consumable.strip_and_refit"
var mode := "normal"
var captured := false
func _run() -> void:
	for arg in OS.get_cmdline_args():
		if arg.begins_with("--refit-mode="): mode = arg.trim_prefix("--refit-mode=")
	print("JAVS4 refit mode: "+mode)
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
	var before: String = JSON.stringify(lab.run.to_dict())
	await _tap(lab.card_hand.button_for(uid))
	await _tap(lab.pins_view.tile("Pin_8"))
	await _tap(lab.pins_view.choose_button)
	await _tap(lab.pins_view.close_button) # PIN-PICK: Cancel on the second question
	_check(lab.state == "aim" and JSON.stringify(lab.run.to_dict()) == before,"cancel second pick preserves run/card")
	_check(lab.motion.tacticals.played.is_empty() and lab.motion.tacticals.audio_events.is_empty(),"cancel emits no art/sound")
	await _capture("refit_cancel")
	return uid
func _tap(button: Control) -> void:
	await super._tap(button)
	if lab == null or captured or not lab.motion.tacticals.played.has(ID): return
	for i in 2: await process_frame
	var art = lab.motion.tacticals
	_check(art.refit_glyph.get_parent() == lab.card_hand.status_row,"transfer cue uses the hand status row")
	_check(art.refit_glyph.style.item_id == ID and art.refit_glyph.details.position == 8 and art.refit_glyph.details.to == 1,"cue carries actual transfer endpoints")
	_check(art.refit_glyph.still == (mode in ["reduced","flash"]),"motion setting respected")
	_check(art.refit_glyph.enabled == (mode != "effects_off"),"effects setting respected")
	_check(art.audio_events[-1] == (mode != "muted"),"transfer sound follows mute")
	_check(lab.run.rack[1].mod == "pin_mod.brass_cap" and lab.run.rack[8].mod == "","art follows successful move")
	captured = true
	await _capture("refit_transfer")
func _refit() -> void:
	await super._refit()
	_check(captured and lab.motion.tacticals.played.count(ID) == 1,"one cue for one successful transfer; scoring Skip does not replay it")
	if mode != "normal": return
	await _focus_accept(scene.back)
	await _wait_for(func(): return scene.screen == "menu","Clubhouse after save")
	await _focus_accept(scene.continue_button)
	await _wait_for(func(): return scene.lab != null and scene.lab.state in ["aim","frame_done"],"Continue restores the run")
	lab = scene.lab
	for i in 8: await process_frame
	_check(lab.run.rack[1].mod == "pin_mod.brass_cap" and lab.run.rack[8].mod == "","Continue preserves transfer")
	_check(lab.motion.tacticals.played.is_empty() and lab.motion.tacticals.audio_events.is_empty(),"Continue replays no transfer cue/sound")
	await _capture("refit_restored")
