extends "res://tests/spectral_c40_journey.gd"
## JAVSP3E (W19-10, AV-SP3): W19-9a's four items' effects and sounds in the real game,
## on J03C40's run (--content=spectral_c34). The Ouija Ball cues where its hook takes,
## only while it works (not in the middle of the row, not frozen); Apparition where
## the ball floats on; Clairvoyance at every shop that shows its vision; Wake the Dead when the Risen shelf offers what was sold. J03C40 turns
## Reduced Motion on; the Hush and the Widow are played with motion.
const EXPECTED := ["charm.ouija_ball", "consumable.apparition", "shop_upgrade.clairvoyance", "shop_upgrade.wake_the_dead"]
var ouija_cues := 0
var vision_cues := 0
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

## The lane's cues (charm.ouija_ball, consumable.apparition) are captured while the ball rolls (the wait below).
func _run() -> void:
	lane_cues = ["charm.ouija_ball", "consumable.apparition"]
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


func _ouija_opener() -> void:
	await super._ouija_opener()
	var hooks: Array = Fx.rolled(self, OUIJA)
	ouija_cues = hooks.size()
	_check(ouija_cues >= 1 and hooks.all(func(e): return e.event == "ouija" and e.details.caption == "HOOKS"), "the Ouija Ball cues where its hook takes (%d rolls)" % ouija_cues)

func _ouija_aside() -> void:
	await super._ouija_aside()
	_check(Fx.rolled(self, OUIJA).size() == ouija_cues, "in the middle of the row the Ouija Ball never cues")

func _apparition() -> void:
	await _motion_setting(false)
	await super._apparition()
	var floats: Array = Fx.rolled(self, "consumable.apparition")
	_check(floats.size() == 1 and floats[0].event == "float" and floats[0].details.caption == "FLOATS" and floats[0].details.condition == Lane.MIRROR,
		"Apparition cues once, on the Mirror Line, where the ball floats on (%s)" % str(floats))
	_check(floats.size() == 1 and floats[0].audio_played, "Apparition's cue plays its sound")

func _frozen() -> void:
	await super._frozen()
	var widow: int = lab.history.size() - 1 # the Widow's one roll, a strike
	_check(not Fx.rolled(self, OUIJA).any(func(e): return int(e.details.roll) == widow), "frozen, the Ouija Ball does not cue on the Widow's roll")
	_cued("JAVSP3E")
	var shop = lab.motion.abilities.spectral_shop
	_check(vision_cues >= 5, "Clairvoyance cued at %d shops" % vision_cues)
	_check(shop.history.all(func(h): return h.audio), "every shop cue played its sound")

## Every shop: Clairvoyance's cue, once a visit, beside the vision line it announces.
func _leave_shop() -> void:
	var shop = lab.motion.abilities.spectral_shop
	var visit: int = lab.shop.visit
	await _wait_for(func(): return shop.history.any(func(h): return h.id == "shop_upgrade.clairvoyance" and int(h.details.visit) == visit), "shop visit %d: Clairvoyance cues" % visit, 240)
	var seen: Array = shop.history.filter(func(h): return h.id == "shop_upgrade.clairvoyance" and int(h.details.visit) == visit)
	_check(seen.size() == 1 and seen[0].audio and seen[0].text == "Clairvoyance · you see what the reroll would bring before you pay" and lab.shop_panel.vision.visible and int(seen[0].details.count) >= 1,
		"shop visit %d: one Clairvoyance cue, the vision's words, with its sound (%s)" % [visit, str(seen)])
	if seen.size() == 1:
		vision_cues += 1
		if visit == 1: await _capture("sp3_shop_upgrade_clairvoyance")
	await super._leave_shop()

## After the reroll, Wake the Dead's cue names Flat Bonus on the Risen shelf at half price.
func _wake() -> void:
	await super._wake()
	var shop = lab.motion.abilities.spectral_shop
	await _wait_for(func(): return shop.history.any(func(h): return h.id == "shop_upgrade.wake_the_dead"), "Wake the Dead cues", 240)
	var woke: Array = shop.history.filter(func(h): return h.id == "shop_upgrade.wake_the_dead")
	var half := ceili(int(lab.run.item(FLAT).purchase_price) / 2.0)
	_check(woke.size() == 1 and woke[0].details.item == FLAT and int(woke[0].details.reroll) == 1 and int(woke[0].details.price) == half and woke[0].audio
		and woke[0].text == "Wake the Dead · Flat Bonus rises at half price: $%d" % half, "Wake the Dead's cue names Flat Bonus rising at $%d, with its sound (%s)" % [half, str(woke)])
	if not woke.is_empty(): await _capture("sp3_shop_upgrade_wake_the_dead")
