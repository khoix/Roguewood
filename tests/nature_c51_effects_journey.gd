extends "res://tests/nature_c51_journey.gd"
## JAVNA3A (W21-18, AV-NA3): DC-NA1's six items' effects and sounds in the real game, on
## J03C51's run (--content=nature_c51): the Hive Ball's bees fly to the pins it left, the
## pins that grew back rise, and the Goose Pin walks on, each once and none again after the
## save is read back. The opener plays in motion; from the shop on, Reduced Motion.
const EXPECTED := ["ball.hive", "ball.heartwood", "pin.goose", "pin.mushroom", "charm.winter_store", "charm.wildwood"]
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

func _earned_fixture() -> void:
	await super()
	await Fx.motion_setting(self, false)

func _hive_spring() -> void:
	await super()
	var cues: Array = lab.motion.abilities.nature_items.history.map(func(e): return [e.id, e.event])
	_check(cues == [["ball.hive", "honey"], ["pin.mushroom", "regrown"], ["charm.wildwood", "regrown"]], "between the rolls the bees, the Mushrooms and Wildwood's pin are each cued once, not again from the save (%s)" % str(cues))

func _shop_and_feature() -> void:
	await Fx.motion_setting(self, true)
	await super()

func _goose_and_wren() -> void:
	await super()
	Fx.cued(self, "JAVNA3A", EXPECTED)
