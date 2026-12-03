extends "res://tests/salvage_c25_journey.gd"
## Keep C25 native inputs/independent scoring; add material art evidence.
const MATERIAL_IDS = ["charm.tin_tally", "charm.rubber_band", "charm.cast_iron"]
var captured := {}
func _sale() -> void:
	lab.run.rack[2] = {"item_id":"pin.rubber", "paid":4, "mod":"", "mod_paid":0, "growth":0}
	var bare: Dictionary = lab.run.charms[4].duplicate(true)
	lab.run.charms[4] = {"item_id":"charm.rubber_band", "paid":4, "mod":"", "mod_paid":0, "growth":0}
	print("JAVS3 fixture: Rubber Pin at 2; Rubber Band temporarily replaces Bare Metal within five-Charm cap")
	await super._sale()
	lab.run.charms[4] = bare
	print("JAVS3 fixture: Bare Metal restored before the C25 boss assertions")
func _scored() -> Dictionary:
	for tick in ROLL_FRAMES * 4:
		var glyph = lab.motion.abilities.glyph
		if lab.state in ["scoring","frame_done"] and glyph.style != null and glyph.age < glyph.style.duration and glyph.style.item_id in MATERIAL_IDS:
			var id: String = glyph.style.item_id
			_check(glyph.still == bool(lab.settings.reduced_motion or lab.settings.reduced_flash), "material cue follows reduced settings")
			var per := 15 if id == "charm.rubber_band" else 3 if id == "charm.tin_tally" else 4
			_check(int(glyph.details.amount) == int(glyph.details.count)*per and glyph.details.count > 0, "material cue shows actual positive resolver count/amount")
			if not captured.has(id):
				captured[id] = true
				await _capture("s3_paid_"+id.replace(".","_"))
		if lab.state == "frame_done": return lab.scored_frames[-1]
		await process_frame
	_check(false,"material scoring reveal finishes")
	return lab.scored_frames[-1]
func _champion_charms() -> void:
	await super._champion_charms()
	for id in MATERIAL_IDS:
		_check(captured.has(id), "native paid material cue captured: "+id)
		_check(preload("res://src/presentation/item_assets.gd").slot(id,"sound") is AudioStream, "material sound resolves: "+id)
