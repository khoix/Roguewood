extends "res://tests/nature_c53_journey.gd"
## JAVNA3C (W21-18, AV-NA3): DC-NA3's four cards and the Greenhouse in the real game, on
## J03C53's run (--content=nature_c53): each instant card cues as it is played, a replanted
## pin rises, the Smoker's drift covers the pins honey held, the vine cues the pin it pulls,
## and the Greenhouse the offer under glass and what waiting saved. The first frame plays
## in motion; from the second on, Reduced Motion.
const EXPECTED := ["consumable.smoker", "consumable.tanglevine", "shop_upgrade.greenhouse"]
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

## Each instant card cues as it is played, with its sound, clear of the notices.
var played := {}
func _look() -> void:
	if lab == null or not is_instance_valid(lab) or lab.motion == null or lab.motion.tacticals.played.is_empty(): return
	var art = lab.motion.tacticals
	var id: String = art.played[-1]
	if played.has(id) or not art.is_visible_in_tree() or art.glyph.style == null or art.glyph.age < 0.1: return
	played[id] = Fx.Glyph.caption(art.glyph.details)
	_check(art.glyph.style.item_id == id and art.audio_events[-1] and art.glyph.still == Fx._still(self), "%s cues as it is played, with its sound" % id)
	var box: Rect2 = art.glyph.get_global_rect()
	_check(root.get_visible_rect().encloses(box) and not (lab.toasts.is_visible_in_tree() and lab.toasts.get_global_rect().intersects(box)), "%s's cue is on the screen, clear of the notices (%s, %s)" % [id, str(box), str(lab.toasts.get_global_rect())])
	_capture("na3_%s_played" % id.replace(".", "_"))

func _leap_and_smoke() -> void:
	process_frame.connect(_look)
	await Fx.motion_setting(self, false)
	await super()

func _smoke_the_trap() -> void:
	await super()
	Fx.cued(self, "JAVNA3C", EXPECTED)
	_check(played == {"consumable.leap_year": "SUMMER", "consumable.tanglevine": "7 TO 10", "consumable.replant": "PIN 10"}, "the three instant cards each cue with what they did (%s)" % str(played))
