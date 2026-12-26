extends "res://tests/nature_c54_journey.gd"
## JAVNA3D (W21-18, AV-NA3): DC-NA4's four mastery items' effects and sounds in the real
## game, on J03C54's run (--content=nature_c54): the Cicada Pin counts its falls in silence
## and sings on the fourth, the Evergreen cues its Orchard Pin's Autumn in the other
## seasons, the Queen Bee what she kept as a frame begins and as it pays, and Compost what
## it gathers and pays. The first frame plays in motion; from the second on, Reduced Motion.
const EXPECTED := ["pin.cicada", "pin_mod.evergreen", "charm.queen_bee", "charm.compost"]
const Fx = preload("res://tests/nature_effects.gd")
var fx := {"seen": {}, "ids": {}, "costs": {}, "rolls": 0}

## slice_journey's wait, which also captures each lane cue's first sighting.
func _wait_for(predicate: Callable, label: String, frames: int = 240) -> bool:
	for i in frames:
		if predicate.call(): return true
		if lab != null and lab.state in ["aim", "rolling"]: await Fx.lane(self)
		await process_frame
	if predicate.call(): return true
	_check(false, "Timeout: " + label)
	return false

func _scored() -> Dictionary:
	return await Fx.scored(self, ROLL_FRAMES * 4)

## Waits for the aim; the first time for each roll, long enough to see what came before it.
var watched := -1
func _aim() -> void:
	await super()
	if watched != lab.history.size(): await _watch()

func _watch() -> void:
	watched = lab.history.size()
	for i in 75:
		await Fx.lane(self)
		await process_frame

func _spring_honey() -> void:
	await Fx.motion_setting(self, false)
	await super()

func _goals_met() -> void:
	await super()
	Fx.cued(self, "JAVNA3D", EXPECTED, ["pin.cicada"])
