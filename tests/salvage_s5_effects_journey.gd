extends "res://tests/salvage_c28_journey.gd"
## JAVS5E (W17-2, AV-S5): the eight Salvage mastery items' effects and sounds in the real
## game, on J03C28's run (--content=salvage_c20). J03C28 turns Reduced Motion on, so
## Miser Moll's paid cues show still; the champion's (Rust) are played with motion.
##   Miser Moll: Alloy Pin, Shared, Mixed Bag, Full Kit and Scrap Pile cue with the
##     resolver's counts; Mended and Rust Proof stay silent.
##   the champion: Mended, Rust Proof and the thrown Rebuild cue too.
## Every cue comes from a scored event; a skipped or muted replay plays no sound.
const Mastery = preload("res://src/presentation/salvage_s5_events.gd")
var paid_captures := {}
var seen := {}

func _win(label: String) -> void:
	var director = lab.motion.abilities
	var start: int = director.history.size()
	await super._win(label)
	var events: Array = director.history.slice(start).filter(func(e): return e.id in Mastery.IDS)
	var ids: Array = []
	for e in events:
		if e.id not in ids: ids.append(e.id)
	print("JAVS5E %s: mastery cues %s" % [label, str(ids)])
	if label == "Miser Moll":
		for id in ["pin.alloy", "pin_mod.shared", "charm.mixed_bag", "charm.full_kit", "charm.scrap_pile"]:
			_check(id in ids, "Miser Moll: %s cues" % id)
		_check("charm.mended" not in ids and "charm.rust_proof" not in ids, "Mended and Rust Proof stay silent without Rust")
		_check("consumable.rebuild" not in ids, "no Rebuild cue before one is thrown")
	if label == "the champion":
		for id in ["charm.mended", "charm.rust_proof", "consumable.rebuild"]:
			_check(id in ids, "the champion: %s cues" % id)
	for e in events:
		seen[e.id] = true
		_check(e.audio_played or e.skipped, "%s plays its sound" % e.id)

func _champion() -> void:
	await _motion_setting(false)
	await super._champion()
	for id in Mastery.IDS: _check(seen.has(id), "%s cued in the run" % id)
	await _replay_controls()

func _scored() -> Dictionary:
	for tick in ROLL_FRAMES * 4:
		# Dummy audio mixes on wall time even when simulation uses fixed fps.
		OS.delay_msec(16)
		if lab.state in ["scoring", "frame_done"]:
			var director = lab.motion.abilities
			var glyph = director.glyph
			if glyph.style != null and glyph.age < glyph.style.duration and glyph.style.item_id in Mastery.IDS:
				var id: String = glyph.style.item_id
				var d: Dictionary = glyph.details
				var reduced: bool = lab.settings.reduced_motion or lab.settings.reduced_flash
				_check(glyph.still == reduced, "%s cue respects Reduced Motion" % id)
				_check(glyph.identity != null, "%s cue shows its icon" % id)
				_check(float(d.get("amount", 0)) > 0, "%s cue is a payment" % id)
				match id:
					"pin.alloy": _check(d.get("per", "") == "materials" and int(d.count) >= 1 and int(d.get("dulled_from", d.amount)) == 5 * int(d.count), "Alloy Pin pays +5 for each material that fell (%d)" % int(d.get("count", 0)))
					"pin_mod.shared": _check(int(d.get("dulled_from", d.amount)) == 8 * int(d.count) and d.positions.size() == int(d.count), "Shared links each modified neighbour it counts (%d)" % int(d.get("count", 0)))
					"charm.mixed_bag": _check(int(d.count) == 4 and int(d.amount) == 8, "Mixed Bag counts four materials (+8)")
					"charm.full_kit": _check(d.get("op", "") == "multiply_mult" and int(d.modified) >= 5, "Full Kit doubles with five modified pins")
					"charm.scrap_pile": _check(int(d.count) == 1 and int(d.amount) == 1, "Scrap Pile counts the one sale")
					"charm.mended": _check(int(d.count) == 5 and int(d.amount) == 15, "Mended counts five working modifications (+15)")
					"charm.rust_proof": _check(d.get("op", "") == "multiply_mult" and "boss_rule.rust" in lab.active_rules(), "Rust Proof doubles under Rust")
					"consumable.rebuild": _check(int(d.count) == 5 and int(d.amount) == 15, "Rebuild counts five modified pins (+15)")
				if id in Mastery.COUNTED:
					_check(director.counted_rack_positions() == d.positions and d.positions.size() == int(d.modified), "%s highlights the counted pins on the rack" % id)
				var key := "s5_" + id.replace(".", "_") + ("_reduced" if reduced else "")
				if not paid_captures.has(key):
					paid_captures[key] = true
					await _capture(key)
		if lab.state == "frame_done":
			return lab.scored_frames[-1]
		await process_frame
	_check(false, "unskipped mastery cues finish")
	return lab.scored_frames[-1]

## The same observed cue, replayed: skipped and muted are silent, unmuted plays.
func _replay_controls() -> void:
	var director = lab.motion.abilities
	var sound = lab.motion.sound
	var observed: Array = director.history.filter(func(e): return e.id == "charm.full_kit" and e.audio_played)
	_check(not observed.is_empty(), "an observed Full Kit cue to replay")
	if observed.is_empty(): return
	var cue: Dictionary = observed[-1]
	var played: int = sound.played
	director.cue(cue.id, cue.event, true, cue.details)
	_check(sound.played == played and not director.history[-1].audio_played, "a skipped mastery cue stays silent")
	OS.delay_msec(500) # let voices and debounce expire, so silence cannot pass by accident
	var muted: bool = sound.muted
	sound.muted = true
	director.cue(cue.id, cue.event, false, cue.details)
	_check(sound.played == played and not director.history[-1].audio_played, "a muted mastery cue stays silent")
	sound.muted = false
	director.cue(cue.id, cue.event, false, cue.details)
	_check(sound.played > played and director.history[-1].audio_played, "the unmuted replay plays")
	sound.muted = muted

func _motion_setting(reduced: bool) -> void:
	if lab.settings.reduced_motion == reduced: return
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	_check(lab.settings.reduced_motion == reduced, "native Reduced Motion setting applies")
