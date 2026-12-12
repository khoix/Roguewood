extends "res://tests/spectral_c37_journey.gd"
## JAVSP3B (W19-10, AV-SP3): DC-SP2's seven items' effects and sounds in the real game, on
## J03C37's run (--content=spectral_c34). J03C37 turns Reduced Motion on, so the
## first matches' cues show still; its last step is played with motion. Every scored
## cue is checked by tests/spectral_effects.gd against the resolver's event. Last
## Rites never pays in J03C37's run: spectral_events_test projects it.
const EXPECTED := ["ball.wraith", "ball_mod.phase_coat", "charm.haunting", "charm.reflection", "charm.second_sight", "charm.vigil"]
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

## The lane's cues (ball_mod.phase_coat) are captured while the ball rolls (the wait below).
func _run() -> void:
	lane_cues = ["ball_mod.phase_coat"]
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

func _fading_vigil() -> void:
	await _motion_setting(false)
	await super._fading_vigil()
	_cued("JAVSP3B")
