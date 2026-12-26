extends "res://tests/nature_c52_journey.gd"
## JAVNA3B (W21-18, AV-NA3): DC-NA2's sixteen items' effects and sounds in the real game, on
## J03C52's run (--content=nature_c52): the Homing Ball flies back to the hand, the Acorn
## Ball cues its thrown mass, Beeswax the pin it frees, the Moss Wrap the thorns it goes
## through, and each modification's mark is on its pin or ball. The opener plays in motion;
## from the shop on, Reduced Motion.
const EXPECTED := ["ball.acorn", "ball.homing", "pin.honeycomb", "pin.orchard", "pin.clover", "ball_mod.moss_wrap", "ball_mod.beeswax", "ball_mod.harvest_edge", "pin_mod.graft", "pin_mod.honey_jar", "pin_mod.ivy",
	"charm.almanac", "charm.busy_bees", "charm.food_chain", "charm.second_crop", "charm.late_bloomer"]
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

func _pool_fixture() -> void:
	await super()
	await Fx.motion_setting(self, false)

func _graft_shop() -> void:
	await Fx.motion_setting(self, true)
	await super()

func _crop_on_moss() -> void:
	await super()
	Fx.cued(self, "JAVNA3B", EXPECTED)
