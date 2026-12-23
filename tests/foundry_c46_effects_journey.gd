extends "res://tests/foundry_c46_journey.gd"
## JAVFO3C (W20-16, AV-FO3): DC-FO3's six items' effects and sounds in the real game, on
## J03C46's run (--content=foundry_c46): each instant card cues as it is played, the Powder
## Keg again where its pin bursts and the Hard Hat on the score; the Smelter and the
## Pattern Shop cue in the shop when they act, once, and not at the shop that did nothing.
## The opener shows Reduced Motion; from the feature on, motion.
const EXPECTED := ["consumable.powder_keg", "consumable.hard_hat", "shop_upgrade.smelter", "shop_upgrade.pattern_shop"]
const Fx = preload("res://tests/foundry_effects.gd")
var fx := {"seen": {}, "ids": {}, "costs": {}, "rolls": 0}

## slice_journey's wait, which also captures each lane cue's first sighting.
func _wait_for(predicate: Callable, label: String, frames: int = 240) -> bool:
	for i in frames:
		if predicate.call(): return true
		if lab != null and lab.state == "rolling": await Fx.lane(self)
		await process_frame
	if predicate.call(): return true
	_check(false, "Timeout: " + label)
	return false

func _scored() -> Dictionary:
	return await Fx.scored(self, ROLL_FRAMES * 4)

## Each instant card cues on the hand as it is played, with its sound.
func _confirm_tactic(uid: String, words: String, button: String, capture: String = "") -> void:
	var id: String = lab.run.cards[uid].item_id if lab.run.cards.has(uid) else ""
	await super._confirm_tactic(uid, words, button, capture)
	_played(id if not id.is_empty() else lab.motion.tacticals.played[-1])
	if lab.motion.tacticals.played[-1] == "consumable.hard_hat":
		var standing: Array = lab.frame_reports[-1].knockdown_log.standing
		_check(standing.size() > 0 and lab.motion.abilities.foundry_lane.hats().map(func(p): return int(p)) == standing.map(func(p): return int(p)), "each standing pin wears a hard hat from the card's play (%s of %s)" % [str(lab.motion.abilities.foundry_lane.hats()), str(standing)])
	await _capture("fo3_%s_played" % String(lab.motion.tacticals.played[-1]).replace(".", "_"))

func _played(id: String) -> void:
	var art = lab.motion.tacticals
	_check(art.played[-1] == id and art.audio_events[-1] and art.glyph.style != null and art.glyph.style.item_id == id and not Fx.Glyph.caption(art.glyph.details).is_empty(),
		"%s cues as it is played, with its sound (%s)" % [id, Fx.Glyph.caption(art.glyph.details)])

func _opener() -> void:
	await super._opener()
	_check(lab.motion.tacticals.played.has("consumable.powder_keg") and lab.motion.abilities.history.filter(func(e): return e.id == "consumable.powder_keg" and e.event == "blast").size() == 1,
		"the Powder Keg cues as it is played, and once where its pin bursts")
	_check(_shop_cues().is_empty(), "the opener's shop, where nothing melts or is cast, has no cue")

func _feature() -> void:
	await Fx.motion_setting(self, false)
	await super._feature()

func _shop_cues() -> Array:
	return lab.motion.abilities.foundry_shop.history

## The Smelter's and the Pattern Shop's cues, each once, with what they made.
func _leave_shop() -> void:
	if lab.run.charms.size() > 0 and lab.shop.smelted == lab.shop.visit:
		await _wait_for(func(): return _shop_cues().size() == 2, "the Smelter and the Pattern Shop cue", 400)
		var row: Control = lab.motion.abilities.foundry_shop.row
		_check(row.is_visible_in_tree() and root.get_visible_rect().encloses(row.get_global_rect()), "the cue's row is whole on the screen (%s)" % str(row.get_global_rect()))
		await _capture("fo3_shop_pattern")
		await _landscape("fo3_shop_pattern_landscape")
		var log: Array = lab.shop.selection_log
		var melt: Dictionary = log.filter(func(e): return int(e.slot) == 9)[-1]
		var cast: Dictionary = log.filter(func(e): return int(e.slot) == 10)[-1]
		var cues := _shop_cues()
		_check(cues.size() == 2 and cues[0].id == "shop_upgrade.smelter" and cues[0].details.melted == melt.melted and cues[0].details.item == melt.item_id
			and cues[0].text.contains(lab.run.item(melt.melted).name) and cues[0].text.contains(lab.run.item(melt.item_id).name) and cues[0].audio, "the Smelter's cue names what melted and what was poured (%s)" % str(cues))
		_check(cues.size() == 2 and cues[1].id == "shop_upgrade.pattern_shop" and cues[1].details.item == cast.item_id and cues[1].text.ends_with("$%d" % int(cues[1].details.price)) and cues[1].audio,
			"the Pattern Shop's names its copy and its price (%s)" % str(cues.slice(1)))
	await super._leave_shop()

func _gauge() -> void:
	await super._gauge()
	Fx.cued(self, "JAVFO3C", EXPECTED)
