extends "res://tests/spectral_c39_journey.gd"
## JAVSP3D (W19-10, AV-SP3): DC-SP4's nine mastery items' effects and sounds in the real game, on
## J03C39's run (--content=spectral_c34). J03C39 turns Reduced Motion on, so the
## first matches' cues show still; its last step is played with motion. Every scored
## cue is checked by tests/spectral_effects.gd against the resolver's event.
const EXPECTED := ["pin.echo", "charm.choir", "charm.bell_tower", "ball_mod.second_echo", "charm.vow_of_silence", "charm.stillness", "ball.ghost", "charm.ember", "charm.wick"]
const Fx = preload("res://tests/spectral_effects.gd")
var fx_seen := {}
var fx_ids := {}
var lane_cues: Array = []

## slice_journey's wait, which also captures each lane cue's first sighting.
func _wait_for(predicate: Callable, label: String, frames: int = 240) -> bool:
	for i in frames:
		if predicate.call():
			return true
		if lab != null and lab.state == "rolling":
			for marker in lab.motion.abilities.world_glyphs:
				if marker.style == null or marker.age > marker.style.duration: continue
				var id: String = marker.style.item_id
				if id in lane_cues and not fx_seen.has(id + "_lane"):
					fx_seen[id + "_lane"] = true
					await _capture("sp3_" + id.replace(".", "_") + "_lane")
		await process_frame
	if predicate.call():
		return true
	_check(false, "Timeout: " + label)
	return false

## The lane's cues (ball.ghost) are captured while the ball rolls (the wait below).
func _run() -> void:
	lane_cues = ["ball.ghost"]
	await super._run()

func _scored() -> Dictionary:
	for tick in ROLL_FRAMES * 4:
		# Dummy audio mixes on wall time even when simulation uses fixed fps.
		OS.delay_msec(16)
		if lab.state in ["scoring", "frame_done"]:
			var key: String = Fx.inspect(self, fx_seen)
			if not key.is_empty(): await _capture(key)
		if lab.state == "frame_done":
			for id in Fx.sounded(self): fx_ids[id] = true
			return lab.scored_frames[-1]
		await process_frame
	_check(false, "unskipped Spectral cues finish")
	return lab.scored_frames[-1]

func _motion_setting(reduced: bool) -> void:
	if lab.settings.reduced_motion == reduced: return
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	_check(lab.settings.reduced_motion == reduced, "native Reduced Motion setting applies")

## The run's cues: each expected item cued, with its sound.
func _cued(name: String) -> void:
	for id in Fx.sounded(self): fx_ids[id] = true
	print("%s cued: %s" % [name, str(fx_ids.keys())])
	for id in EXPECTED: _check(fx_ids.has(id), "%s cued in the run" % id)

func _fading_wick() -> void:
	await _motion_setting(false)
	await super._fading_wick()
	_cued("JAVSP3D")
