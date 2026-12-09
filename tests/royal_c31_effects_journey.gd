extends "res://tests/royal_c31_journey.gd"
## JAVR4B (W18-8, AV-R4): DC-R2's seven items' effects and sounds in the real game, on J03C31's
## run (--content=royal_c29). J03C31 turns Reduced Motion on, so the first matches'
## cues show still; the champion's are played with motion. Every cue comes from a
## scored event, checked by tests/royal_effects.gd against the resolver's count.
## A skipped or muted replay of an observed cue plays no sound; the unmuted one does.
const Fx = preload("res://tests/royal_effects.gd")
const EXPECTED := ["pin.marble", "pin.coffer", "ball.scepter", "pin_mod.spearhead", "charm.precedence", "charm.heirloom", "charm.coronation"]
var fx_seen := {}
var fx_ids := {}

func _scored() -> Dictionary:
	var director = lab.motion.abilities
	var start: int = director.history.size()
	for tick in ROLL_FRAMES * 4:
		# Dummy audio mixes on wall time even when simulation uses fixed fps.
		OS.delay_msec(16)
		if lab.state in ["scoring", "frame_done"]:
			var key: String = Fx.inspect(self, fx_seen)
			if not key.is_empty(): await _capture(key)
		if lab.state == "frame_done":
			for id in Fx.sounded(self, start): fx_ids[id] = true
			return lab.scored_frames[-1]
		await process_frame
	_check(false, "unskipped Royal cues finish")
	return lab.scored_frames[-1]

func _champion_pool() -> void:
	await _motion_setting(false)
	await super._champion_pool()
	print("JAVR4B cued: %s" % str(fx_ids.keys()))
	for id in EXPECTED: _check(fx_ids.has(id), "%s cued in the run" % id)
	await _replay_controls()

func _motion_setting(reduced: bool) -> void:
	if lab.settings.reduced_motion == reduced: return
	await _focus_accept(scene.options)
	await _focus_accept(lab.settings_panel.reduced_motion)
	await _focus_accept(lab.settings_panel.close)
	await _focus_accept(scene.resume)
	_check(lab.settings.reduced_motion == reduced, "native Reduced Motion setting applies")

## The same observed cue, replayed: skipped and muted are silent, unmuted plays.
func _replay_controls() -> void:
	var director = lab.motion.abilities
	var sound = lab.motion.sound
	var observed: Array = director.history.filter(func(e): return e.id == "charm.coronation" and e.audio_played)
	_check(not observed.is_empty(), "an observed Coronation cue to replay")
	if observed.is_empty(): return
	var cue: Dictionary = observed[-1]
	var played: int = sound.played
	director.cue(cue.id, cue.event, true, cue.details)
	_check(sound.played == played and not director.history[-1].audio_played, "a skipped Royal cue stays silent")
	OS.delay_msec(500) # let voices and debounce expire, so silence cannot pass by accident
	var muted: bool = sound.muted
	sound.muted = true
	director.cue(cue.id, cue.event, false, cue.details)
	_check(sound.played == played and not director.history[-1].audio_played, "a muted Royal cue stays silent")
	sound.muted = false
	director.cue(cue.id, cue.event, false, cue.details)
	_check(sound.played > played and director.history[-1].audio_played, "the unmuted replay plays")
	sound.muted = muted
