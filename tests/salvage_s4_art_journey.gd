extends "res://tests/salvage_c26_journey.gd"
## Keep C26's actual repair inputs and independent bank oracle.
const REPAIRS = ["pin.patched", "pin_mod.patch"]
var captured := {}
func _rule_frame(shots: Array, spins: Array, label: String) -> Dictionary:
	for i in 4: await process_frame
	var pin = lab.lane.pins[1]
	var patch = lab.lane.pins[6].get_node_or_null("ModificationOverlay")
	if pin.get_meta("art_item_id", "") == "pin.patched" and patch != null:
		_check(patch.item_id == "pin_mod.patch" and patch.metals.size() == 17, "stitched Patch overlay is dressed on its real host")
		_check(patch.active, "Patch stays active, including under Rust")
		if not captured.has("in_play"):
			captured.in_play = true
			await _capture("s4_in_play")
	if lab.match_mended and not captured.has("quick_fix"):
		var tactical = lab.motion.tacticals
		_check(tactical.played.has("consumable.quick_fix") and tactical.audio_events[-1], "confirmed Quick Fix dispatches its sound")
		_check(tactical.glyph.style.item_id == "consumable.quick_fix" and tactical.glyph.still, "native Quick Fix reduced cue")
		var status = lab.motion.abilities.salvage_s4.quick_status
		_check(status.visible and status.get_parent() == lab.card_hand.status_row, "Quick Fix status uses the hand status row")
		captured.quick_fix = true
		await _capture("s4_quick_fix")
	if "boss_rule.rust" in lab.active_rules() and not captured.has("rust_map"):
		var art = lab.motion.abilities.salvage_s4
		_check(art.states.get(1,false) and art.states.get(6,false) and art.states.get(10,false) and not art.states.get(4,true), "map shows protected 1/6/10, suppressed 4")
		_check(art.links.has([6,10]), "Patch thread reaches its mended neighbour")
		for portrait in [true,false]:
			root.size = PORTRAIT if portrait else Vector2i(1280,720)
			for i in 8: await process_frame
			await _tap(lab.card_hand.pins_button)
			for i in 4: await process_frame
			_check(lab.pins_view.visible,"native Rust map opens after resize")
			await _tap(lab.pins_view.tile("Pin_1"))
			_check(lab.pins_view.visible,"Rust map stays open on pin selection")
			await _capture("s4_rust_map_"+("portrait" if portrait else "landscape"))
			await _tap(lab.pins_view.close_button)
		root.size = PORTRAIT
		captured.rust_map = true
	var result := await super._rule_frame(shots,spins,label)
	return result
func _scored() -> Dictionary:
	for tick in ROLL_FRAMES * 4:
		OS.delay_msec(8)
		var glyph = lab.motion.abilities.glyph
		if lab.state in ["scoring","frame_done"] and glyph.style != null and glyph.age < glyph.style.duration and glyph.style.item_id in REPAIRS:
			var id: String = glyph.style.item_id
			_check(glyph.details.amount > 0 and glyph.details.position in [1,6], "confirmed positive repair value and rack position")
			_check(glyph.still == bool(lab.settings.reduced_motion or lab.settings.reduced_flash), "repair cue follows accessibility setting")
			if not captured.has(id):
				captured[id] = true
				await _capture("s4_paid_"+id.replace(".","_"))
		if lab.state == "frame_done": return lab.scored_frames[-1]
		await process_frame
	_check(false,"repair score reveal finishes")
	return lab.scored_frames[-1]
func _champion() -> void:
	await super._champion()
	for id in REPAIRS:
		_check(captured.has(id),"paid repair capture: "+id)
		_check(lab.motion.abilities.history.any(func(e): return e.id == id and e.audio_played), "native repair sound: "+id)
	for key in ["quick_fix","in_play","rust_map"]: _check(captured.has(key),"native capture: "+key)
