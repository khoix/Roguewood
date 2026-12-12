extends "res://tests/spectral_c36_journey.gd"
## JAVSP3A (W19-10, AV-SP3): DC-SP1's six items' effects and sounds in the real game, on
## J03C36's run (--content=spectral_c34). J03C36 turns Reduced Motion on, so the
## first matches' cues show still; its last step is played with motion. Every scored
## cue is checked by tests/spectral_effects.gd against the resolver's event.
const EXPECTED := ["ball.revenant", "pin.frost", "pin.phantom", "charm.requiem", "ball.spectre", "pin.bell"]
const Fx = preload("res://tests/spectral_effects.gd")
var fx_seen := {}
var fx_ids := {}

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

func _hushed() -> void:
	await _motion_setting(false)
	await super._hushed()
	_cued("JAVSP3A")
